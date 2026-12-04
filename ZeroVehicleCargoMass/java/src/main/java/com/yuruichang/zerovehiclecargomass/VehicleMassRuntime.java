package com.yuruichang.zerovehiclecargomass;

import java.util.concurrent.atomic.AtomicBoolean;

import zombie.core.physics.Bullet;
import zombie.inventory.InventoryItem;
import zombie.network.GameServer;
import zombie.vehicles.BaseVehicle;
import zombie.vehicles.VehiclePart;
import zombie.vehicles.VehicleParts;

// Advice is inlined into zombie.vehicles.BaseVehicle, so the bridge class
// and its entry method must be public for cross-package JVM access.
public final class VehicleMassRuntime {
    private static final AtomicBoolean ERROR_LOGGED = new AtomicBoolean();
    private static final AtomicBoolean DIAGNOSTIC_ERROR_LOGGED = new AtomicBoolean();

    private VehicleMassRuntime() {
    }

    /**
     * Reproduces BaseVehicle.updateTotalMass() without adding the contents of
     * any VehiclePart ItemContainer. The installed part item itself is still
     * included, matching the vanilla implementation.
     *
     * @return true when the replacement completed and vanilla should be
     *         skipped; false when vanilla should run as a safe fallback
     */
    public static boolean applyCargoFreeMass(BaseVehicle vehicle) {
        if (vehicle == null) {
            return false;
        }

        float initialMass;
        float installedPartWeight;
        try {
            installedPartWeight = 0.0f;
            VehicleParts parts = vehicle.getParts();
            if (parts != null) {
                for (int index = 0; index < parts.size(); index++) {
                    VehiclePart part = parts.get(index);
                    if (part == null) {
                        continue;
                    }

                    InventoryItem installedItem = part.getInventoryItem();
                    if (installedItem != null) {
                        installedPartWeight += installedItem.getWeight();
                    }
                }
            }

            initialMass = vehicle.getInitialMass();
            vehicle.setMass(MassPolicy.physicalMass(initialMass, installedPartWeight));

            if (vehicle.getController() != null && !GameServer.server) {
                Bullet.setVehicleMass(vehicle.getId(), vehicle.getMass());
            }

        } catch (Throwable error) {
            try {
                logFallbackOnce(error);
            } catch (Throwable ignored) {
                // Logging must never turn the safe vanilla fallback into a crash.
            }
            return false;
        }

        try {
            WeightDiagnostics.report(
                    vehicle,
                    initialMass,
                    installedPartWeight,
                    vehicle.getMass());
        } catch (Throwable diagnosticError) {
            try {
                logDiagnosticFailureOnce(diagnosticError);
            } catch (Throwable ignored) {
                // Diagnostics are optional; the successful mass replacement wins.
            }
        }
        return true;
    }

    private static void logFallbackOnce(Throwable error) {
        if (ERROR_LOGGED.compareAndSet(false, true)) {
            System.err.println(
                    "[ZeroVehicleCargoMass] Could not replace vehicle mass update; "
                            + "falling back to the vanilla calculation: "
                            + error.getClass().getName()
                            + ": "
                            + String.valueOf(error.getMessage()));
        }
    }

    private static void logDiagnosticFailureOnce(Throwable error) {
        if (DIAGNOSTIC_ERROR_LOGGED.compareAndSet(false, true)) {
            System.err.println(
                    "[ZeroVehicleCargoMass] Weight diagnostics failed; "
                            + "cargo-free mass remains active: "
                            + error.getClass().getName()
                            + ": "
                            + String.valueOf(error.getMessage()));
        }
    }
}
