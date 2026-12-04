package laoyu.viewpoint;

import java.nio.file.*;
import org.json.*;
import se.krka.kahlua.j2se.J2SEPlatform;
import se.krka.kahlua.luaj.compiler.LuaCompiler;
import se.krka.kahlua.vm.*;
import zombie.Lua.*;
import zombie.core.*;

public final class AdsVerification {
    private static void load(KahluaThread thread,KahluaTable env,Path path)throws Exception {
        thread.call(LuaCompiler.loadstring(Files.readString(path),path.getFileName().toString(),env),null);
    }
    private static java.util.List<String> declaredStrings(Path jar,String entry)throws Exception {
        try(java.util.zip.ZipFile zip=new java.util.zip.ZipFile(jar.toFile());java.io.DataInputStream in=new java.io.DataInputStream(zip.getInputStream(zip.getEntry(entry)))) {
            in.readInt();in.readUnsignedShort();in.readUnsignedShort();
            int count=in.readUnsignedShort();String[] utf=new String[count];int[] string=new int[count];
            for(int i=1;i<count;i++) {
                int tag=in.readUnsignedByte();
                switch(tag) {
                    case 1->utf[i]=in.readUTF();
                    case 3,4,9,10,11,12,17,18->in.skipBytes(4);
                    case 5,6->{in.skipBytes(8);i++;}
                    case 7,16,19,20->in.skipBytes(2);
                    case 8->string[i]=in.readUnsignedShort();
                    case 15->in.skipBytes(3);
                    default->throw new IllegalStateException("constant tag "+tag);
                }
            }
            java.util.List<String> result=new java.util.ArrayList<>();
            for(int i=1;i<count;i++)if(string[i]!=0)result.add(utf[string[i]]);
            return result;
        }
    }
    public static void main(String[] args)throws Exception {
        Path root=Path.of(args[0]),up=Path.of(args[1]).resolve("3812612054/mods/ProjectViewpointADS/42/media/lua/client/PVADS");
        zombie.ZomboidFileSystem.instance.init();Languages.instance.init();Translator.setLanguage(Languages.instance.getByName("CN"));
        J2SEPlatform platform=new J2SEPlatform();KahluaTable env=platform.newEnvironment();
        KahluaThread thread=new KahluaThread(platform,env);thread.debugOwnerThread=Thread.currentThread();
        LuaManager.env=env;LuaCompiler.rewriteEvents=false;LuaEventManager.ResetCallbacks();laoyu.pzopt.LayoutText.register(env);
        JSONObject ui=new JSONObject(Files.readString(root.resolve("Contents/mods/LaoYuTranslationJava/common/media/lua/shared/Translate/CN/UI.json")));
        env.rawset("getText",(JavaFunction)(frame,count)->frame.push(ui.optString((String)frame.get(0),(String)frame.get(0))));
        env.rawset("assert",(JavaFunction)(frame,count)->{
            if(count==0 || frame.get(0)==null || Boolean.FALSE.equals(frame.get(0)))
                throw new AssertionError("ADS assertion: "+(count>1?frame.get(1):"")+"\n"+frame.coroutine.getCurrentStackTrace(0,20,0));
            return frame.push(frame.get(0));
        });
        // the game's LuaManager provides next(); the bare Kahlua environment of this harness does not (ADS 1.8.9 uses it)
        env.rawset("next",(JavaFunction)(frame,count)->{
            KahluaTableIterator it=((KahluaTable)frame.get(0)).iterator();Object after=count>1?frame.get(1):null;boolean found=after==null;
            while(it.advance()) {
                if(found)return frame.push(it.getKey(),it.getValue());
                found=it.getKey().equals(after);
            }
            return frame.push(null);
        });
        env.rawset("print",(JavaFunction)(frame,count)->{for(int i=0;i<count;i++)System.out.print(frame.get(i)+(i+1==count?"\n":" "));return 0;});
        env.rawset("EVENT_ADD",(JavaFunction)(frame,count)->{LuaEventManager.AddEvent((String)frame.get(0)).callbacks.add((LuaClosure)frame.get(1));return 0;});
        env.rawset("EVENT_CALL",(JavaFunction)(frame,count)->{
            java.util.ArrayList<Event> events=new java.util.ArrayList<>();java.util.HashMap<String,Event> names=new java.util.HashMap<>();LuaEventManager.getEvents(events,names);
            Event event=names.get((String)frame.get(0));Object value=count>1?frame.get(1):null;
            if(event!=null)for(LuaClosure closure:new java.util.ArrayList<>(event.callbacks))frame.getThread().call(closure,value,null,null);
            return 0;
        });
        env.rawset("TEST_LANGUAGE",(JavaFunction)(frame,count)->{String lang=(String)frame.get(0);env.rawset("LANG",lang);Translator.setLanguage(Languages.instance.getByName(lang));return 0;});
        load(thread,env,root.resolve("tests/viewpoint_addons_boot.lua"));
        load(thread,env,root.resolve("tests/movement_addons_boot.lua"));
        load(thread,env,root.resolve("tests/ads_boot.lua"));
        Path client=root.resolve("Contents/mods/LaoYuTranslationJava/common/media/lua/client");
        for(Path path:new Path[]{client.resolve("LaoYu_JavaModOptionsTitles.lua"),up.resolve("PVADS_Options.lua"),
            up.resolve("PVADS_Overlay.lua"),up.resolve("PVADS_Calibrator.lua"),client.resolve("LaoYu_ADSLocalization.lua"),root.resolve("tests/ads_behavior.lua")})load(thread,env,path);
        String value=AdsDisplay.text("ADS 0.25   misalign 0.10 deg   fov 70.0 -> 35.0");
        String issue="optic mount attachment 'ScopeMount_01' missing";
        if(AdsDisplay.text(issue).equals(issue) || !AdsDisplay.text(issue).contains("ScopeMount_01"))throw new AssertionError("Dynamic optic mount issue");
        String probe="viewpoint=true firstPerson=true issue="+issue;
        if(AdsDisplay.text(probe).contains("optic mount attachment") || !AdsDisplay.text(probe).contains("ScopeMount_01"))throw new AssertionError("Probe issue translation");
        for(int i=0;i<600;i++)if(AdsDisplay.text("ADS 0.25   misalign 0.10 deg   fov 70.0 -> 35.0")!=value)throw new AssertionError("ADS display cache not reused");
        // ADS 1.7.4+ draws its options in Viewpoint's own settings window: every text its Options class declares must reach Viewpoint's display bank.
        // 1.8.0 no longer ships the Java sources, so the declared strings are read from the class file's constant pool.
        java.util.List<String> declared=declaredStrings(Path.of(args[1]).resolve("3812612054/mods/ProjectViewpointADS/42/media/java/client/ProjectViewpointADS.jar"),"pvads/Options.class");
        int window=0;java.util.List<String> missing=new java.util.ArrayList<>();
        for(String fixed:new String[]{"Recoil & ADS","Keys/Recoil & ADS"})
            if(UiText.text(fixed).equals(fixed))throw new AssertionError("Viewpoint window ADS page name: "+fixed);
        for(String text:declared) {
            if(text.matches("[a-z]+([A-Z][a-z0-9]*)*") || text.matches("[\\w$]+(\\.[\\w$]+)+") || !text.matches(".*[A-Za-z]{3}.*") || text.startsWith("options: ") || text.matches("[A-Z_]+") || text.contains("|") || text.startsWith("pvads") || text.indexOf(1)>=0)continue;
            if(UiText.text(text).equals(text)){missing.add(text);continue;}
            window++;
        }
        if(!missing.isEmpty())throw new AssertionError("Viewpoint window ADS text is not translated: "+missing);
        if(window<60)throw new AssertionError("Viewpoint window ADS text not scanned: "+window);
        // 1.8.0 moved the keys (1.8.7 added Steady aim): they are in the game's own Options > Keybinds, labelled by the mod's Translate/EN/UI.json lines.
        JSONObject english=new JSONObject(Files.readString(Path.of(args[1]).resolve("3812612054/mods/ProjectViewpointADS/42/media/lua/shared/Translate/EN/UI.json")));
        for(String name:english.keySet())
            if(!ui.has(name) || ui.getString(name).equals(english.getString(name)))throw new AssertionError("Keybind label is not translated: "+name);
        if(english.length()!=9)throw new AssertionError("Keybind labels: "+english.length());
        System.out.println("PASS_ADS_VIEWPOINT_WINDOW_TEXT="+window+" LABELS_TOOLTIPS_CARDS_REACH_THE_DISPLAY_BANK_AND_9_KEYBIND_LABELS_TRANSLATED");
        System.out.println("PASS_ADS_600_WARM_DISPLAY_CALLS_REUSE_AND_ISOLATED_TRANSLATION_BANK");
    }
}
