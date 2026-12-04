package com.yuruichang.zerovehiclecargomass;

import me.zed_0xff.zombie_buddy.annotations.Patch;
import zombie.vehicles.BaseVehicle;

@Patch(
        className = "zombie.vehicles.BaseVehicle",
        methodName = "updateTotalMass",
        warmUp = true,
        strictMatch = true)
public final class PatchUpdateTotalMass {
    private PatchUpdateTotalMass() {
    }

    @Patch.OnEnter(skipOn = true)
    public static boolean enter(@Patch.This BaseVehicle vehicle) {
        return VehicleMassRuntime.applyCargoFreeMass(vehicle);
    }
}
