package com.yuruichang.zerovehiclecargomass;

import static net.bytebuddy.matcher.ElementMatchers.named;
import static net.bytebuddy.matcher.ElementMatchers.takesArguments;

import java.io.ByteArrayOutputStream;
import java.io.PrintStream;
import java.lang.instrument.Instrumentation;
import java.lang.reflect.Method;
import java.nio.charset.StandardCharsets;

import me.zed_0xff.zombie_buddy.annotations.Patch;
import net.bytebuddy.ByteBuddy;
import net.bytebuddy.agent.ByteBuddyAgent;
import net.bytebuddy.asm.Advice;
import net.bytebuddy.dynamic.loading.ClassReloadingStrategy;
import zombie.inventory.InventoryItem;
import zombie.inventory.ItemContainer;
import zombie.vehicles.BaseVehicle;
import zombie.vehicles.VehiclePart;
import zombie.vehicles.VehicleParts;

public final class ZombieBuddyAdviceCompatibilityTests {
    private static int assertions;

    private ZombieBuddyAdviceCompatibilityTests() {
    }

    public static void main(String[] args) throws Exception {
        Instrumentation instrumentation = ByteBuddyAgent.install();
        Class<?> transformedPatch = transformPatch(PatchUpdateTotalMass.class, instrumentation);

        boolean hasEnterAdvice = false;
        for (Method method : transformedPatch.getDeclaredMethods()) {
            if (method.getName().equals("enter")
                    && method.isAnnotationPresent(Advice.OnMethodEnter.class)) {
                hasEnterAdvice = true;
                break;
            }
        }
        check(hasEnterAdvice,
                "ZombieBuddy transforms @Patch.OnEnter into ByteBuddy advice");

        new ByteBuddy()
                .redefine(BaseVehicle.class)
                .visit(Advice.to(transformedPatch).on(
                        named("updateTotalMass").and(takesArguments(0))))
                .make()
                .load(
                        BaseVehicle.class.getClassLoader(),
                        ClassReloadingStrategy.of(instrumentation));
        check(true, "advice verifies against the installed BaseVehicle class");

        // Execute the woven method from the game's foreign package. Merely
        // redefining the class does not resolve access to the runtime helper.
        // Bypass world/native initialization; this vehicle has no controller.
        Class<?> unsafeClass = Class.forName("sun.misc.Unsafe");
        java.lang.reflect.Field singleton = unsafeClass.getDeclaredField("theUnsafe");
        singleton.setAccessible(true);
        Object allocator = singleton.get(null);
        BaseVehicle vehicle = (BaseVehicle) unsafeClass.getMethod("allocateInstance", Class.class)
                .invoke(allocator, BaseVehicle.class);
        java.lang.reflect.Field partsField = BaseVehicle.class.getDeclaredField("parts");
        partsField.setAccessible(true);
        VehicleParts parts = new VehicleParts();
        partsField.set(vehicle, parts);

        ItemContainer cargo = new ItemContainer();
        InventoryItem cargoItem = (InventoryItem) unsafeClass
                .getMethod("allocateInstance", Class.class)
                .invoke(allocator, InventoryItem.class);
        setField(InventoryItem.class, cargoItem, "name", "Diagnostic Cargo");
        setField(InventoryItem.class, cargoItem, "module", "ZeroVehicleCargoMass");
        setField(InventoryItem.class, cargoItem, "type", "DiagnosticCargo");
        setField(
                InventoryItem.class,
                cargoItem,
                "fullType",
                "ZeroVehicleCargoMass.DiagnosticCargo");
        cargoItem.setActualWeight(200.0f);
        cargo.items.add(cargoItem);
        VehiclePart cargoPart = new VehiclePart(vehicle);
        cargoPart.setItemContainer(cargo);
        parts.add(cargoPart);

        ItemContainer secondCargo = new ItemContainer();
        InventoryItem secondCargoItem = (InventoryItem) unsafeClass
                .getMethod("allocateInstance", Class.class)
                .invoke(allocator, InventoryItem.class);
        setField(InventoryItem.class, secondCargoItem, "name", "Second Diagnostic Cargo");
        setField(InventoryItem.class, secondCargoItem, "module", "ZeroVehicleCargoMass");
        setField(InventoryItem.class, secondCargoItem, "type", "SecondDiagnosticCargo");
        setField(
                InventoryItem.class,
                secondCargoItem,
                "fullType",
                "ZeroVehicleCargoMass.SecondDiagnosticCargo");
        secondCargoItem.setActualWeight(50.0f);
        secondCargo.items.add(secondCargoItem);
        VehiclePart secondCargoPart = new VehiclePart(vehicle);
        secondCargoPart.setItemContainer(secondCargo);

        ByteArrayOutputStream capturedOutput = new ByteArrayOutputStream();
        PrintStream originalOutput = System.out;
        System.setOut(new PrintStream(capturedOutput, true, StandardCharsets.UTF_8));
        try {
            vehicle.setInitialMass(1000.4f);
            vehicle.updateTotalMass();
            vehicle.updateTotalMass();
            parts.add(secondCargoPart);
            vehicle.updateTotalMass();
            cargo.items.clear();
            secondCargo.items.clear();
            vehicle.updateTotalMass();
            vehicle.updateTotalMass();
        } finally {
            System.setOut(originalOutput);
        }
        check(vehicle.getMass() == 1000.0f,
                "woven game method executes without cross-package IllegalAccessError");

        String diagnostics = capturedOutput.toString(StandardCharsets.UTF_8);
        check(countOccurrences(diagnostics, "[ZeroVehicleCargoMass][Weight]") == 3,
                "diagnostics emit once for first cargo, a change, and unloading");
        check(diagnostics.contains("excludedCargoWeight=200.0")
                        && diagnostics.contains("excludedCargoWeight=250.0")
                        && diagnostics.contains("cargoPhysicalContribution=0.0")
                        && diagnostics.contains("finalPhysicalMass=1000.0")
                        && diagnostics.contains("vanillaMassWouldBe=1200")
                        && diagnostics.contains("vanillaMassWouldBe=1250"),
                "woven diagnostics sum multiple containers and report comparable mass");

        vehicle.setInitialMass(1200.8f);
        vehicle.updateTotalMass();
        check(vehicle.getMass() == 1201.0f, "repeated woven updates retain vanilla rounding");

        cargo.items = null;
        ByteArrayOutputStream capturedError = new ByteArrayOutputStream();
        PrintStream originalError = System.err;
        System.setErr(new PrintStream(capturedError, true, StandardCharsets.UTF_8));
        try {
            vehicle.setInitialMass(1300.0f);
            vehicle.updateTotalMass();
        } finally {
            System.setErr(originalError);
        }
        check(vehicle.getMass() == 1300.0f,
                "diagnostic failure does not disable cargo-free mass calculation");
        check(capturedError.toString(StandardCharsets.UTF_8).contains(
                        "Weight diagnostics failed; cargo-free mass remains active"),
                "diagnostic failure is reported without claiming mass fallback");

        System.out.println(
                "ZeroVehicleCargoMass ZombieBuddy compatibility: "
                        + assertions
                        + " assertions passed");
    }

