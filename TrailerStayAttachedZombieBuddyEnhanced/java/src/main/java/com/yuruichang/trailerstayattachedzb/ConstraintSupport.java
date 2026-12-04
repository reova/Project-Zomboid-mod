package com.yuruichang.trailerstayattachedzb;

import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.ConcurrentMap;
import java.util.concurrent.atomic.AtomicBoolean;

import org.joml.Vector3f;

import zombie.core.physics.Bullet;
import zombie.network.GameClient;
import zombie.network.GameServer;
import zombie.vehicles.BaseVehicle;
import zombie.vehicles.VehicleManager;

public final class ConstraintSupport {
    public static final float MAX_JACKKNIFE_RADIANS = (float) Math.toRadians(45.0);
    public static final float ROLL_LIMIT_RADIANS = (float) Math.toRadians(45.0);
    public static final float PITCH_LIMIT_RADIANS = (float) Math.toRadians(3.0);
    public static final float ATTACHING_ERP = 0.02f;
    public static final float DEFAULT_ERP = 0.20f;
    public static final float YAW_LIMIT_ERP = 0.10f;
    public static final int YAW_AXIS_INDEX = 4;

    private static final ConcurrentMap<Integer, EnhancedConstraintState> ENHANCED_CONSTRAINTS =
            new ConcurrentHashMap<>();

    private ConstraintSupport() {
    }

    public static boolean rebuildTrailerConstraint(
            BaseVehicle towing,
            BaseVehicle trailer,
            String towingAttachment,
            String trailerAttachment) {
        if (towing == null || trailer == null || towing == trailer || GameServer.server) {
            return false;
        }
        if (!isLinkedTrailerConstraint(towing, trailer)) {
            return false;
        }
        if (GameClient.client && (!towing.isLocalPhysicSim() || !trailer.isLocalPhysicSim())) {
            return false;
        }

        int oldConstraint = towing.constraintTowing;
        if (oldConstraint < 0 || trailer.constraintTowing != oldConstraint) {
            return false;
        }

        Vector3f towingLocal = towing.getTowingLocalPos(towingAttachment, new Vector3f());
        Vector3f trailerLocal = trailer.getTowedByLocalPos(trailerAttachment, new Vector3f());
        if (towingLocal == null || trailerLocal == null) {
            return false;
        }

        int replacement = Bullet.add6DofConstraint(
                towing.vehicleId,
                trailer.vehicleId,
                towingLocal.x, towingLocal.y, towingLocal.z,
                trailerLocal.x, trailerLocal.y, trailerLocal.z,
                0.0f, 0.0f, 0.0f,
                0.0f, 0.0f, 0.0f,
                -ROLL_LIMIT_RADIANS, -MAX_JACKKNIFE_RADIANS, -PITCH_LIMIT_RADIANS,
                ROLL_LIMIT_RADIANS, MAX_JACKKNIFE_RADIANS, PITCH_LIMIT_RADIANS);

        if (replacement < 0) {
            return false;
        }

        try {
            Bullet.removeConstraint(oldConstraint);
        } catch (Throwable error) {
            try {
                Bullet.removeConstraint(replacement);
            } catch (Throwable cleanupError) {
                error.addSuppressed(cleanupError);
            }
            RuntimeStatus.recordError("replace trailer constraint", error);
            return false;
        }

        towing.constraintTowing = replacement;
        trailer.constraintTowing = replacement;
        ENHANCED_CONSTRAINTS.remove(oldConstraint);
        EnhancedConstraintState state = new EnhancedConstraintState(towing.vehicleId, trailer.vehicleId);
        ENHANCED_CONSTRAINTS.put(replacement, state);
        applyErp(replacement, towing.isAttachingTrailer(), state);
        RuntimeStatus.recordConstraintRebuilt();
        return true;
    }

