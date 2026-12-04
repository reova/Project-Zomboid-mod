package com.yuruichang.rainvolumecontrol;

import me.zed_0xff.zombie_buddy.Exposer;

/** Audio-only mapping. Never modify ClimateManager or precipitation state. */
@Exposer.LuaClass(name = "LightRain.Native")
public final class LightRain {
    public static final float INTENSITY = 0.01f;
    private static volatile long globalWrites;
    private static volatile long localWrites;

    private LightRain() {}

    public static float map(float actual) {
        return Float.isFinite(actual) && actual > 0.0f ? INTENSITY : 0.0f;
    }

    // Public: ZombieBuddy inlines callers into classes in other packages.
    public static float global(float actual) {
        globalWrites++;
        return map(actual);
    }

    public static float named(String name, float actual) {
        if (!"RainIntensity".equals(name)) return actual;
        localWrites++;
        return map(actual);
    }

    public static String getDiagnostics() {
        return "v2.0.0, rain=0.01, globalWrites=" + globalWrites + ", localWrites=" + localWrites;
    }
}
