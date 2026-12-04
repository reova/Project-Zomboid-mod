package com.yuruichang.alwayslightrainzb;
import me.zed_0xff.zombie_buddy.annotations.Patch;
@Patch(className = "zombie.audio.parameters.ParameterWindIntensity", methodName = "calculateCurrentValue", warmUp = true, strictMatch = true)
public final class PatchLightWind {
    @Patch.OnExit
    public static void exit(@Patch.Return(readOnly = false) float value) { value = LightRain.map(value); }
}
