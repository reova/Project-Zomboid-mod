import java.nio.file.*;
import java.nio.charset.StandardCharsets;
import java.io.*;
import java.util.*;
import se.krka.kahlua.j2se.J2SEPlatform;
import se.krka.kahlua.vm.*;
import se.krka.kahlua.luaj.compiler.LuaCompiler;
import zombie.ZomboidFileSystem;
import zombie.gameStates.ChooseGameInfo;
import zombie.Lua.LuaManager;

public final class NativeRunner {
    static final Set<String> excluded=new HashSet<>();
    public static void main(String[] args) throws Exception {
        Path root=Path.of(args[0]).toAbsolutePath();
        Path audit=root.resolve("tests/native-output").resolve(java.time.LocalDateTime.now().format(java.time.format.DateTimeFormatter.ofPattern("yyyyMMdd-HHmmss-SSS")));
        Files.createDirectories(audit);
        ZomboidFileSystem.instance.init();
        Path cache=audit.resolve("fresh");
        Files.createDirectories(cache);
        ZomboidFileSystem.instance.setCacheDir(cache.toString());
        J2SEPlatform platform=new J2SEPlatform();
        KahluaTable env=platform.newEnvironment();
        LuaCompiler.rewriteEvents=false;
        KahluaThread thread=new KahluaThread(platform,env);
        thread.debugOwnerThread=Thread.currentThread();
        Map<String,Object> modules=new HashMap<>();
        env.rawset("print",(JavaFunction)(frame,n)->{
            List<String> parts=new ArrayList<>();for(int i=0;i<n;i++)parts.add(String.valueOf(frame.get(i)));
            System.out.println(String.join("\t",parts));return 0;
        });
        env.rawset("require",(JavaFunction)(frame,n)->{
            String name=(String)frame.get(0);
            try {
                if(!modules.containsKey(name)) modules.put(name,run(thread,env,root.resolve("Contents/mods/中文模组备注与分类预设/42/media/lua/shared/"+name+".lua")));
                frame.push(modules.get(name));return 1;
            }catch(Exception e){throw new RuntimeException(e);}
        });
        env.rawset("runBootstrap",(JavaFunction)(frame,n)->{
            try {run(thread,env,root.resolve("Contents/mods/中文模组备注与分类预设/42/media/lua/shared/000_CNModPresets.lua"));return 0;}
            catch(Exception e){throw new RuntimeException(e);}
        });
        env.rawset("loadUpstream",(JavaFunction)(frame,n)->{
            try {frame.push(run(thread,env,root.resolve("tests/generated/"+frame.get(0)+"-storage.lua")));return 1;}
            catch(Exception e){throw new RuntimeException(e);}
        });
        env.rawset("isServer",(JavaFunction)(frame,n)->frame.push(false));
        KahluaTable active=platform.newTable();
        active.rawset("contains",(JavaFunction)(frame,n)->frame.push(Set.of("modtag","ModFolders","CNModPresets").contains(frame.get(1))));
        env.rawset("getActivatedMods",(JavaFunction)(frame,n)->frame.push(active));
        env.rawset("getLoadedLuaCount",(JavaFunction)(frame,n)->frame.push(0.0));
        env.rawset("getLoadedLua",(JavaFunction)(frame,n)->frame.push(""));
        // Feed bootstrap metadata through the current game's actual scanner and parser.
        var scan=ZomboidFileSystem.class.getDeclaredMethod("getAllModFoldersAux",String.class,List.class);
        scan.setAccessible(true);
        List<String> dirs=new ArrayList<>();
        Path roots=root.resolve("tests/generated/roots.txt");
        for(String path:Files.readAllLines(roots,StandardCharsets.UTF_8)) scan.invoke(ZomboidFileSystem.instance,path,dirs);
        dirs.add(root.resolve("Contents/mods/中文模组备注与分类预设").toString());
        Map<String,ChooseGameInfo.Mod> infos=new LinkedHashMap<>();
        for(String dir:dirs) {var info=ChooseGameInfo.readModInfo(dir);if(info!=null)infos.put(dir,info);}
        KahluaTable nativeIds=platform.newTable();
        for(var info:infos.values())nativeIds.rawset(info.getId(),true);
        env.rawset("NATIVE_IDS",nativeIds);
        env.rawset("getModDirectoryTable",(JavaFunction)(frame,n)->{
            KahluaTable list=platform.newTable();int i=1;
            for(var entry:infos.entrySet())if(!excluded.contains(entry.getValue().getId()))list.rawset((double)i++,entry.getKey());
            return frame.push(list);
        });
        env.rawset("getModInfo",(JavaFunction)(frame,n)->{
            var info=infos.get((String)frame.get(0));if(info==null)return frame.push((Object)null);
            KahluaTable mod=platform.newTable();mod.rawset("getId",(JavaFunction)(f,c)->f.push(info.getId()));
            return frame.push(mod);
        });
        env.rawset("excludeMod",(JavaFunction)(frame,n)->{
            if(Boolean.TRUE.equals(frame.get(1)))excluded.add((String)frame.get(0));else excluded.remove((String)frame.get(0));return 0;
        });
        env.rawset("cacheFileExists",(JavaFunction)(frame,n)->frame.push(LuaManager.GlobalObject.cacheFileExists((String)frame.get(0))));
        env.rawset("getFileReader",(JavaFunction)(frame,n)->{
            try {
                BufferedReader reader=LuaManager.GlobalObject.getFileReader((String)frame.get(0),false);
                if(reader==null)return frame.push((Object)null);
                KahluaTable wrapper=platform.newTable();
                wrapper.rawset("readLine",(JavaFunction)(f,c)->{try{return f.push(reader.readLine());}catch(IOException e){throw new RuntimeException(e);}});
                wrapper.rawset("close",(JavaFunction)(f,c)->{try{reader.close();return 0;}catch(IOException e){throw new RuntimeException(e);}});
                return frame.push(wrapper);
            }catch(IOException e){throw new RuntimeException(e);}
        });
        env.rawset("getFileWriter",(JavaFunction)(frame,n)->{
            var writer=LuaManager.GlobalObject.getFileWriter((String)frame.get(0),true,false);
            if(writer==null)return frame.push((Object)null);
            KahluaTable wrapper=platform.newTable();
            wrapper.rawset("write",(JavaFunction)(f,c)->{try{writer.write((String)f.get(1));return 0;}catch(IOException e){throw new RuntimeException(e);}});
            wrapper.rawset("close",(JavaFunction)(f,c)->{try{writer.close();return 0;}catch(IOException e){throw new RuntimeException(e);}});
            return frame.push(wrapper);
        });
        env.rawset("rawRead",(JavaFunction)(frame,n)->{
            try {Path p=Path.of(LuaManager.getLuaCacheDir()).resolve((String)frame.get(0));return frame.push(Files.exists(p)?Files.readString(p,StandardCharsets.UTF_8):null);}
            catch(IOException e){throw new RuntimeException(e);}
        });
        env.rawset("useExistingProfile",(JavaFunction)(frame,n)->{
            try {
                Path target=audit.resolve("existing/Lua");Files.createDirectories(target);
                Path real=Path.of("C:/Users/WINDOWS/Zomboid/Lua");
                Files.copy(real.resolve("ModFolders.cfg"),target.resolve("ModFolders.cfg"));
                try(var stream=Files.walk(real.resolve("ModTag"))) {
                    for(Path from:stream.toList()) {
                        Path to=target.resolve("ModTag").resolve(real.resolve("ModTag").relativize(from));
                        if(Files.isDirectory(from))Files.createDirectories(to);else Files.copy(from,to);
                    }
                }
                ZomboidFileSystem.instance.setCacheDir(target.getParent().toString());
                excluded.clear();return 0;
            }catch(Exception e){throw new RuntimeException(e);}
        });
        env.rawset("SELF_ID","中文模组备注与分类预设");
        env.rawset("CN_NAME","用户改名后的大类");env.rawset("CN_NOTE","用户自己修改的中文备注");
        KahluaTable expected=platform.newTable();int i=1;
        for(String line:Files.readAllLines(root.resolve("tests/catalog-expected.tsv"),StandardCharsets.UTF_8)) {
            String[] parts=line.split("\t",-1);KahluaTable item=platform.newTable();
            item.rawset("id",parts[0]);item.rawset("group",parts[1]);item.rawset("note",parts[2]);expected.rawset((double)i++,item);
        }
        env.rawset("EXPECTED",expected);
        run(thread,env,root.resolve("tests/native.lua"));
        System.out.println("NATIVE_AUDIT="+audit);
    }
    static Object run(KahluaThread thread,KahluaTable env,Path path)throws IOException {
        return thread.call(LuaCompiler.loadstring(Files.readString(path,StandardCharsets.UTF_8),path.toString(),env),null);
    }
}
