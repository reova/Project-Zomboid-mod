package com.yuruichang.zerovehiclecargomass;

/**
 * Pure mass policy kept separate from the game bridge so it can be tested
 * without constructing a Project Zomboid vehicle.
 */
final class MassPolicy {
    private MassPolicy() {
    }

    static float physicalMass(float initialMass, float installedPartWeight) {
        return Math.round(initialMass + installedPartWeight);
    }
}

