package local.vpcompat.tests;

import java.lang.instrument.Instrumentation;

public final class TestAgent {
    public static void premain(String args, Instrumentation inst) throws Exception {
        var field = Class.forName("me.zed_0xff.zombie_buddy.Loader").getDeclaredField("g_instrumentation");
        field.setAccessible(true);
        field.set(null, inst);
    }
}

