package com.yuruichang.trailerstayattachedzb;

import java.lang.reflect.Method;

import me.zed_0xff.zombie_buddy.annotations.Patch;

public final class ModLogicTests {
    private static int assertions;

    private ModLogicTests() {
    }

    public static void main(String[] args) throws Exception {
        testTrailerNameDetection();
        testConstraintConstants();
        testOneShotYawFinalization();
        testTiltGracePolicy();
        testPatchMetadata();
        System.out.println("TrailerStayAttachedZombieBuddyEnhanced: " + assertions + " assertions passed");
    }

    private static void testTrailerNameDetection() {
        check(ConstraintSupport.isTrailerPairNames("Base.PickUpVan", "Base.Trailer"),
                "second vehicle Trailer name is detected");
        check(ConstraintSupport.isTrailerPairNames("Mod.SuperTrailer", "Base.CarNormal"),
                "first vehicle Trailer name is detected");
        check(!ConstraintSupport.isTrailerPairNames("Base.CarNormal", "Base.PickUpVan"),
                "non-trailer rope pair is ignored");
        check(!ConstraintSupport.isTrailerPairNames(null, null),
                "null script names are safe");
    }

    private static void testConstraintConstants() {
        double degrees = Math.toDegrees(ConstraintSupport.MAX_JACKKNIFE_RADIANS);
        check(Math.abs(degrees - 45.0) < 0.001, "jackknife hard limit is 45 degrees");
        check(ConstraintSupport.YAW_AXIS_INDEX == 4, "6DoF yaw ERP uses axis 4");
        check(ConstraintSupport.YAW_LIMIT_ERP < ConstraintSupport.DEFAULT_ERP,
                "yaw stop is softer than the default constraint");
    }

    private static void testOneShotYawFinalization() {
        ConstraintSupport.EnhancedConstraintState state =
                new ConstraintSupport.EnhancedConstraintState((short) 17, (short) 23);

        check(state.matches((short) 17, (short) 23), "constraint state matches its vehicle pair");
        check(state.matches((short) 23, (short) 17), "constraint state accepts the reverse vehicle order");
        check(!state.matches((short) 17, (short) 99), "constraint state rejects another vehicle");
        check(!state.isYawFinalized(), "new constraint still needs final yaw ERP");
        check(state.tryBeginYawFinalization(), "first vehicle update claims yaw finalization");
        check(state.isYawFinalized(), "claimed yaw finalization is visible to both vehicles");
        check(!state.tryBeginYawFinalization(), "later vehicle updates cannot repeat yaw finalization");
        state.resetYawFinalization();
        check(state.tryBeginYawFinalization(), "a failed native write can be retried once");
        check(!state.tryBeginYawFinalization(), "successful retry remains one-shot");
    }

    private static void testTiltGracePolicy() {
        Object vehicle = new Object();
        TiltGracePolicy.resetForTests();
        check(TiltGracePolicy.shouldDelay(vehicle, 7, 0.79f, 1_000L),
                "first tilted frame is delayed");
        check(TiltGracePolicy.shouldDelay(vehicle, 7, 0.50f, 1_499L),
                "tilt remains delayed inside grace window");
        check(!TiltGracePolicy.shouldDelay(vehicle, 7, 0.50f, 1_500L),
                "persistent rollover is released at grace boundary");
        check(!TiltGracePolicy.shouldDelay(vehicle, 7, 0.90f, 1_600L),
                "upright vehicle clears the grace state");
        check(TiltGracePolicy.shouldDelay(vehicle, 7, 0.79f, 1_700L),
                "a later transient tilt starts a new grace window");
        check(!TiltGracePolicy.shouldDelay(vehicle, -1, 0.50f, 1_800L),
                "detached vehicle is never delayed");
    }

    private static void testPatchMetadata() throws Exception {
        assertPatch(PatchAddPointConstraint.class, "zombie.vehicles.BaseVehicle", "addPointConstraint");
        assertPatch(PatchConstraintImpulse.class, "zombie.core.physics.Bullet", "onVehicleConstraintImpulse");
        assertPatch(PatchTrailerVerticalAlignment.class, "zombie.vehicles.BaseVehicle", "checkTrailerVerticalAlignment");
        assertPatch(PatchTrailerAttachTime.class, "zombie.vehicles.BaseVehicle", "checkTrailerAttachTime");

        Method impulseEnter = PatchConstraintImpulse.class.getDeclaredMethod(
                "enter", int.class, int.class, int.class, float.class);
        Patch.OnEnter impulseAdvice = impulseEnter.getAnnotation(Patch.OnEnter.class);
        check(impulseAdvice != null && impulseAdvice.skipOn(),
                "impulse patch can skip the vanilla callback");

        Method tiltEnter = PatchTrailerVerticalAlignment.class.getDeclaredMethod("enter", zombie.vehicles.BaseVehicle.class);
        Patch.OnEnter tiltAdvice = tiltEnter.getAnnotation(Patch.OnEnter.class);
        check(tiltAdvice != null && tiltAdvice.skipOn(),
                "tilt patch can skip only transient vanilla checks");
    }

    private static void assertPatch(Class<?> patchClass, String className, String methodName) {
        Patch patch = patchClass.getAnnotation(Patch.class);
        check(patch != null, patchClass.getSimpleName() + " has @Patch");
        check(className.equals(patch.className()), patchClass.getSimpleName() + " target class matches");
        check(methodName.equals(patch.methodName()), patchClass.getSimpleName() + " target method matches");
    }

    private static void check(boolean condition, String message) {
        assertions++;
        if (!condition) {
            throw new AssertionError(message);
        }
    }
}
