package local.vpcompat;

import java.lang.instrument.Instrumentation;
import java.lang.reflect.Field;
import java.util.Set;
import me.zed_0xff.zombie_buddy.ZombieBuddy;

public final class Main {
    // beta2 is unverified; beta1 and beta3 ship a byte-identical ModJarInjector.
    private static final Set<String> SUPPORTED = Set.of("3.0.0-beta1", "3.0.0-beta3");

    private Main() {}

    public static void main(String[] args) {
        try {
            if (!SUPPORTED.contains(ZombieBuddy.getVersion())) {
                System.out.println("[ViewpointZB3Compatibility] Skipped unsupported ZombieBuddy " + ZombieBuddy.getVersion());
                return;
            }
            Field field = Class.forName("me.zed_0xff.zombie_buddy.Loader").getDeclaredField("g_instrumentation");
            field.setAccessible(true);
            install((Instrumentation) field.get(null));
        } catch (Throwable error) {
            System.err.println("[ViewpointZB3Compatibility] Installation failed; restart with this mod before Viewpoint: " + error);
            error.printStackTrace();
        }
    }

    public static synchronized void install(Instrumentation instrumentation) throws Exception {
        if (RuntimeFix.instrumentation != null) return;
        if (instrumentation == null || !instrumentation.isRetransformClassesSupported()) {
            throw new IllegalStateException("Retransformation unavailable");
        }
        Class<?> injector = Class.forName(InjectorTransformer.TARGET.replace('/', '.'));
        if (!instrumentation.isModifiableClass(injector)) throw new IllegalStateException("Injector is not modifiable");
        InjectorTransformer transformer = new InjectorTransformer();
        RuntimeFix.instrumentation = instrumentation;
        instrumentation.addTransformer(transformer, true);
        try {
            instrumentation.retransformClasses(injector);
            if (!transformer.applied) throw new IllegalStateException("Injector bytecode differs from supported versions");
        } catch (Throwable error) {
            instrumentation.removeTransformer(transformer);
            RuntimeFix.instrumentation = null;
            throw error;
        }
        System.out.println("[ViewpointZB3Compatibility] Active: Viewpoint class ordering and resources; official core unchanged");
    }
}
