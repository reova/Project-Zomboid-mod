import java.io.*;
import java.nio.charset.StandardCharsets;
import java.nio.file.*;
import java.util.Locale;
import java.util.regex.Pattern;
import se.krka.kahlua.j2se.J2SEPlatform;
import se.krka.kahlua.luaj.compiler.LuaCompiler;
import se.krka.kahlua.vm.*;
import zombie.ZomboidFileSystem;
import zombie.Lua.LuaManager;

public final class VerifyDetails {
    static String decode(String hex) {
        StringBuilder out = new StringBuilder();
        for (int i = 0; i < hex.length(); i += 4) out.append((char)Integer.parseInt(hex.substring(i, i+4), 16));
        return out.toString();
    }
    public static void main(String[] args) throws Exception {
        Path root = Path.of(args[0]).toAbsolutePath();
        ZomboidFileSystem.instance.init();
        ZomboidFileSystem.instance.setCacheDir(Path.of(args[1]).toAbsolutePath().toString());
        J2SEPlatform platform = new J2SEPlatform();
        KahluaTable env = platform.newEnvironment();
        KahluaThread thread = new KahluaThread(platform, env);
        thread.debugOwnerThread = Thread.currentThread();
        env.rawset("getFileReader", (JavaFunction)(frame, n) -> {
            try {
                BufferedReader reader = LuaManager.GlobalObject.getFileReader((String)frame.get(0), false);
                if (reader == null) return frame.push((Object)null);
                KahluaTable wrapper = platform.newTable();
                wrapper.rawset("readLine", (JavaFunction)(f, c) -> {
                    try { return f.push(reader.readLine()); } catch (IOException e) { throw new RuntimeException(e); }
                });
                wrapper.rawset("close", (JavaFunction)(f, c) -> {
                    try { reader.close(); return 0; } catch (IOException e) { throw new RuntimeException(e); }
                });
                return frame.push(wrapper);
            } catch (IOException e) { throw new RuntimeException(e); }
        });
        env.rawset("cacheFileExists", (JavaFunction)(f, n) -> f.push(LuaManager.GlobalObject.cacheFileExists((String)f.get(0))));
        Path storeFile = root.resolve("Contents/mods/ModPersonalNotes/42/media/lua/shared/ModPersonalNotes/Store.lua");
        KahluaTable store = (KahluaTable)thread.call(LuaCompiler.loadstring(Files.readString(storeFile), storeFile.toString(), env), null);
        int count = 0;
        for (String row : Files.readAllLines(root.resolve("data/verification.tsv"), StandardCharsets.US_ASCII)) {
            String[] fields = row.split("\t", -1);
            String id = decode(fields[0]);
            String expected = decode(fields[1]);
            String path = (String)thread.call(store.rawget("path"), new Object[]{id});
            if (!path.equals("ModPersonalNotes/" + fields[2])) throw new AssertionError("Path mismatch: " + id);
            Object raw = thread.call(store.rawget("read"), new Object[]{path});
            Object unpacked = thread.call(store.rawget("unpack"), new Object[]{id, raw});
            Object cached = thread.call(store.rawget("get"), new Object[]{id});
            if (!expected.equals(unpacked) || !expected.equals(cached)) throw new AssertionError("Note mismatch: " + id);
            var han = Pattern.compile("\\p{IsHan}{2,}").matcher(expected.split("\n", 2)[0]);
            String keyword = han.find() ? han.group() : expected.split("\n", 2)[0].toLowerCase(Locale.ROOT);
            if (!Boolean.TRUE.equals(thread.call(store.rawget("contains"), new Object[]{cached, keyword})))
                throw new AssertionError("Keyword mismatch: " + id);
            count++;
        }
        if (count != 715) throw new AssertionError("Coverage mismatch: " + count);
        System.out.println("PASS native details: " + count + " primary files, IDs, checksums, Unicode notes and keyword matches");
    }
}
