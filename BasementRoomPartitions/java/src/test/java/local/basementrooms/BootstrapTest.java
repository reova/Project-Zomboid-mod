package local.basementrooms;

import java.nio.file.*;
import se.krka.kahlua.j2se.J2SEPlatform;
import se.krka.kahlua.luaj.compiler.LuaCompiler;
import se.krka.kahlua.vm.*;

final class BootstrapTest {
    static void run(Path root) throws Exception {
        var platform = J2SEPlatform.getInstance();
        KahluaTable env = platform.newEnvironment();
        KahluaThread thread = new KahluaThread(platform, env);
        var owner = KahluaThread.class.getDeclaredField("debugOwnerThread");
        owner.setAccessible(true); owner.set(thread, Thread.currentThread());
        execute(thread, env, Files.readString(root.resolve("tests/bootstrap.lua")), "BRP-test-setup");
        String bootstrap = Files.readString(root.resolve("Contents/mods/BasementRoomPartitions/42/media/lua/shared/BRP/Bootstrap.lua"));
        execute(thread, env, bootstrap, "BRP-bootstrap");
        execute(thread, env, "runAssertions()", "BRP-bootstrap-tests");
    }
    private static void execute(KahluaThread thread, KahluaTable env, String source, String name) throws Exception {
        Object[] result = thread.pcall(LuaCompiler.loadstring(source, name, env), new Object[0]);
        if (!Boolean.TRUE.equals(result[0])) throw new AssertionError(name + ": " + java.util.Arrays.toString(result));
    }
}