    public static boolean shouldBlockConstraintImpulse(
            int constraintId,
            int firstVehicleId,
            int secondVehicleId) {
        VehicleManager manager = VehicleManager.instance;
        if (manager == null) {
            return false;
        }

        BaseVehicle first = manager.getVehicleByID((short) firstVehicleId);
        BaseVehicle second = manager.getVehicleByID((short) secondVehicleId);
        if (!isLinkedTrailerConstraint(first, second)) {
            return false;
        }
        if (first.constraintTowing != constraintId || second.constraintTowing != constraintId) {
            return false;
        }

        RuntimeStatus.recordImpulseBlocked();
        return true;
    }

    public static void softenEnhancedYawLimit(BaseVehicle vehicle) {
        if (vehicle == null) {
            return;
        }

        int constraintId = vehicle.constraintTowing;
        EnhancedConstraintState state = ENHANCED_CONSTRAINTS.get(constraintId);
        if (state == null || state.isYawFinalized() || vehicle.isAttachingTrailer()) {
            return;
        }

        BaseVehicle partner = vehicle.getTowingPartner();
        if (!isLinkedTrailerConstraint(vehicle, partner)
                || !state.matches(vehicle.vehicleId, partner.vehicleId)) {
            return;
        }

        finalizeYawErp(constraintId, state, "soften trailer yaw limit");
    }

    private static void finalizeYawErp(
            int constraintId,
            EnhancedConstraintState state,
            String operation) {
        if (!state.tryBeginYawFinalization()) {
            return;
        }

        try {
            Bullet.setConstraintERP(constraintId, YAW_LIMIT_ERP, YAW_AXIS_INDEX);
        } catch (Throwable error) {
            state.resetYawFinalization();
            RuntimeStatus.recordError(operation, error);
        }
    }

    public static boolean isLinkedTrailerConstraint(BaseVehicle first, BaseVehicle second) {
        if (first == null || second == null || first == second) {
            return false;
        }
        if (first.constraintTowing < 0 || second.constraintTowing != first.constraintTowing) {
            return false;
        }

        boolean linked = (first.getVehicleTowing() == second && second.getVehicleTowedBy() == first)
                || (second.getVehicleTowing() == first && first.getVehicleTowedBy() == second);
        return linked && isTrailerPair(first, second);
    }

    public static boolean isTrailerPair(BaseVehicle first, BaseVehicle second) {
        return first != null && second != null
                && isTrailerPairNames(first.getScriptName(), second.getScriptName());
    }

    public static boolean isTrailerPairNames(String firstScriptName, String secondScriptName) {
        return containsTrailer(firstScriptName) || containsTrailer(secondScriptName);
    }

    private static boolean containsTrailer(String scriptName) {
        return scriptName != null && scriptName.contains("Trailer");
    }

    private static void applyErp(
            int constraintId,
            boolean attaching,
            EnhancedConstraintState state) {
        float erp = attaching ? ATTACHING_ERP : DEFAULT_ERP;
        try {
            for (int axis = 0; axis < 6; axis++) {
                Bullet.setConstraintERP(constraintId, erp, axis);
            }
            if (!attaching) {
                finalizeYawErp(constraintId, state, "configure trailer constraint yaw ERP");
            }
        } catch (Throwable error) {
            RuntimeStatus.recordError("configure trailer constraint ERP", error);
        }
    }

    static final class EnhancedConstraintState {
        private final short towingVehicleId;
        private final short trailerVehicleId;
        private final AtomicBoolean yawFinalized = new AtomicBoolean();

        EnhancedConstraintState(short towingVehicleId, short trailerVehicleId) {
            this.towingVehicleId = towingVehicleId;
            this.trailerVehicleId = trailerVehicleId;
        }

        boolean matches(short first, short second) {
            return (towingVehicleId == first && trailerVehicleId == second)
                    || (towingVehicleId == second && trailerVehicleId == first);
        }

        boolean isYawFinalized() {
            return yawFinalized.get();
        }

        boolean tryBeginYawFinalization() {
            return yawFinalized.compareAndSet(false, true);
        }

        void resetYawFinalization() {
            yawFinalized.set(false);
        }
    }
}
