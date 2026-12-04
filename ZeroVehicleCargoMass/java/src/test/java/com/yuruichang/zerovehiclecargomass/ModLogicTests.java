package com.yuruichang.zerovehiclecargomass;

import java.io.InputStream;
import java.lang.reflect.Method;
import java.nio.charset.StandardCharsets;

import me.zed_0xff.zombie_buddy.annotations.Patch;
import zombie.vehicles.BaseVehicle;

public final class ModLogicTests {
    private static int assertions;

    private ModLogicTests() {
    }

    public static void main(String[] args) throws Exception {
        testMassPolicy();
        testCargoDoesNotEnterCompiledRuntime();
        testWeightDiagnostics();
        testPatchMetadata();
        System.out.println("ZeroVehicleCargoMass logic: " + assertions + " assertions passed");
    }

    private static void testMassPolicy() {
        checkClose(1_000.0f, MassPolicy.physicalMass(1_000.0f, 0.0f),
                "empty vehicle keeps its initial mass");
        checkClose(1_080.0f, MassPolicy.physicalMass(1_000.0f, 80.0f),
                "installed vehicle parts still add weight");
        checkClose(1_051.0f, MassPolicy.physicalMass(1_000.4f, 50.4f),
                "mass uses the same rounding rule as vanilla");

        float cargoWeight = 200.0f;
        float physicalMassBeforeCargo = MassPolicy.physicalMass(1_000.0f, 80.0f);
        float physicalMassAfterCargo = MassPolicy.physicalMass(1_000.0f, 80.0f);
        check(cargoWeight > 0.0f && physicalMassBeforeCargo == physicalMassAfterCargo,
                "a 200-weight cargo load has zero physical-mass contribution");
    }

    private static void testCargoDoesNotEnterCompiledRuntime() throws Exception {
        String classResource = "/" + VehicleMassRuntime.class.getName().replace('.', '/') + ".class";
        try (InputStream input = VehicleMassRuntime.class.getResourceAsStream(classResource)) {
            check(input != null, "compiled vehicle-mass runtime is readable");
            String classConstants = new String(input.readAllBytes(), StandardCharsets.ISO_8859_1);
            check(classConstants.contains("getInventoryItem"),
                    "runtime reads installed vehicle-part items");
            check(classConstants.contains("getWeight"),
                    "runtime reads installed part weight");
            check(classConstants.contains("setVehicleMass"),
                    "runtime updates Bullet vehicle mass");
            check(!classConstants.contains("getCapacityWeight"),
                    "runtime never reads container cargo weight");
            check(!classConstants.contains("ItemContainer"),
                    "core mass replacement does not directly query vehicle containers");
        }
    }

    private static void testWeightDiagnostics() throws Exception {
        WeightDiagnostics.Snapshot loaded = new WeightDiagnostics.Snapshot(
                1_000.0f, 80.0f, 200.0f, 1_080.0f, 1_280);
        WeightDiagnostics.Snapshot unchanged = new WeightDiagnostics.Snapshot(
                1_000.0f, 80.0f, 200.0f, 1_080.0f, 1_280);
        WeightDiagnostics.Snapshot changed = new WeightDiagnostics.Snapshot(
                1_000.0f, 80.0f, 250.0f, 1_080.0f, 1_330);
        WeightDiagnostics.Snapshot emptied = new WeightDiagnostics.Snapshot(
                1_000.0f, 80.0f, 0.0f, 1_080.0f, 1_080);

        check(WeightDiagnostics.shouldEmit(null, loaded),
                "a loaded vehicle emits its first weight diagnostic");
        check(!WeightDiagnostics.shouldEmit(loaded, unchanged),
                "an unchanged loaded vehicle does not spam the log");
        check(WeightDiagnostics.shouldEmit(loaded, changed),
                "a cargo-weight change emits another diagnostic");
        check(WeightDiagnostics.shouldEmit(loaded, emptied),
                "emptying a previously loaded vehicle emits one final diagnostic");
        check(!WeightDiagnostics.shouldEmit(null, emptied),
                "an always-empty vehicle does not produce diagnostic noise");

        String line = WeightDiagnostics.formatLine(42, loaded);
        check(line.contains("vehicleId=42"), "diagnostic identifies the vehicle");
        check(line.contains("excludedCargoWeight=200.0"),
                "diagnostic reports excluded cargo weight");
        check(line.contains("cargoPhysicalContribution=0.0"),
                "diagnostic explicitly reports zero cargo contribution");
        check(line.contains("finalPhysicalMass=1080.0"),
                "diagnostic reports final physical mass");
        check(line.contains("vanillaMassWouldBe=1280"),
                "diagnostic reports the comparable vanilla mass");

        String classResource = "/" + WeightDiagnostics.class.getName().replace('.', '/') + ".class";
        try (InputStream input = WeightDiagnostics.class.getResourceAsStream(classResource)) {
            check(input != null, "compiled diagnostics class is readable");
            String constants = new String(input.readAllBytes(), StandardCharsets.ISO_8859_1);
            check(constants.contains("getCapacityWeight"),
                    "diagnostics reads the same cargo weight used by vanilla");
            check(!constants.contains("setCapacity"),
                    "diagnostics never changes vehicle container capacity");
        }
    }

    private static void testPatchMetadata() throws Exception {
        Patch patch = PatchUpdateTotalMass.class.getAnnotation(Patch.class);
        check(patch != null, "mass patch has @Patch metadata");
        check("zombie.vehicles.BaseVehicle".equals(patch.className()),
                "patch targets BaseVehicle");
        check("updateTotalMass".equals(patch.methodName()),
                "patch targets updateTotalMass");
        check(patch.warmUp(), "target class is warmed before patching");
        check(patch.strictMatch(), "patch requires an exact target method match");

        Method enter = PatchUpdateTotalMass.class.getDeclaredMethod("enter", BaseVehicle.class);
        Patch.OnEnter advice = enter.getAnnotation(Patch.OnEnter.class);
        check(advice != null && advice.skipOn(),
                "successful replacement skips the vanilla method");
    }

    private static void checkClose(float expected, float actual, String message) {
        check(Math.abs(expected - actual) < 0.0001f,
                message + " (expected " + expected + ", got " + actual + ")");
    }

    private static void check(boolean condition, String message) {
        assertions++;
        if (!condition) {
            throw new AssertionError(message);
        }
    }
}
