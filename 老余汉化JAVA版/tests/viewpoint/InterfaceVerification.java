package laoyu.viewpoint;

import java.nio.file.*;
import java.util.*;
import org.json.*;
import se.krka.kahlua.j2se.J2SEPlatform;
import se.krka.kahlua.luaj.compiler.LuaCompiler;
import se.krka.kahlua.vm.*;
import zombie.core.*;

public final class InterfaceVerification {
    private static void load(KahluaThread thread,KahluaTable env,String source,String name)throws Exception {
        thread.call(LuaCompiler.loadstring(source,name,env),null);
    }
    public static void main(String[] args)throws Exception {
        Path root=Path.of(args[0]),snapshot=Path.of(args[1]),mod=snapshot.resolve("3812616893/mods/ViewpointUI");
        Path game=Path.of("E:/Steam/steamapps/common/ProjectZomboid/media/lua");
        zombie.ZomboidFileSystem.instance.init();Languages.instance.init();
        Translator.setLanguage(Languages.instance.getByName("EN"));
        for(String scenario:List.of("run.lua","run2.lua","localization")) {
            J2SEPlatform platform=new J2SEPlatform();KahluaTable env=platform.newEnvironment();
            KahluaThread thread=new KahluaThread(platform,env);thread.debugOwnerThread=Thread.currentThread();
            zombie.Lua.LuaManager.env=env;LuaCompiler.rewriteEvents=false;AddonText.register(env);
            env.rawset("next",(JavaFunction)(frame,count)->{
                if(count<1 || !(frame.get(0) instanceof KahluaTable table))return frame.push((Object)null);
                Object after=count>1?frame.get(1):null;boolean found=after==null;
                KahluaTableIterator iterator=table.iterator();
                while(iterator.advance()) {
                    if(found){frame.push(iterator.getKey());frame.push(iterator.getValue());return 2;}
                    if(Objects.equals(after,iterator.getKey()))found=true;
                }
                return frame.push((Object)null);
            });
            env.rawset("loadfile",(JavaFunction)(frame,count)->{
                try {
                    Path file=Path.of((String)frame.get(0)).toAbsolutePath().normalize();
                    if(!file.startsWith(mod.toAbsolutePath().normalize()) && !file.startsWith(game))throw new IllegalArgumentException("fixture path outside source/game");
                    return frame.push(LuaCompiler.loadstring(Files.readString(file),file.toString(),env));
                }catch(Exception error){throw new RuntimeException(error);}
            });
            env.rawset("dofile",(JavaFunction)(frame,count)->{
                try {
                    Path file=Path.of((String)frame.get(0)).toAbsolutePath().normalize();
                    if(!file.startsWith(mod.toAbsolutePath().normalize()) && !file.startsWith(game))throw new IllegalArgumentException("fixture path outside source/game");
                    load(frame.getThread(),env,Files.readString(file),file.toString());return 0;
                }catch(Exception error){throw new RuntimeException(error);}
            });
            env.rawset("print",(JavaFunction)(frame,count)->{for(int i=0;i<count;i++)System.out.print(frame.get(i)+(i+1==count?"\n":" "));return 0;});
            String mock=Files.readString(mod.resolve("source/test/mock.lua"));
            env.rawset("MODROOT",mod.resolve("42/media/lua/client").toString().replace('\\','/'));
            env.rawset("VANILLA",game.toString().replace('\\','/'));
            mock=mock.replace("MODROOT = ...","-- source root supplied by the fixture")
                .replace("VANILLA = select(2, ...)","-- game root supplied by the fixture");
            load(thread,env,mock,"interface-mock");
            load(thread,env,Files.readString(mod.resolve("source/test/mock_game.lua")),"interface-mock-game");
            if(!scenario.equals("localization")) {
                load(thread,env,Files.readString(mod.resolve("source/test/"+scenario)),scenario);
                System.out.println("PASS_INTERFACE_ORIGINAL_BEHAVIOR="+scenario);
                continue;
            }
            JSONObject ui=new JSONObject(Files.readString(root.resolve("Contents/mods/LaoYuTranslationJava/common/media/lua/shared/Translate/CN/UI.json")));
            env.rawset("TEST_TEXT",(JavaFunction)(frame,count)->frame.push(ui.optString((String)frame.get(0),(String)frame.get(0))));
            env.rawset("TEST_LANG",(JavaFunction)(frame,count)->{Translator.setLanguage(Languages.instance.getByName((String)frame.get(0)));return 0;});
            env.rawset("TEST_LOAD",(JavaFunction)(frame,count)->{
                try {String name=(String)frame.get(0);load(frame.getThread(),env,Files.readString(root.resolve("Contents/mods/LaoYuTranslationJava/common/media/lua/client/"+name)),name);return 0;}
                catch(Exception error){throw new RuntimeException(error);}
            });
            env.rawset("assert",(JavaFunction)(frame,count)->{
                if(count==0 || frame.get(0)==null || Boolean.FALSE.equals(frame.get(0)))throw new AssertionError((count>1?frame.get(1):"assertion failed")+"\n"+frame.coroutine.getCurrentStackTrace(0,20,0));
                return frame.push(frame.get(0));
            });
            load(thread,env,Files.readString(root.resolve("tests/interface_behavior.lua")),"interface_behavior.lua");
        }
        if(args.length==2) {
            Path previous=root.resolve("build/workshop-snapshot-1.20.0");
            if(!snapshot.toAbsolutePath().normalize().equals(previous.toAbsolutePath().normalize())) {
                main(new String[]{root.toString(),previous.toString(),"baseline"});
                // 0.13.2 stays covered: it is what the 1.21.0 snapshot froze
                main(new String[]{root.toString(),root.resolve("build/workshop-snapshot-1.21.0").toString(),"baseline"});
                System.out.println("PASS_INTERFACE_BOTH_VERSIONS=0.14.0,0.13.5,0.13.2");
            }
        }
    }
}
