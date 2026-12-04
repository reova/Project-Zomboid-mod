package com.yuruichang.trailerstayattachedzb;

import me.zed_0xff.zombie_buddy.annotations.Patch;
import zombie.vehicles.BaseVehicle;

@Patch(
        className = "zombie.vehicles.BaseVehicle",
        methodName = "addPointConstraint",
        warmUp = true)
public final class PatchAddPointConstraint {
    private PatchAddPointConstraint() {
    }

    @Patch.OnExit(suppress = Throwable.class)
    public static void exit(
            @Patch.This BaseVehicle towing,
            @Patch.Argument(1) BaseVehicle trailer,
            @Patch.Argument(2) String towingAttachment,
            @Patch.Argument(3) String trailerAttachment,
            @Patch.Argument(4) Boolean remoteAttach) {
        try {
            ConstraintSupport.rebuildTrailerConstraint(
                    towing,
                    trailer,
                    towingAttachment,
                    trailerAttachment);
        } catch (Throwable error) {
            RuntimeStatus.recordError("addPointConstraint advice", error);
        }
    }
}
