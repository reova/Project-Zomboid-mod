package com.yuruichang.rainmute;

import java.lang.reflect.Method;
import java.lang.reflect.Modifier;

public final class RainMuteLogicTests {
    private static int assertions;

    private RainMuteLogicTests() {
    }

    public static void main(String[] args) throws Exception {
        testStateTransitions();
        testEnforceEntryPoints();
        testDiagnosticsShape();
        System.out.println("RainMute: " + assertions + " assertions passed");
    }

    private static void testStateTransitions() {
        RainMuteNative.resetForTests();
        check(!RainMuteNative.getMuted(), "defaults to original rain");

        RainMuteNative.setMuted(true);
        check(RainMuteNative.getMuted(), "setMuted(true) selects muted rain");

        RainMuteNative.setMuted(false);
        check(!RainMuteNative.getMuted(), "setMuted(false) restores original rain");

        RainMuteNative.setMuted(true);
        RainMuteNative.setMuted(true);
        check(RainMuteNative.getMuted(), "repeated muted calls stay muted");
    }

    private static void testEnforceEntryPoints() throws Exception {
        // No FMOD/ambient manager is initialized in the offline test harness,
        // so enforce() must return silently instead of throwing.
        RainMuteNative.enforce();
        check(true, "enforce survives offline invocation");

        assertPublicStaticMethod("setMuted", boolean.class);
        assertPublicStaticMethod("getMuted");
        assertPublicStaticMethod("enforce");
        assertPublicStaticMethod("getDiagnostics");
        assertPublicStaticMethod("getVersion");
    }

    private static void testDiagnosticsShape() {
        RainMuteNative.resetForTests();
        String diagnostics = RainMuteNative.getDiagnostics();
        check(diagnostics.contains("muted=false"), "diagnostics include the muted state");
        check(diagnostics.contains("enforcedRainLoops="), "diagnostics include rain-loop enforcement");
        check(diagnostics.contains("rainSurfaceEvent="), "diagnostics include rain-surface tracking");
    }

    private static void assertPublicStaticMethod(String name, Class<?>... parameterTypes) throws Exception {
        Method method = RainMuteNative.class.getDeclaredMethod(name, parameterTypes);
        int modifiers = method.getModifiers();
        check(Modifier.isPublic(modifiers) && Modifier.isStatic(modifiers),
                name + " is public static for Lua/ZombieBuddy exposure");
    }

    private static void check(boolean condition, String message) {
        assertions++;
        if (!condition) {
            throw new AssertionError(message);
        }
    }
}
