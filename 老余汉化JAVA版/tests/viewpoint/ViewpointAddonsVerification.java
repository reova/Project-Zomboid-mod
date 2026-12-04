package laoyu.viewpoint;

import java.nio.file.*;
import java.util.*;
import org.json.*;
import se.krka.kahlua.j2se.J2SEPlatform;
import se.krka.kahlua.luaj.compiler.LuaCompiler;
import se.krka.kahlua.vm.*;
import zombie.Lua.*;

public final class ViewpointAddonsVerification {
    public static void main(String[] args) throws Exception {
        Path root=Path.of(args[0]),workshop=Path.of(args[1]);
        // the QOL build under test: Legacy 0.1.6 is the all-in-one build for stable Viewpoint 0.1.6.x
        String qol=args.length>2?args[2]:"ProjectViewpointQOLLegacy0.1.6";
        JSONObject ui=new JSONObject(Files.readString(root.resolve("Contents/mods/LaoYuTranslationJava/common/media/lua/shared/Translate/CN/UI.json")));
        J2SEPlatform platform=new J2SEPlatform();KahluaTable env=platform.newEnvironment();
        KahluaThread thread=new KahluaThread(platform,env);thread.debugOwnerThread=Thread.currentThread();
        LuaManager.env=env;
        env.rawset("QOL_BUILD",qol);
        LuaCompiler.rewriteEvents=false;AddonText.register(env);LuaEventManager.ResetCallbacks();
        env.rawset("getText",(JavaFunction)(f,n)->{
            Object old=env.rawget("TEXT_CALLS");env.rawset("TEXT_CALLS",old instanceof Double d?d+1:1d);
            return f.push(ui.optString((String)f.get(0),(String)f.get(0)));
        });
        env.rawset("print",(JavaFunction)(f,n)->{for(int i=0;i<n;i++)System.out.print(f.get(i)+(i+1==n?"\n":" "));return 0;});
        env.rawset("EVENT_ADD",(JavaFunction)(f,n)->{LuaEventManager.AddEvent((String)f.get(0)).callbacks.add((LuaClosure)f.get(1));return 0;});
        Path client=root.resolve("Contents/mods/LaoYuTranslationJava/common/media/lua/client");
        for(Path file:List.of(root.resolve("tests/viewpoint_addons_boot.lua"),client.resolve("LaoYu_JavaModOptionsTitles.lua"),
            workshop.resolve("3811256204/mods/"+qol+"/42/media/lua/client/ProjectViewpointQOL_Options.lua"),
            workshop.resolve("3811256204/mods/"+qol+"/42/media/lua/client/ProjectViewpointQOL.lua"),
            workshop.resolve("3814178814/mods/ViewpointTileFix/common/media/lua/client/ViewpointTileFix_Roofs.lua"),
            workshop.resolve("3814178814/mods/ViewpointTileFix/common/media/lua/client/ViewpointTileFix_Inspector.lua"),
            workshop.resolve("3812312558/mods/Construction1PViewpoint/42/media/lua/client/Construction1PViewpoint.lua"),
            client.resolve("LaoYu_ViewpointAddonsData.lua"),client.resolve("LaoYu_ViewpointAddonsLocalization.lua")))
            run(thread,env,Files.readString(file),file.getFileName().toString());
        run(thread,env,Files.readString(root.resolve("tests/viewpoint_addons_behavior.lua")),"behavior");
        if(!qol.equals("ProjectViewpointQOLLegacy0.1.6")){verifyNative(root);return;}
        String source=Files.readString(workshop.resolve("3811256204/mods/"+qol+"/42/media/lua/client/ProjectViewpointQOL.lua"));
        int from=source.indexOf("local function openEquipChooser"),to=source.indexOf("\nend",from)+4;
        String real=source.substring(from,to);
        run(thread,env,"local equipTargetedItem=function()end\nlocal getBasicEquipLabel=function()return 'Equip'end\nlocal getClothingExtraChoices=function()return {}end\nlocal getAttachmentChoices=function()return {}end\nlocal bridge=function()return nil end\nISInventoryPaneContextMenu={equipWeapon=function()end};getMouseX=function()return 0 end;getMouseY=getMouseX;ISContextMenu.get=function()return setmetatable({},{__index=ISContextMenu})end\n"+real+"\nACTUAL_EQUIP_CHOOSER=openEquipChooser", "real-equip-chooser");
        run(thread,env,"CHOOSER_OPTIONS={}\nlocal old=ISContextMenu.addOption\nISContextMenu.addOption=function(self,name,...)local row=old(self,name,...);CHOOSER_OPTIONS[#CHOOSER_OPTIONS+1]=self.name;return row end\nlocal player={isDead=function()return false end,getPlayerNum=function()return 0 end}\nACTUAL_EQUIP_CHOOSER({},player,'bag')\nassert(CHOOSER_OPTIONS[2]==getText('UI_LaoYu_QOL_0043') and CHOOSER_OPTIONS[3]==getText('UI_LaoYu_QOL_0044'))\nlocal outside={}\nISContextMenu.addOption(outside,'Hold in Primary Hand')\nassert(outside.name=='Hold in Primary Hand')", "menu-behavior");
        System.out.println("PASS_REAL_QOL_EQUIP_CHOOSER_CALLER_SCOPE_AND_RAW_CALLBACK_ARGUMENTS");
        verifyInspector(thread,env);
        verifyNative(root);
    }

