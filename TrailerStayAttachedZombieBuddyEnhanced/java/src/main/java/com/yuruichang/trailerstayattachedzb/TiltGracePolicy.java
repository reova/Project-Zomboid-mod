package com.yuruichang.trailerstayattachedzb;

import java.util.Collections;
import java.util.Map;
import java.util.WeakHashMap;

public final class TiltGracePolicy {
    public static final float VANILLA_UP_DOT_MINIMUM = 0.8f;
    public static final long TILT_GRACE_MILLISECONDS = 500L;

    private static final Map<Object, Long> TILTED_SINCE = Collections.synchronizedMap(new WeakHashMap<>());

    private TiltGracePolicy() {
    }

    public static boolean shouldDelay(Object vehicleKey, int constraintId, float upDot, long nowMilliseconds) {
        if (vehicleKey == null || constraintId < 0 || upDot >= VANILLA_UP_DOT_MINIMUM) {
            clear(vehicleKey);
            return false;
        }

        Long since = TILTED_SINCE.get(vehicleKey);
        if (since == null || nowMilliseconds < since) {
            TILTED_SINCE.put(vehicleKey, nowMilliseconds);
            RuntimeStatus.recordTiltGraceEpisode();
            return true;
        }

        return nowMilliseconds - since < TILT_GRACE_MILLISECONDS;
    }

    public static void clear(Object vehicleKey) {
        if (vehicleKey != null) {
            TILTED_SINCE.remove(vehicleKey);
        }
    }

    public static void resetForTests() {
        TILTED_SINCE.clear();
    }
}
