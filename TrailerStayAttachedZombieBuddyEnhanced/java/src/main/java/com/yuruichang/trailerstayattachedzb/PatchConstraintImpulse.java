package com.yuruichang.trailerstayattachedzb;

import me.zed_0xff.zombie_buddy.annotations.Patch;

@Patch(
        className = "zombie.core.physics.Bullet",
        methodName = "onVehicleConstraintImpulse",
        warmUp = true)
public final class PatchConstraintImpulse {
    private PatchConstraintImpulse() {
    }

    @Patch.OnEnter(skipOn = true)
    public static boolean enter(
            @Patch.Argument(0) int constraintId,
            @Patch.Argument(1) int firstVehicleId,
            @Patch.Argument(2) int secondVehicleId,
            @Patch.Argument(3) float impulse) {
        try {
            return ConstraintSupport.shouldBlockConstraintImpulse(
                    constraintId,
                    firstVehicleId,
                    secondVehicleId);
        } catch (Throwable error) {
            RuntimeStatus.recordError("constraint impulse advice", error);
            return false;
        }
    }
}
