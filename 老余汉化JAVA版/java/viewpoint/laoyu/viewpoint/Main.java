package laoyu.viewpoint;

import java.lang.instrument.Instrumentation;
import java.lang.reflect.Field;
import java.util.concurrent.atomic.AtomicBoolean;

/** Optional ZombieBuddy JavaMod for Viewpoint's display and font lifecycle. */
public final class Main {
    private static final AtomicBoolean INSTALLED = new AtomicBoolean();

    public static void main(String[] args) {
        try {
            Field field = Class.forName("me.zed_0xff.zombie_buddy.Loader")
                    .getDeclaredField("g_instrumentation");
            field.setAccessible(true);
            install((Instrumentation) field.get(null));
        } catch (Throwable error) {
            System.err.println("[LaoYu Viewpoint CN] install failed: " + error);
        }
    }

    public static void premain(String args, Instrumentation inst) {
        install(inst);
    }

    private static void install(Instrumentation inst) {
        if (inst == null || !INSTALLED.compareAndSet(false, true)) return;
        inst.addTransformer(new DisplayTransformer(), true);
        inst.addTransformer(new FontTransformer(), true);
        int count = 0;
        for (Class<?> type : inst.getAllLoadedClasses()) {
            if ((!DisplayTransformer.supports(type.getName().replace('.', '/'))
                    && !FontTransformer.supports(type.getName().replace('.', '/')))
                    || !inst.isModifiableClass(type)) continue;
            try {
                inst.retransformClasses(type);
                count++;
            } catch (Throwable error) {
                System.err.println("[LaoYu Viewpoint CN] skipped " + type.getName() + ": " + error);
            }
        }
        ShaderPackText.registerLoaded();
        if (Main.class.getClassLoader().getResource("viewpoint/platform/ImGuiFrame.class") != null) CnFont.prepare();
        System.out.println("[LaoYu Viewpoint CN] display hooks ready; retransformed " + count);
    }
}
