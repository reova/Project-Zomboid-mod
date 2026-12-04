package com.yuruichang.rainmute;

import java.util.Locale;

import fmod.fmod.FMODManager;
import fmod.fmod.FMOD_STUDIO_PARAMETER_ID;
import fmod.javafmod;
import fmod.javafmodJNI;
import me.zed_0xff.zombie_buddy.Exposer;
import zombie.AmbientStreamManager;
import zombie.BaseAmbientStreamManager;
import zombie.iso.weather.ClimateManager;

/**
 * Minimal ZombieBuddy bridge for Rain Sound Mute.
 *
 * The vanilla Build 42.20 rain layer is played by AmbientStreamManager through
 * FMOD Studio event instances. It is not reachable from pure Lua: the ambient
 * loop list is a Java field without a Lua getter, and FMOD itself is a Java
 * native wrapper. This class therefore exposes only two operations to Lua:
 * mute (force every vanilla rain layer to silence) and restore (stop
 * interfering). It never touches weather gameplay, visuals, thunder, wind,
 * birds or other ambience.
 *
 * Every rendered frame the game rewrites rain-loop volumes and the global
 * RainIntensity parameter, so Lua calls {@link #enforce()} on OnRenderTick
 * after the vanilla ambient update has run.
 */
@Exposer.LuaClass(name = "RainMute.Native")
public final class RainMuteNative {
    private static final String VERSION = "1.0.0";
    private static final long SURFACE_APPLY_INTERVAL_MS = 500L;

    private static volatile boolean muted = false;

    // RainIntensity is a layer gate in Build 42.20, not a continuous gain.
    // Rapidly toggling it can permanently stop the nested rain event, so it is
    // only written when the scaled value actually changes.
    private static volatile float lastGlobalRainScaledValue = Float.NaN;
    private static volatile float lastGlobalRainOriginalValue = Float.NaN;
    private static volatile boolean globalRainParameterApplied;

    private static volatile int enforcedRainLoopCount;
    private static volatile boolean rainLoopEnforcementObserved;
    private static volatile String rainLoopEnforcementError = "";

    private static volatile long rainSurfaceEventDescription;
    private static volatile String rainSurfaceEventPath = "unresolved";
    private static volatile int rainSurfaceInstanceCount;
    private static volatile boolean rainSurfacePatchObserved;
    private static volatile long lastSurfaceApplyMs;
    private static volatile String rainSurfaceLastError = "";

    private RainMuteNative() {
    }

    public static String getVersion() {
        return VERSION;
    }

    public static boolean getMuted() {
        return muted;
    }

    /**
     * Selects original rain (false) or fully muted rain (true) and applies the
     * state immediately.
     */
    public static void setMuted(boolean value) {
        muted = value;
        enforce();
    }

    public static String getDiagnostics() {
        return "muted=" + muted
                + ", globalRainApplied=" + globalRainParameterApplied
                + ", globalRainOriginal=" + lastGlobalRainOriginalValue
                + ", globalRainScaled=" + lastGlobalRainScaledValue
                + ", enforcedRainLoops=" + enforcedRainLoopCount
                + ", rainLoopObserved=" + rainLoopEnforcementObserved
                + ", rainSurfaceEvent=" + rainSurfaceEventPath
                + ", activeRainSurfaceInstances=" + rainSurfaceInstanceCount
                + ", rainSurfacePatched=" + rainSurfacePatchObserved
                + (rainLoopEnforcementError.isEmpty() ? "" : ", loopError=" + rainLoopEnforcementError)
                + (rainSurfaceLastError.isEmpty() ? "" : ", surfaceError=" + rainSurfaceLastError);
    }

    /**
     * Re-applies the selected mute state after the vanilla ambient manager has
     * written its own rain volumes. Called by Lua every rendered frame.
     */
    public static void enforce() {
        enforceGlobalRainParameter();
        enforceRainLoops();
        applyRainSurfaces();
    }

    private static void enforceGlobalRainParameter() {
        try {
            FMODManager manager = FMODManager.instance;
            ClimateManager climate = ClimateManager.getInstance();
            if (manager == null || climate == null) {
                globalRainParameterApplied = false;
                return;
            }

            FMOD_STUDIO_PARAMETER_ID parameterID = manager.getParameterID("RainIntensity");
            if (parameterID == null) {
                globalRainParameterApplied = false;
                return;
            }

            float original = climate.getRainIntensity();
            float scaled = muted ? 0.0f : original;
            if (scaled == lastGlobalRainScaledValue) {
                return;
            }

            lastGlobalRainScaledValue = scaled;
            lastGlobalRainOriginalValue = original;
            int result = javafmod.FMOD_Studio_System_SetParameterByID(parameterID, scaled, false);
            globalRainParameterApplied = result == 0;
        } catch (Throwable error) {
            globalRainParameterApplied = false;
        }
    }

