import java.io.*;
import java.nio.charset.StandardCharsets;
import java.nio.file.*;
import se.krka.kahlua.j2se.J2SEPlatform;
import se.krka.kahlua.luaj.compiler.LuaCompiler;
import se.krka.kahlua.vm.*;
import zombie.ZomboidFileSystem;
import zombie.Lua.LuaManager;
import zombie.gameStates.ChooseGameInfo;
import zombie.core.Translator;
import zombie.core.Languages;
import zombie.core.Language;
import java.util.Map;
import java.util.HashMap;
import java.util.function.Function;

public final class Runner {
    static KahluaThread thread;
    static KahluaTable env;
    static Path root;
    static J2SEPlatform platform;
    static Object run(Path path) throws IOException {
        var result = thread.pcall(LuaCompiler.loadstring(Files.readString(path, StandardCharsets.UTF_8), path.toString(), env), new Object[0]);
        if (!Boolean.TRUE.equals(result[0])) throw new AssertionError(java.util.Arrays.toString(result));
        return result.length > 1 ? result[1] : null;
    }
    public static void main(String[] args) throws Exception {
        root = Path.of(args[0]).toAbsolutePath();
        Path game = Path.of(args[1]).toAbsolutePath();
        platform = new J2SEPlatform();
        env = platform.newEnvironment();
        LuaCompiler.rewriteEvents = false;
        thread = new KahluaThread(platform, env);
        thread.debugOwnerThread = Thread.currentThread();
        env.rawset("GAME_LUA", game.resolve("media/lua/client").toString().replace('\\', '/'));
        env.rawset("MODTAG_LUA", args[2].replace('\\', '/'));
        env.rawset("dofile", (JavaFunction)(frame, n) -> {
            try { return frame.push(run(root.resolve((String)frame.get(0)))); }
            catch (Exception e) { throw new RuntimeException(e); }
        });
        env.rawset("print", (JavaFunction)(frame, n) -> {
            for (int i = 0; i < n; i++) System.out.print((i == 0 ? "" : " ") + frame.get(i));
            System.out.println(); return 0;
        });
        run(root.resolve("tests/behavior.lua"));

        ZomboidFileSystem.instance.init();
        Path cache = root.resolve("build/native-" + System.currentTimeMillis());
        Files.createDirectories(cache);
        ZomboidFileSystem.instance.setCacheDir(cache.toString());
        env.rawset("CN_ID", "中文模组/子模块:试验");
        env.rawset("CN_NOTE", "车辆说明\n\n操作：右键菜单\n[依赖] 100% + (组合) 😀\n");
        env.rawset("cacheFileExists", (JavaFunction)(frame, n) -> frame.push(LuaManager.GlobalObject.cacheFileExists((String)frame.get(0))));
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
        env.rawset("getFileWriter", (JavaFunction)(frame, n) -> {
            var writer = LuaManager.GlobalObject.getFileWriter((String)frame.get(0), true, false);
            if (writer == null) return frame.push((Object)null);
            KahluaTable wrapper = platform.newTable();
            wrapper.rawset("write", (JavaFunction)(f, c) -> {
                try { writer.write((String)f.get(1)); return 0; } catch (IOException e) { throw new RuntimeException(e); }
            });
            wrapper.rawset("close", (JavaFunction)(f, c) -> {
                try { writer.close(); return 0; } catch (IOException e) { throw new RuntimeException(e); }
            });
            return frame.push(wrapper);
        });
        run(root.resolve("tests/native.lua"));
        var info = ChooseGameInfo.readModInfo(root.resolve("Contents/mods/ModPersonalNotes").toString());
        if (info == null || !"ModPersonalNotes".equals(info.getId())) throw new AssertionError("Mod metadata not discovered");
        if (!"模组详细备注 - Mod Personal Notes".equals(info.getName())) throw new AssertionError("Bilingual name not discovered");
        if (!"老余".equals(info.getAuthor())) throw new AssertionError("Incorrect mod author");
        if (info.getPosterCount() != 1 || !Files.isRegularFile(Path.of(info.getPoster(0)))) throw new AssertionError("Missing mod poster");
        System.out.println("PASS native: game file interfaces, Chinese, emoji, multiline, backup, metadata");
        Languages.instance.init();
        var fill = Translator.class.getDeclaredMethod("tryFillMapFromFile", String.class, String.class, Map.class, Language.class, Function.class);
        fill.setAccessible(true);
        env.rawset("selectLanguage", (JavaFunction)(frame, n) -> {
            try {
                var language = Languages.instance.getByName((String)frame.get(0));
                if (language == null) throw new AssertionError("Unknown language");
                Translator.setLanguage(language);
                Map<String, String> translations = new HashMap<>();
                String dir = root.resolve("Contents/mods/ModPersonalNotes/42").toString();
                fill.invoke(null, dir, "UI", translations, Languages.instance.getByName("EN"), Function.identity());
                fill.invoke(null, dir, "UI", translations, language, Function.identity());
                if (translations.size() != 12) throw new AssertionError("Missing translations");
                Translator.getUI().clear();
                Translator.getUI().putAll(translations);
                return 0;
            } catch (Exception e) { throw new RuntimeException(e); }
        });
        env.rawset("getText", (JavaFunction)(frame, n) -> frame.push(Translator.getText((String)frame.get(0))));
        env.rawset("CN_EDIT", "编辑备注");
        env.rawset("CN_ORIGINAL", "模组说明");
        env.rawset("CN_SAVED", "已保存");
        run(root.resolve("tests/language.lua"));
        System.out.println("NATIVE_CACHE=" + cache);
    }
}
