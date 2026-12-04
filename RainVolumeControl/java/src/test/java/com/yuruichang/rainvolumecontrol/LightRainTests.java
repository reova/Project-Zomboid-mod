package com.yuruichang.rainvolumecontrol;

import java.lang.instrument.Instrumentation;
import java.lang.reflect.Method;
import java.nio.file.Files;
import java.nio.file.Path;
import net.bytebuddy.ByteBuddy;
import net.bytebuddy.agent.ByteBuddyAgent;
import net.bytebuddy.asm.Advice;
import net.bytebuddy.dynamic.loading.ClassReloadingStrategy;
import static net.bytebuddy.matcher.ElementMatchers.*;
import verification.AudioTarget;

public final class LightRainTests {
    private static int checks;
    private static void check(boolean ok, String message) {
        checks++;
        if (!ok) throw new AssertionError(message);
    }
    private static void equal(float expected, float actual) {
        check(Float.floatToIntBits(expected) == Float.floatToIntBits(actual), expected + " != " + actual);
    }
    public static void main(String[] args) throws Exception {
        Instrumentation inst = ByteBuddyAgent.install();
        Class<?> transformer = Class.forName("me.zed_0xff.zombie_buddy.PatchTransformer");
        Method transform = transformer.getDeclaredMethod("transformPatchClass", Class.class,
                Instrumentation.class, int.class, boolean.class);
        transform.setAccessible(true);
        Class<?> global = (Class<?>) transform.invoke(null, PatchLightRainGlobal.class, inst, 0, false);
        Class<?> local = (Class<?>) transform.invoke(null, PatchLightRainLocal.class, inst, 0, false);
        new ByteBuddy().redefine(AudioTarget.class)
                .visit(Advice.to(global).on(named("calculateCurrentValue")))
                .visit(Advice.to(local).on(named("FMOD_Studio_EventInstance_SetParameterByName")))
                .make().load(AudioTarget.class.getClassLoader(), ClassReloadingStrategy.of(inst));

        AudioTarget target = new AudioTarget();
        for (float input : new float[]{Float.MIN_VALUE, 0.0001f, 0.01f, 0.1f, 0.3f, 0.6f, 1f, 2f}) {
            target.actual = input;
            equal(0.01f, target.calculateCurrentValue());
            equal(input, target.actual); // No weather state mutation.
            check(AudioTarget.FMOD_Studio_EventInstance_SetParameterByName(1, "RainIntensity", input) == 7,
                    "Original native-wrapper return preserved");
            equal(0.01f, AudioTarget.last);
        }
        for (float input : new float[]{0f, -1f, Float.NaN, Float.POSITIVE_INFINITY}) {
            target.actual = input;
            equal(0f, target.calculateCurrentValue());
            AudioTarget.FMOD_Studio_EventInstance_SetParameterByName(1, "RainIntensity", input);
            equal(0f, AudioTarget.last);
        }
        for (String name : new String[]{"WindIntensity", "Storm", "SnowIntensity", "Inside", "rainIntensity", null}) {
            AudioTarget.FMOD_Studio_EventInstance_SetParameterByName(1, name, 0.8f);
            equal(0.8f, AudioTarget.last);
        }
        // Validate advice against the ACTUAL installed game's method bodies.
        for (String[] entry : new String[][]{
                {"zombie.audio.parameters.ParameterRainIntensity", "calculateCurrentValue"},
                {"fmod.javafmod", "FMOD_Studio_EventInstance_SetParameterByName"}}) {
            Class<?> type = Class.forName(entry[0], false, LightRainTests.class.getClassLoader());
            long count = java.util.Arrays.stream(type.getDeclaredMethods()).filter(m -> m.getName().equals(entry[1])).count();
            check(count == 1, "Unique injection target: " + entry[0]);
            byte[] bytes = new ByteBuddy().redefine(type)
                    .visit(Advice.to(entry[1].equals("calculateCurrentValue") ? global : local).on(named(entry[1])))
                    .make().getBytes();
            check(bytes.length > 0, "Actual game class transformed");
        }
        Class<?> info = Class.forName("me.zed_0xff.zombie_buddy.JavaModInfo");
        Method parse = info.getDeclaredMethod("parse", Path.class);
        parse.setAccessible(true);
        for (String folder : new String[]{"42", "common"}) {
            Object parsed = parse.invoke(null, Path.of(args[0], "Contents/mods/RainVolumeControl", folder));
            check(parsed != null, "mod.info parsed: " + folder);
            Method accessor = info.getDeclaredMethod("jarPath"); accessor.setAccessible(true);
            check(Files.isRegularFile((Path) accessor.invoke(parsed)), "Declared JAR exists");
        }
        System.out.println("LightRain: " + checks + " checks passed, including real ZombieBuddy and game bytecode.");
    }
}
