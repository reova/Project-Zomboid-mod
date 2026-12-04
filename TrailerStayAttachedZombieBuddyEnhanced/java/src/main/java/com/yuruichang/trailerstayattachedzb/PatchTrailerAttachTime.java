package com.yuruichang.trailerstayattachedzb;

import me.zed_0xff.zombie_buddy.annotations.Patch;
import zombie.vehicles.BaseVehicle;

@Patch(
        className = "zombie.vehicles.BaseVehicle",
        methodName = "checkTrailerAttachTime",
        warmUp = true,
        strictMatch = true)
public final class PatchTrailerAttachTime {
    private PatchTrailerAttachTime() {
    }

    @Patch.OnExit(suppress = Throwable.class)
    public static void exit(@Patch.This BaseVehicle vehicle) {
        ConstraintSupport.softenEnhancedYawLimit(vehicle);
    }
}
