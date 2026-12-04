package laoyu.viewpoint;

import java.lang.reflect.*;
import java.nio.file.*;
import java.util.*;
import java.util.jar.*;
import org.json.*;
import se.krka.kahlua.j2se.J2SEPlatform;
import se.krka.kahlua.luaj.compiler.LuaCompiler;
import se.krka.kahlua.vm.*;
import zombie.Lua.*;
import zombie.core.*;

public final class MovementAddonsVerification {
    private static void run(KahluaThread thread,KahluaTable env,String text,String file)throws Exception {
        thread.call(LuaCompiler.loadstring(text,file,env),null);
    }
    private static void load(KahluaThread thread,KahluaTable env,Path file)throws Exception {
        run(thread,env,Files.readString(file),file.getFileName().toString());
    }
    private static String field(Object setting,String name)throws Exception {
        Field field=Class.forName("viewpoint.platform.LiveSettings$Setting").getDeclaredField(name);
        field.setAccessible(true);return (String)field.get(setting);
    }
    public static void main(String[] args)throws Exception {
        Path root=Path.of(args[0]),workshop=Path.of(args[1]);
        zombie.ZomboidFileSystem.instance.init();Languages.instance.init();
        Translator.setLanguage(Languages.instance.getByName("CN"));
        J2SEPlatform platform=new J2SEPlatform();KahluaTable env=platform.newEnvironment();
        KahluaThread thread=new KahluaThread(platform,env);thread.debugOwnerThread=Thread.currentThread();
        env.rawset("assert",(JavaFunction)(frame,count)->{
            if(count==0 || frame.get(0)==null || Boolean.FALSE.equals(frame.get(0)))
                throw new AssertionError((count>1?String.valueOf(frame.get(1)):"assertion failed")+"\n"+frame.coroutine.getCurrentStackTrace(0,20,0));
            for(int i=0;i<count;i++)frame.push(frame.get(i));
            return count;
        });
        LuaManager.env=env;LuaCompiler.rewriteEvents=false;LuaEventManager.ResetCallbacks();AddonText.register(env);
        JSONObject ui=new JSONObject(Files.readString(root.resolve("Contents/mods/LaoYuTranslationJava/common/media/lua/shared/Translate/CN/UI.json")));
        env.rawset("getText",(JavaFunction)(frame,count)->frame.push(ui.optString((String)frame.get(0),(String)frame.get(0))));
        env.rawset("print",(JavaFunction)(frame,count)->{for(int i=0;i<count;i++)System.out.print(frame.get(i)+(i+1==count?"\n":" "));return 0;});
        env.rawset("EVENT_ADD",(JavaFunction)(frame,count)->{LuaEventManager.AddEvent((String)frame.get(0)).callbacks.add((LuaClosure)frame.get(1));return 0;});
        env.rawset("EVENT_CALL",(JavaFunction)(frame,count)->{
            ArrayList<Event> events=new ArrayList<>();HashMap<String,Event> names=new HashMap<>();LuaEventManager.getEvents(events,names);
            Event event=names.get((String)frame.get(0));Object value=count>1?frame.get(1):null;
            if(event!=null)for(LuaClosure closure:new ArrayList<>(event.callbacks))frame.getThread().call(closure,value,null,null);
            return 0;
        });
        env.rawset("TEST_LANGUAGE",(JavaFunction)(frame,count)->{String lang=(String)frame.get(0);env.rawset("LANG",lang);Translator.setLanguage(Languages.instance.getByName(lang));return 0;});
        Path client=root.resolve("Contents/mods/LaoYuTranslationJava/common/media/lua/client");
        load(thread,env,root.resolve("tests/viewpoint_addons_boot.lua"));
        load(thread,env,root.resolve("tests/movement_addons_boot.lua"));
        run(thread,env,"Keyboard.getKeyName=function()return 'SPACE'end", "key-fixture");
        load(thread,env,client.resolve("LaoYu_JavaModOptionsTitles.lua"));
        load(thread,env,workshop.resolve("3811141563/mods/ViewpointSourceMovement/42/media/lua/client/SourceMovement.lua"));
        String parkour=Files.readString(workshop.resolve("3811645644/mods/ProjectViewpointParkour/42/media/lua/client/ProjectViewpointParkour.lua"));
        run(thread,env,parkour.substring(0,parkour.indexOf("-- Keys the moves borrow")), "ProjectViewpointParkour.lua");
        load(thread,env,workshop.getParent().resolve("workshop-snapshot-1.12.0/3811587776/mods/ViewpointThirdPerson/42.21/media/lua/client/ViewpointThirdPerson_Init.lua"));
        ArrayList<Event> events=new ArrayList<>();HashMap<String,Event> names=new HashMap<>();LuaEventManager.getEvents(events,names);
        List<LuaClosure> original=new ArrayList<>(names.get("OnPostUIDraw").callbacks);
        for(Event event:events)for(LuaClosure callback:event.callbacks) {
            if(Arrays.stream(callback.prototype.constants).anyMatch(v->v instanceof String s && s.startsWith("SourceMove_")))
                System.out.println("SOURCE_CALLBACK "+event.name+" name="+callback.prototype.name+" file="+callback.prototype.file+" filename="+callback.prototype.filename);
        }
        load(thread,env,client.resolve("LaoYu_MovementAddonsLocalization.lua"));
        load(thread,env,root.resolve("tests/movement_addons_behavior.lua"));
        if(!original.equals(names.get("OnPostUIDraw").callbacks))throw new AssertionError("Source render callback identity changed");
        boolean thirdCompatible=args.length<3 || !args[2].equals("vp016");
        if(thirdCompatible)verifyThirdPerson(root);
        else System.out.println("UPSTREAM_THIRD_PERSON_039_REQUIRES_REMOVED_VIEWPOINT_INPUT_THIRDPERSON");
        verifyWire(workshop);
        Class<?> skill=Class.forName("com.zomboidparkour.Skill");
        skill.getMethod("setXp",double.class).invoke(null,0d);
        skill.getMethod("award",double.class,String.class).invoke(null,4500d,"test");
        String raw=(String)skill.getMethod("pollMessage").invoke(null);
        if(!raw.startsWith("Parkour level 10") || !raw.contains(" unlocked"))throw new AssertionError("Parkour original notification changed");
        if(MovementDisplay.text(raw).contains(" unlocked"))throw new AssertionError("Parkour repeated unlocks not translated");
        if(!"".equals(skill.getMethod("pollMessage").invoke(null)))throw new AssertionError("Parkour message consume behavior changed");
        System.out.println("PASS_PARKOUR_ACTUAL_LEVEL_XP_REPEATED_UNLOCKS_AND_RAW_MESSAGE");
    }
    private static void verifyThirdPerson(Path root)throws Exception {
        int count=0;
        for(String type:List.of("ThirdPersonRig","VehicleCamera","MouseKeyboard","ControllerLook")) {
            Class<?> cls=Class.forName("pzmod.viewpointthirdperson."+type);
            for(Field member:cls.getFields()) {
                if(!member.getType().getName().startsWith("viewpoint.platform.LiveSettings$"))continue;
                Object setting=member.get(null);if(setting==null)continue;
                String key=field(setting,"key");if(!key.startsWith("thirdPersonCamera."))continue;
                String label=field(setting,"label"),section=field(setting,"section");
                String display=UiText.label(label+"##"+key);
                if(display.startsWith(label+"###") || !display.endsWith("###"+label+"##"+key))throw new AssertionError("Untranslated setting or changed ID: "+label);
                if(!key.equals(field(setting,"key")) || !section.equals(field(setting,"section")))throw new AssertionError("Setting identity changed");
                Object before=setting.getClass().getMethod("get").invoke(setting);
                UiText.text(label);if(!before.equals(setting.getClass().getMethod("get").invoke(setting)))throw new AssertionError("Parameter value changed");
                count++;
            }
        }
        if(count!=41)throw new AssertionError("Third-person setting count: "+count);
        Class.forName("pzmod.viewpointthirdperson.ViewpointKeys").getMethod("init").invoke(null);
        for(String name:List.of("CURSOR","SHOULDER","LOOK_AROUND")) {
            Object setting=Class.forName("pzmod.viewpointthirdperson.ViewpointKeys").getField(name).get(null);
            if(setting==null || UiText.text(field(setting,"label")).equals(field(setting,"label")))throw new AssertionError("Third-person key missing: "+name);
        }
        System.out.println("PASS_REAL_THIRD_PERSON_SETTINGS=41 KEYS=3 ORIGINAL_KEYS_SECTIONS_VALUES_AND_LABEL_IDS");
    }
    private static void verifyWire(Path workshop)throws Exception {
        Path jar=workshop.resolve("3811141563/mods/ViewpointSourceMovement/42/media/java/SourceMovement.jar");
        DisplayTransformer transformer=new DisplayTransformer();
        try(JarFile archive=new JarFile(jar.toFile())) {
            byte[] original=archive.getInputStream(archive.getJarEntry("sourcemove/Wire.class")).readAllBytes();
            if(transformer.transform(null,"sourcemove/Wire",null,null,original)==null)throw new AssertionError("Wire drawing not adapted");
            for(var entry:Collections.list(archive.entries())) {
                if(!entry.getName().endsWith(".class") || entry.getName().equals("sourcemove/Wire.class"))continue;
                byte[] bytes=archive.getInputStream(entry).readAllBytes();
                if(transformer.transform(null,entry.getName().replace(".class",""),null,null,bytes)!=null)throw new AssertionError("Source movement logic transformed");
            }
            Class.forName("sourcemove.Wire",false,MovementAddonsVerification.class.getClassLoader()).getDeclaredMethods();
        }
        System.out.println("PASS_SOURCE_WIRE_JVM_VERIFY_AND_MOVEMENT_CLASSES_OUT_OF_SCOPE");
    }
}