    private static Class<?> transformPatch(
            Class<?> patchClass,
            Instrumentation instrumentation) throws Exception {
        Class<?> transformer = Class.forName("me.zed_0xff.zombie_buddy.PatchTransformer");
        try {
            Method legacy = transformer.getDeclaredMethod("transformPatchClass", Class.class,
                    Instrumentation.class, int.class, boolean.class);
            legacy.setAccessible(true);
            Class<?> prepared = (Class<?>) legacy.invoke(null, patchClass, instrumentation, 0, false);
            check(prepared != null, "stable pipeline prepares the patch class");
            return prepared;
        } catch (NoSuchMethodException betaApi) {
            // Beta prepares patches through its class transformation pipeline.
        }
        Method transform = transformer.getDeclaredMethod(
                "preparePatch",
                Class.class,
                net.bytebuddy.description.type.TypeDescription.class);
        transform.setAccessible(true);
        Class<?> transformed = (Class<?>) transform.invoke(
                null,
                patchClass,
                net.bytebuddy.description.type.TypeDescription.ForLoadedType.of(BaseVehicle.class));
        check(transformed != null, "beta pipeline prepares the patch class");
        return transformed;
    }

    private static void check(boolean condition, String message) {
        assertions++;
        if (!condition) {
            throw new AssertionError(message);
        }
    }

    private static int countOccurrences(String text, String needle) {
        int count = 0;
        int offset = 0;
        while ((offset = text.indexOf(needle, offset)) >= 0) {
            count++;
            offset += needle.length();
        }
        return count;
    }

    private static void setField(
            Class<?> owner,
            Object target,
            String name,
            Object value) throws Exception {
        java.lang.reflect.Field field = owner.getDeclaredField(name);
        field.setAccessible(true);
        field.set(target, value);
    }

}
