import java.nio.file.*;
import java.nio.charset.StandardCharsets;
import java.util.*;
import se.krka.kahlua.j2se.J2SEPlatform;
import se.krka.kahlua.vm.*;
import se.krka.kahlua.luaj.compiler.LuaCompiler;

public final class Runner {
    public static void main(String[] args) throws Exception {
        Path root = Path.of(args[0]).toAbsolutePath();
        J2SEPlatform platform = new J2SEPlatform();
        KahluaTable env = platform.newEnvironment();
        LuaCompiler.rewriteEvents = false;
        KahluaThread thread = new KahluaThread(platform, env);
        thread.debugOwnerThread = Thread.currentThread();
        Map<String,Object> cache = new HashMap<>();
        env.rawset("print", (JavaFunction)(frame,n)->{
            List<String> parts=new ArrayList<>();
            for(int i=0;i<n;i++) parts.add(String.valueOf(frame.get(i)));
            System.out.println(String.join("\t",parts)); return 0;
        });
        env.rawset("require", (JavaFunction)(frame,n)->{
            String name=(String)frame.get(0);
            try {
                if(!cache.containsKey(name)) {
                    Path path=root.resolve("Contents/mods/中文模组备注与分类预设/42/media/lua/shared/"+name+".lua");
                    Object result=thread.call(LuaCompiler.loadstring(Files.readString(path,StandardCharsets.UTF_8),name,env),null);
                    cache.put(name,result);
                }
                frame.push(cache.get(name));return 1;
            } catch(Exception ex) {throw new RuntimeException(ex);}
        });
        env.rawset("runBootstrap", (JavaFunction)(frame,n)->{
            try {
                Path path=root.resolve("Contents/mods/中文模组备注与分类预设/42/media/lua/shared/000_CNModPresets.lua");
                thread.call(LuaCompiler.loadstring(Files.readString(path,StandardCharsets.UTF_8),"bootstrap",env),null);
                return 0;
            } catch(Exception ex){throw new RuntimeException(ex);}
        });
        KahluaTable expected=platform.newTable();
        int index=1;
        for(String row:Files.readAllLines(root.resolve("tests/catalog-expected.tsv"),StandardCharsets.UTF_8)) {
            String[] parts=row.split("\t",-1);
            KahluaTable item=platform.newTable();
            item.rawset("id",parts[0]); item.rawset("group",parts[1]); item.rawset("note",parts[2]);
            expected.rawset((double)index++,item);
        }
        env.rawset("EXPECTED",expected);
        env.rawset("CN_NAME", "我的自定义分类");
        env.rawset("CN_NOTE", "这是用户手动写的备注");
        env.rawset("CN_ID", "中文模组ID");
        Path test=root.resolve(args.length>1?args[1]:"tests/behavior.lua");
        thread.call(LuaCompiler.loadstring(Files.readString(test,StandardCharsets.UTF_8),test.toString(),env),null);
    }
}
