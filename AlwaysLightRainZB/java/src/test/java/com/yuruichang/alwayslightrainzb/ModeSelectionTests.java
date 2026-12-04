package com.yuruichang.alwayslightrainzb;

/** Run in separate JVMs with the real standalone JAR active, disabled, or absent. */
public final class ModeSelectionTests {
    public static void main(String[] args) {
        boolean active = args[0].equals("active");
        if (LightRain.isStandaloneActive() != active) throw new AssertionError("Incorrect mode");
        float expected = active ? 0.8f : 0.8f * 0.20f;
        for (float actual : new float[]{LightRain.map(0.8f), LightRain.global(0.8f),
                LightRain.named("RainIntensity", 0.8f), LightRain.named("WindIntensity", 0.8f)}) {
            if (actual != expected) throw new AssertionError("Duplicate processing or missing fallback: " + actual);
        }
        if (LightRain.map(0f) != 0f || LightRain.named("Storm", 2f) != 2f)
            throw new AssertionError("Unrelated/zero parameter changed");
        System.out.println("Mode selection passed: " + LightRain.getDiagnostics());
    }
}
