package laoyu.viewpoint;

import java.nio.file.*;
import java.util.*;
import org.json.*;
import se.krka.kahlua.j2se.J2SEPlatform;
import se.krka.kahlua.luaj.compiler.LuaCompiler;
import se.krka.kahlua.vm.*;
import zombie.Lua.*;
import zombie.core.*;

/** Runs the real Immersive Driving and True Weathers & Lighting option files against the packaged Lua and catalog. */
public final class DrivingWeatherVerification {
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
        load(thread,env,root.resolve("tests/driving_weather_boot.lua"));
        load(thread,env,client.resolve("LaoYu_JavaModOptionsTitles.lua"));
        load(thread,env,client.resolve("LaoYu_WeatherLocalization.lua"));
        load(thread,env,workshop.resolve("3817413313/mods/ImmersiveDriving/42/media/lua/client/ImmersiveDrivingCamera_Options.lua"));
        load(thread,env,workshop.resolve("3813908957/mods/ViewpointTrueWeathers/42/media/lua/client/VTW/VTW_Options.lua"));
        load(thread,env,workshop.resolve("3813908957/mods/ViewpointTrueWeathers/42/media/lua/client/VTL/VTL_Options.lua"));
        load(thread,env,root.resolve("tests/driving_weather_behavior.lua"));
    }
}
