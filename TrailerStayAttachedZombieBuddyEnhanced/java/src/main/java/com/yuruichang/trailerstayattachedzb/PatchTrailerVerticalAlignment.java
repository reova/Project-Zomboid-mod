package com.yuruichang.trailerstayattachedzb;

import me.zed_0xff.zombie_buddy.annotations.Patch;
import zombie.vehicles.BaseVehicle;

@Patch(
        className = "zombie.vehicles.BaseVehicle",
        methodName = "checkTrailerVerticalAlignment",
        warmUp = true,
        strictMatch = true)
public final class PatchTrailerVerticalAlignment {
    private PatchTrailerVerticalAlignment() {
    }

    @Patch.OnEnter(skipOn = true)
    public static boolean enter(@Patch.This BaseVehicle vehicle) {
        try {
            BaseVehicle partner = vehicle == null ? null : vehicle.getTowingPartner();
            if (!ConstraintSupport.isLinkedTrailerConstraint(vehicle, partner)) {
                TiltGracePolicy.clear(vehicle);
                return false;
            }
            return TiltGracePolicy.shouldDelay(
                    vehicle,
                    vehicle.constraintTowing,
                    vehicle.getUpVectorDot(),
                    System.currentTimeMillis());
        } catch (Throwable error) {
            RuntimeStatus.recordError("vertical alignment advice", error);
            return false;
        }
    }
}
