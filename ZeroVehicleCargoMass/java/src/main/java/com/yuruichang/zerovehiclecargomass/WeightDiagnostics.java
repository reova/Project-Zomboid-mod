package com.yuruichang.zerovehiclecargomass;

import java.util.Map;
import java.util.WeakHashMap;

import zombie.inventory.InventoryItem;
import zombie.inventory.ItemContainer;
import zombie.vehicles.BaseVehicle;
import zombie.vehicles.VehiclePart;
import zombie.vehicles.VehicleParts;

/** Change-only diagnostics for cargo excluded from vehicle physical mass. */
final class WeightDiagnostics {
    private static final String PREFIX = "[ZeroVehicleCargoMass][Weight]";
    private static final Map<BaseVehicle, Snapshot> LAST_REPORTED = new WeakHashMap<>();

    private WeightDiagnostics() {
    }

    static void report(
            BaseVehicle vehicle,
            float initialMass,
            float installedPartWeight,
            float physicalMass) {
        MeasuredWeights measured = measureVehicleParts(vehicle.getParts());
        Snapshot current = new Snapshot(
                initialMass,
                installedPartWeight,
                measured.cargoWeight,
                physicalMass,
                Math.round(initialMass + measured.vanillaPartWeight));

        synchronized (LAST_REPORTED) {
            Snapshot previous = LAST_REPORTED.get(vehicle);
            if (!shouldEmit(previous, current)) {
                return;
            }

            if (current.hasCargo()) {
                LAST_REPORTED.put(vehicle, current);
            } else {
                LAST_REPORTED.remove(vehicle);
            }
        }

        System.out.println(formatLine(vehicle.getId(), current));
    }

    private static MeasuredWeights measureVehicleParts(VehicleParts parts) {
        float cargoWeight = 0.0f;
        float vanillaPartWeight = 0.0f;
        if (parts == null) {
            return new MeasuredWeights(cargoWeight, vanillaPartWeight);
        }

        for (int index = 0; index < parts.size(); index++) {
            VehiclePart part = parts.get(index);
            if (part == null) {
                continue;
            }

            ItemContainer container = part.getItemContainer();
            if (container != null) {
                float containerWeight = container.getCapacityWeight();
                cargoWeight += containerWeight;
                vanillaPartWeight += containerWeight;
            }

            InventoryItem installedItem = part.getInventoryItem();
            if (installedItem != null) {
                vanillaPartWeight += installedItem.getWeight();
            }
        }
        return new MeasuredWeights(cargoWeight, vanillaPartWeight);
    }

    static boolean shouldEmit(Snapshot previous, Snapshot current) {
        if (current.hasCargo()) {
            return !current.equals(previous);
        }
        return previous != null && previous.hasCargo();
    }

    static String formatLine(int vehicleId, Snapshot snapshot) {
        return PREFIX
                + " vehicleId=" + vehicleId
                + " initialMass=" + snapshot.initialMass
                + " installedPartWeight=" + snapshot.installedPartWeight
                + " excludedCargoWeight=" + snapshot.excludedCargoWeight
                + " cargoPhysicalContribution=0.0"
                + " finalPhysicalMass=" + snapshot.finalPhysicalMass
                + " vanillaMassWouldBe=" + snapshot.vanillaMassWouldBe;
    }

    private static final class MeasuredWeights {
        final float cargoWeight;
        final float vanillaPartWeight;

        MeasuredWeights(float cargoWeight, float vanillaPartWeight) {
            this.cargoWeight = cargoWeight;
            this.vanillaPartWeight = vanillaPartWeight;
        }
    }

    static final class Snapshot {
        final float initialMass;
        final float installedPartWeight;
        final float excludedCargoWeight;
        final float finalPhysicalMass;
        final int vanillaMassWouldBe;

        Snapshot(
                float initialMass,
                float installedPartWeight,
                float excludedCargoWeight,
                float finalPhysicalMass,
                int vanillaMassWouldBe) {
            this.initialMass = initialMass;
            this.installedPartWeight = installedPartWeight;
            this.excludedCargoWeight = excludedCargoWeight;
            this.finalPhysicalMass = finalPhysicalMass;
            this.vanillaMassWouldBe = vanillaMassWouldBe;
        }

        boolean hasCargo() {
            return excludedCargoWeight > 0.0f;
        }

        @Override
        public boolean equals(Object other) {
            if (this == other) {
                return true;
            }
            if (!(other instanceof Snapshot)) {
                return false;
            }
            Snapshot that = (Snapshot) other;
            return Float.floatToIntBits(initialMass) == Float.floatToIntBits(that.initialMass)
                    && Float.floatToIntBits(installedPartWeight)
                            == Float.floatToIntBits(that.installedPartWeight)
                    && Float.floatToIntBits(excludedCargoWeight)
                            == Float.floatToIntBits(that.excludedCargoWeight)
                    && Float.floatToIntBits(finalPhysicalMass)
                            == Float.floatToIntBits(that.finalPhysicalMass)
                    && vanillaMassWouldBe == that.vanillaMassWouldBe;
        }

        @Override
        public int hashCode() {
            int result = Float.floatToIntBits(initialMass);
            result = 31 * result + Float.floatToIntBits(installedPartWeight);
            result = 31 * result + Float.floatToIntBits(excludedCargoWeight);
            result = 31 * result + Float.floatToIntBits(finalPhysicalMass);
            result = 31 * result + vanillaMassWouldBe;
            return result;
        }
    }
}