    private static void verifyInspector(KahluaThread thread,KahluaTable env) throws Exception {
        ArrayList<Event> events=new ArrayList<>();HashMap<String,Event> map=new HashMap<>();LuaEventManager.getEvents(events,map);
        List<LuaClosure> keys=map.get("OnKeyPressed").callbacks;
        LuaClosure refresh=(LuaClosure)((KahluaTable)env.rawget("LaoYuViewpointAddonsLocalization")).rawget("refreshNotice");
        int index=keys.indexOf(refresh);
        if(index<0 || index+1>=keys.size())throw new AssertionError("notice refresh order");
        LuaClosure original=keys.get(index+1);
        if(!"onKey".equals(original.prototype.name))throw new AssertionError("wrong inspector callback");
        run(thread,env,"PZAPI.ModOptions:getOptions('ViewpointTileFix'):getOption('inspect'):setValue(212)\nDUMP_PATH=nil;SPOKEN=nil\ngetSpecificPlayer=function()return {getX=function()return 0 end,getY=function()return 0 end,getZ=function()return 0 end,getDir=function()return 'N'end,Say=function(_,s)SPOKEN=s end}end\ngetCell=function()return {getGridSquare=function()return nil end}end\ngetFileWriter=function(path)DUMP_PATH=path;return {write=function()end,close=function()end}end", "inspector-fixture");
        thread.call(refresh,212d,null,null);thread.call(original,212d,null,null);
        String cn=(String)env.rawget("SPOKEN");
        if(cn==null || cn.startsWith("Tiles saved") || !cn.endsWith("1)"))throw new AssertionError("CN inspector notice: "+cn);
        env.rawset("LANG","EN");thread.call(refresh,212d,null,null);thread.call(original,212d,null,null);
        if(!"Tiles saved (2)".equals(env.rawget("SPOKEN")))throw new AssertionError("EN inspector notice: "+env.rawget("SPOKEN"));
        if(!"ViewpointTileFix_dump.txt".equals(env.rawget("DUMP_PATH")))throw new AssertionError("diagnostic path changed");
        if(keys.get(index+1)!=original)throw new AssertionError("inspector callback identity changed");
        System.out.println("PASS_REAL_TILE_INSPECTOR_NOTICE_LANGUAGE_DIAGNOSTIC_PATH_AND_CALLBACK_IDENTITY");
    }

    private static void verifyNative(Path root) throws Exception {
        zombie.ZomboidFileSystem.instance.init();zombie.core.Languages.instance.init();
        zombie.core.Translator.setLanguage(zombie.core.Languages.instance.getByName("CN"));
        JSONObject ui=new JSONObject(Files.readString(root.resolve("translation_sources/ViewpointQOL/UI.json")));
        JSONObject manifest=new JSONObject(Files.readString(root.resolve("mod_manifest.json")));
        Path review=root.resolve(manifest.getJSONObject("targets").getJSONObject("ProjectViewpointQOL").getString("reviewFile")).getParent();
        JSONObject nativeText=new JSONObject(Files.readString(review.resolve("native-reviewed.json")));
        for(String source:nativeText.keySet()) {
            String expected=ui.getString(nativeText.getString(source));
            if(!expected.equals(UiText.text(source)))throw new AssertionError(source);
            String label=UiText.label(source+"##qol.test");
            if(!label.endsWith("###"+source+"##qol.test"))throw new AssertionError("native ID changed: "+label);
        }
        System.out.println("PASS_QOL_NATIVE_DISPLAY_MAPPINGS="+nativeText.length()+" LABEL_IDS_AND_VALUES_PRESERVED");
    }

    private static void run(KahluaThread thread,KahluaTable env,String source,String file)throws Exception {
        LuaClosure closure=LuaCompiler.loadstring(source,file,env);
        nameAnonymous(closure.prototype,file);
        System.out.println("RUN "+file);
        thread.call(closure,null);
    }
    private static void nameAnonymous(Prototype p,String file) {
        if(p.name==null)p.name=file;
        for(Prototype child:p.prototypes)nameAnonymous(child,file);
    }
}
