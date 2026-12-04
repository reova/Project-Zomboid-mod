package com.yuruichang.alwayslightrainzb;

import me.zed_0xff.zombie_buddy.Exposer;

/** Audio-only mapping. Never modify ClimateManager or precipitation state. */
@Exposer.LuaClass(name = "AlwaysLightRainZB.Native")
public final class LightRain {
    public static final float MULTIPLIER = 0.20f;
    private static volatile long globalWrites;
    private static volatile long localWrites;
    private static final java.lang.reflect.Method STANDALONE_STATE = findStandaloneState();

    private static java.lang.reflect.Method findStandaloneState() {
        try {
            return Class.forName("local.lightrain.Agent", false, ClassLoader.getSystemClassLoader())
                    .getMethod("isEnabled");
        } catch (ReflectiveOperationException | LinkageError absent) {
            return null;
        }
    }

    /** Read actual runtime state, not merely whether a JAR exists on disk. */
    public static boolean isStandaloneActive() {
        if (STANDALONE_STATE == null) return false;
        try { return Boolean.TRUE.equals(STANDALONE_STATE.invoke(null)); }
        catch (ReflectiveOperationException | LinkageError unavailable) { return false; }
    }

    private LightRain() {}

    public static float map(float actual) {
        if (isStandaloneActive()) return actual;
        return Float.isFinite(actual) && actual > 0.0f ? actual * MULTIPLIER : 0.0f;
    }

    // Public: ZombieBuddy inlines callers into classes in other packages.
    public static float global(float actual) {
        if (isStandaloneActive()) return actual;
        globalWrites++;
        return map(actual);
    }

    public static float named(String name, float actual) {
        if (isStandaloneActive()) return actual;
        if (!"RainIntensity".equals(name) && !"WindIntensity".equals(name)) return actual;
        localWrites++;
        return map(actual);
    }

    public static String getDiagnostics() {
        return "v1.3.0, mode=" + (isStandaloneActive() ? "standalone (ZombieBuddy processing bypassed)" : "ZombieBuddy")
                + ", rain/wind multiplier=0.20, thunder unchanged, globalWrites=" + globalWrites + ", localWrites=" + localWrites;
    }
}
