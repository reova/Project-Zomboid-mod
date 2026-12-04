import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import se.krka.kahlua.j2se.J2SEPlatform;
import se.krka.kahlua.luaj.compiler.LuaCompiler;
import se.krka.kahlua.vm.*;

/** Runs untouched upstream Lua in the installed game's VM; file APIs are isolated test doubles. */
public final class SRJFixTests {
    public static void main(String[] args) throws Exception {
        Path root = Path.of(args[0]).toAbsolutePath();
        J2SEPlatform platform = new J2SEPlatform();
        KahluaTable env = platform.newEnvironment();
        LuaCompiler.rewriteEvents = false;
        // Inject native Java strings, as player names arrive from game APIs.
        // This also keeps the test independent of source-literal lexer encoding.
        KahluaTable samples = platform.newTable();
        samples.rawset("chinese", "中文");
        samples.rawset("cyrillic", "Иван");
        samples.rawset("accent", "café");
        samples.rawset("accentNext", "Éa");
        samples.rawset("emoji", "😀");
        env.rawset("U", samples);
        env.rawset("print", (JavaFunction) (frame, count) -> {
            StringBuilder out = new StringBuilder();
            for (int i = 0; i < count; i++) {
                if (i > 0) out.append('\t');
                out.append(String.valueOf(frame.get(i)));
            }
            System.out.println(out);
            return 0;
        });
        env.rawset("loadModule", (JavaFunction) (frame, count) -> {
            try {
                Path file = root.resolve((String) frame.get(0));
                String code = Files.readString(file, StandardCharsets.UTF_8);
                LuaClosure closure = LuaCompiler.loadstring(code, file.toString(), env);
                KahluaThread thread = new KahluaThread(platform, env);
                thread.debugOwnerThread = Thread.currentThread();
                return frame.push(thread.call(closure, null));
            } catch (Exception e) {
                throw new RuntimeException(e);
            }
        });
        env.rawset("utf8Bytes", (JavaFunction) (frame, count) -> {
            byte[] bytes = ((String) frame.get(0)).getBytes(StandardCharsets.UTF_8);
            KahluaTable result = platform.newTable();
            for (int i = 0; i < bytes.length; i++) result.rawset((double) (i + 1), (double) (bytes[i] & 255));
            return frame.push(result);
        });
        env.rawset("utf8Length", (JavaFunction) (frame, count) ->
            frame.push((double) ((String) frame.get(0)).getBytes(StandardCharsets.UTF_8).length));
        env.rawset("toUnicodeUnits", (JavaFunction) (frame, count) -> {
            String value = (String) frame.get(0);
            StringBuilder out = new StringBuilder();
            for (int i = 0; i < value.length(); i++) {
                if (i > 0) out.append(' ');
                out.append(String.format("%04X", (int) value.charAt(i)));
            }
            return frame.push(out.toString());
        });
        env.rawset("AUDIT_ROOT", root.toString().replace('\\', '/'));
        String script = Files.readString(root.resolve("test_ledger_fix.lua"), StandardCharsets.UTF_8);
        LuaClosure closure = LuaCompiler.loadstring(script, "audit.lua", env);
        KahluaThread thread = new KahluaThread(platform, env);
        thread.debugOwnerThread = Thread.currentThread();
        thread.call(closure, null);
    }
}
