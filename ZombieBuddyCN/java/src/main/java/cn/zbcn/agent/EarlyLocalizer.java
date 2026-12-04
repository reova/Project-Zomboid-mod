package cn.zbcn.agent;

import java.lang.instrument.Instrumentation;
import java.lang.reflect.Field;
import java.net.URL;
import java.nio.file.Files;
import java.nio.file.Path;
import java.security.CodeSource;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.atomic.AtomicBoolean;

/**
 * Installs the display-string localization transformer into the running JVM.
 *
 * <p>Two entry points share this class:
 * <ul>
 *   <li>ZombieBuddy {@code javaPreload} (parent game JVM): {@link #installFromJavaMod()}
 *       obtains the Instrumentation handle that ZombieBuddy itself owns and passes to its
 *       patch engine. We only use it to register one transformer that rewrites display
 *       strings in a fixed allowlist of ZombieBuddy classes; no policy, decision,
 *       signature or load-gating logic is touched.</li>
 *   <li>Java agent entry in the Swing approval subprocess (child JVM): the child is
 *       launched by ZombieBuddy's {@code SwingModApprovalFrontend} and our
 *       {@code ChildProcess.attachLocalizer} injects {@code -javaagent:<this jar>} into
 *       the command, so {@link AgentMain} receives the Instrumentation directly.</li>
 * </ul>
 *
 * <p>This class must never throw from the public install paths: a failure only means
 * the original English text is kept, which is a safe degradation.
 */
public final class EarlyLocalizer {

    /** System property holding the absolute path of our JAR, used for child-process injection. */
    public static final String JAR_PROP = "zbcn.jar.path";

    private static final AtomicBoolean TRANSFORMER_REGISTERED = new AtomicBoolean(false);
    private static final AtomicBoolean ACTIVE = new AtomicBoolean(false);

    private EarlyLocalizer() {}

    /** True once the transformer is installed for this JVM/session. */
    public static boolean isInstalled() {
        return ACTIVE.get();
    }

    /** ZombieBuddy JavaMod path (PREMAIN or MAIN phase). */
    public static void installFromJavaMod() {
        try {
            Class<?> loader = Class.forName("me.zed_0xff.zombie_buddy.Loader");
            Field f = loader.getDeclaredField("g_instrumentation");
            f.setAccessible(true);
            Instrumentation inst = (Instrumentation) f.get(null);
            install(inst, null);
        } catch (Throwable t) {
            logWarn("early localization unavailable in this ZombieBuddy version: " + t);
        }
    }

    /** Java agent entry (child Swing approval subprocess). */
    public static void install(Instrumentation inst, String ownJarPath) {
        if (inst == null) {
            logWarn("early localization skipped: no Instrumentation");
            return;
        }
        if (!TRANSFORMER_REGISTERED.compareAndSet(false, true)) {
            return;
        }
        try {
            if (ownJarPath != null && !ownJarPath.isBlank()) {
                System.setProperty(JAR_PROP, ownJarPath);
            }
            if (System.getProperty(JAR_PROP) == null) {
                String p = ownJarPathFromClass(EarlyLocalizer.class);
                if (p != null) {
                    System.setProperty(JAR_PROP, p);
                }
            }

            LocalizeTransformer transformer = new LocalizeTransformer();
            inst.addTransformer(transformer, true);

            // Retransform allowlist classes that were already loaded before we
            // registered (e.g. Loader inside ZombieBuddy's own premain).
            List<Class<?>> loaded = new ArrayList<>();
            for (Class<?> c : inst.getAllLoadedClasses()) {
                if (c != null && LocalizeTransformer.TARGET_CLASSES.contains(c.getName())) {
                    loaded.add(c);
                }
            }
            if (!loaded.isEmpty()) {
                try {
                    inst.retransformClasses(loaded.toArray(new Class<?>[0]));
                } catch (Throwable t) {
                    logWarn("retransform of already-loaded classes failed (non-fatal): " + t);
                }
            }
            ACTIVE.set(true);
            logInfo("early localization transformer installed"
                    + (loaded.isEmpty() ? "" : ("; retransformed " + loaded.size() + " loaded class(es)")));
        } catch (Throwable t) {
            logWarn("early localization install failed (safe degradation): " + t);
        }
    }

    /** Absolute path of the JAR containing {@code cls}, or null when unknown. */
    public static String ownJarPathFromClass(Class<?> cls) {
        try {
            CodeSource cs = cls.getProtectionDomain() == null ? null : cls.getProtectionDomain().getCodeSource();
            URL loc = cs == null ? null : cs.getLocation();
            if (loc == null) {
                return ModResources.sourceJar();
            }
            Path p = Path.of(loc.toURI());
            if (Files.isRegularFile(p) && p.getFileName().toString().endsWith(".jar")) {
                return p.toAbsolutePath().normalize().toString();
            }
        } catch (Throwable ignored) {
            // fall through
        }
        return ModResources.sourceJar();
    }

    static void logInfo(String msg) {
        System.out.println("[ZombieBuddyCN] " + msg);
    }

    static void logWarn(String msg) {
        System.err.println("[ZombieBuddyCN] " + msg);
    }
}
