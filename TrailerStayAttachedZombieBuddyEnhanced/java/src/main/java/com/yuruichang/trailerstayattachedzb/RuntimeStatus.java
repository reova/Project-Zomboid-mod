package com.yuruichang.trailerstayattachedzb;

import java.util.concurrent.atomic.AtomicLong;

import me.zed_0xff.zombie_buddy.Exposer;

@Exposer.LuaClass(name = "TrailerStayAttachedZB.JavaStatus")
public final class RuntimeStatus {
    private static final String VERSION = "1.1.1";
    private static final AtomicLong CONSTRAINTS_REBUILT = new AtomicLong();
    private static final AtomicLong IMPULSE_CALLBACKS_BLOCKED = new AtomicLong();
    private static final AtomicLong TILT_GRACE_EPISODES = new AtomicLong();
    private static volatile String lastError = "";

    private RuntimeStatus() {
    }

    public static String getVersion() {
        return VERSION;
    }

    public static long getConstraintsRebuilt() {
        return CONSTRAINTS_REBUILT.get();
    }

    public static long getImpulseCallbacksBlocked() {
        return IMPULSE_CALLBACKS_BLOCKED.get();
    }

    public static long getTiltGraceEpisodes() {
        return TILT_GRACE_EPISODES.get();
    }

    public static String getLastError() {
        return lastError;
    }

    public static void recordConstraintRebuilt() {
        CONSTRAINTS_REBUILT.incrementAndGet();
    }

    public static void recordImpulseBlocked() {
        IMPULSE_CALLBACKS_BLOCKED.incrementAndGet();
    }

    public static void recordTiltGraceEpisode() {
        TILT_GRACE_EPISODES.incrementAndGet();
    }

    public static void recordError(String operation, Throwable error) {
        String detail = error == null ? "unknown error" : error.toString();
        lastError = operation + ": " + detail;
        System.err.println("[TrailerStayAttached_ZB_Enhanced] " + lastError);
    }
}