    private static void enforceRainLoops() {
        try {
            BaseAmbientStreamManager baseManager = AmbientStreamManager.getInstance();
            if (!(baseManager instanceof AmbientStreamManager manager)) {
                enforcedRainLoopCount = 0;
                return;
            }

            int applied = 0;
            for (AmbientStreamManager.AmbientLoop loop : manager.rainAmbient) {
                if (loop == null || loop.emitter == null || loop.channel == 0L) {
                    continue;
                }

                // When restoring, the game's own volume is written back so the
                // transition is seamless. When muted, every rain loop is forced
                // to silence after the vanilla update has set its volume.
                float vanillaVolume = loop.currVol * loop.volumedelta;
                float selectedVolume = muted ? 0.0f : vanillaVolume;
                loop.emitter.setVolume(loop.channel, selectedVolume);
                loop.emitter.tick();
                applied++;
            }

            enforcedRainLoopCount = applied;
            rainLoopEnforcementObserved |= applied > 0;
            rainLoopEnforcementError = "";
        } catch (Throwable error) {
            rainLoopEnforcementError = error.getClass().getSimpleName() + ": " + String.valueOf(error.getMessage());
        }
    }

    /**
     * Mutes the hidden rain-surface instances (raindrops on ground/roof). They
     * keep their volume until the game spawns or recreates them, so a 500 ms
     * poll is enough and avoids enumerating FMOD instances every frame.
     */
    private static void applyRainSurfaces() {
        long now = System.currentTimeMillis();
        if (now - lastSurfaceApplyMs < SURFACE_APPLY_INTERVAL_MS) {
            return;
        }
        lastSurfaceApplyMs = now;

        try {
            long eventDescription = resolveRainSurfaceEventDescription();
            if (eventDescription == 0L) {
                rainSurfaceInstanceCount = 0;
                return;
            }

            int count = javafmodJNI.FMOD_Studio_EventDescription_GetInstanceCount(eventDescription);
            if (count < 0) {
                // Stale native handle after a bank/world reload; re-resolve on
                // the next poll.
                rainSurfaceEventDescription = 0L;
                rainSurfaceEventPath = "unresolved";
                rainSurfaceInstanceCount = 0;
                rainSurfaceLastError = "GetInstanceCount FMOD result " + count;
                return;
            }
            if (count == 0) {
                rainSurfaceInstanceCount = 0;
                return;
            }

            long[] instances = new long[count];
            int listResult = javafmodJNI.FMOD_Studio_EventDescription_GetInstanceList(eventDescription, instances);
            if (listResult != 0) {
                rainSurfaceInstanceCount = 0;
                rainSurfaceLastError = "GetInstanceList FMOD result " + listResult;
                return;
            }

            int applied = 0;
            float targetVolume = muted ? 0.0f : 1.0f;
            for (int i = 0; i < instances.length; i++) {
                if (instances[i] != 0L) {
                    int volumeResult = javafmod.FMOD_Studio_EventInstance_SetVolume(instances[i], targetVolume);
                    if (volumeResult == 0) {
                        applied++;
                    } else {
                        rainSurfaceLastError = "SetVolume FMOD result " + volumeResult;
                    }
                }
            }

            rainSurfaceInstanceCount = applied;
            rainSurfacePatchObserved |= applied > 0;
            if (applied == instances.length) {
                rainSurfaceLastError = "";
            }
        } catch (Throwable error) {
            rainSurfaceInstanceCount = 0;
            rainSurfaceLastError = error.getClass().getSimpleName() + ": " + String.valueOf(error.getMessage());
        }
    }

    private static long resolveRainSurfaceEventDescription() {
        if (rainSurfaceEventDescription != 0L) {
            return rainSurfaceEventDescription;
        }

        String[] hiddenPaths = {
                "event:/_Internal/_RainSurface",
                "event:/_Internal/RainSurface",
                "_Internal/_RainSurface"
        };
        for (String path : hiddenPaths) {
            long directDescription = javafmod.FMOD_Studio_System_GetEvent(path);
            if (directDescription != 0L) {
                rainSurfaceEventDescription = directDescription;
                rainSurfaceEventPath = path + " (direct)";
                return rainSurfaceEventDescription;
            }
        }

        FMODManager manager = FMODManager.instance;
        if (manager == null) {
            rainSurfaceEventPath = "FMODManager unavailable";
            return 0L;
        }

        for (String path : manager.getEventPathList()) {
            String lower = path.toLowerCase(Locale.ENGLISH);
            if (lower.endsWith("/_rainsurface")) {
                rainSurfaceEventDescription = javafmod.FMOD_Studio_System_GetEvent(path);
                if (rainSurfaceEventDescription != 0L) {
                    rainSurfaceEventPath = path;
                    return rainSurfaceEventDescription;
                }
            }
        }

        rainSurfaceEventPath = "not found";
        return 0L;
    }

    static void resetForTests() {
        muted = false;
        lastGlobalRainScaledValue = Float.NaN;
        lastGlobalRainOriginalValue = Float.NaN;
        globalRainParameterApplied = false;
        enforcedRainLoopCount = 0;
        rainLoopEnforcementObserved = false;
        rainLoopEnforcementError = "";
        rainSurfaceEventDescription = 0L;
        rainSurfaceEventPath = "unresolved";
        rainSurfaceInstanceCount = 0;
        rainSurfacePatchObserved = false;
        lastSurfaceApplyMs = 0L;
        rainSurfaceLastError = "";
    }
}
