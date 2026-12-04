package com.yuruichang.alwayslightrainzb;

import me.zed_0xff.zombie_buddy.annotations.Patch;

/** Covers direct parameter writes made by vanilla rain ambient loops. */
@Patch(className = "fmod.javafmod",
        methodName = "FMOD_Studio_EventInstance_SetParameterByName", warmUp = true, strictMatch = true)
public final class PatchLightRainLocal {
    @Patch.OnEnter
    public static void enter(@Patch.Argument(1) String name,
            @Patch.Argument(value = 2, readOnly = false) float value) {
        value = LightRain.named(name, value);
    }
}
