package laoyu.viewpoint;

import java.nio.file.*;
import java.util.*;
import org.json.*;
import se.krka.kahlua.j2se.J2SEPlatform;
import se.krka.kahlua.luaj.compiler.LuaCompiler;
import se.krka.kahlua.vm.*;
import zombie.Lua.*;
import zombie.core.*;

/** Runs the packaged RV localization hooks (Say, menus, windows, placement label, Viewpoint interact menu) against the packaged catalogs. */
public final class RvVerification {
    private static void run(KahluaThread thread,KahluaTable env,String text,String file)throws Exception {
        thread.call(LuaCompiler.loadstring(text,file,env),null);
    }
    private static void load(KahluaThread thread,KahluaTable env,Path file)throws Exception {
        run(thread,env,Files.readString(file),file.getFileName().toString());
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
        LuaManager.env=env;LuaCompiler.rewriteEvents=false;LuaEventManager.ResetCallbacks();
        Path cn=root.resolve("Contents/mods/LaoYuTranslationJava/common/media/lua/shared/Translate/CN");
        JSONObject ui=new JSONObject(Files.readString(cn.resolve("UI.json")));
        JSONObject igui=new JSONObject(Files.readString(cn.resolve("IG_UI.json")));
        for(String key:igui.keySet())ui.put(key,igui.getString(key));
        env.rawset("getText",(JavaFunction)(frame,count)->{
            String value=ui.optString((String)frame.get(0),(String)frame.get(0));
            for(int i=1;i<count;i++)value=value.replace("%"+i,String.valueOf(frame.get(i)));
            return frame.push(value);
        });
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
        load(thread,env,root.resolve("tests/rv_boot.lua"));
        load(thread,env,client.resolve("LaoYu_RvData.lua"));
        load(thread,env,client.resolve("LaoYu_RvLocalization.lua"));
        load(thread,env,root.resolve("tests/rv_behavior.lua"));
        load(thread,env,client.resolve("LaoYu_VpHandsData.lua"));
        load(thread,env,client.resolve("LaoYu_VpHandsLocalization.lua"));
        load(thread,env,root.resolve("tests/vphands_behavior.lua"));
        run(thread,env,"DWVF={profiles={},register=function(id,profile)DWVF.profiles[id]=profile end}","profile-fixture");
        Path snapshot=root.resolve(new JSONObject(Files.readString(root.resolve("mod_manifest.json"))).getJSONObject("upstreamAudit").getString("snapshot"));
        for(String file:List.of("DeadWorksNomadRV/42/media/lua/shared/GridRVProfile.lua","DeadWorksDaleRV/42/media/lua/shared/DaleRVProfile.lua"))
            load(thread,env,snapshot.resolve("3820158673/mods/"+file));
        load(thread,env,root.resolve("tests/rv_deadworks_behavior.lua"));
    }
}
