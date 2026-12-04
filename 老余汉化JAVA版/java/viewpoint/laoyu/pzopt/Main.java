package laoyu.pzopt;

import java.lang.instrument.Instrumentation;
import java.lang.reflect.Field;
import java.util.concurrent.atomic.AtomicBoolean;

public final class Main {
    private static final AtomicBoolean INSTALLED = new AtomicBoolean();
    public static void main(String[] args) {
        try {
            Field field = Class.forName("me.zed_0xff.zombie_buddy.Loader").getDeclaredField("g_instrumentation");
            field.setAccessible(true);
            premain(null, (Instrumentation)field.get(null));
            LayoutText.install();
        } catch (Throwable error) {
            System.err.println("[LaoYu PZ Optimization CN] install failed: " + error);
        }
    }
    public static void premain(String args, Instrumentation inst) {
        if (inst == null || !INSTALLED.compareAndSet(false, true)) return;
        inst.addTransformer(new DisplayTransformer(), true);
        inst.addTransformer(new LuaBridgeTransformer(), true);
        for (Class<?> type : inst.getAllLoadedClasses()) {
            if ((!type.getName().equals("pzopt.Overlay") && !type.getName().equals("zombie.Lua.LuaManager"))
                    || !inst.isModifiableClass(type)) continue;
            try { inst.retransformClasses(type); }
            catch (Throwable error) { System.err.println("[LaoYu PZ Optimization CN] skipped overlay: " + error); }
        }
    }
}
