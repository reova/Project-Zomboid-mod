package com.yuruichang.alwayslightrainzb;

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
        Path jarPath = Path.of(args[0], "Contents/mods/RainWind20/42/media/java/client/RainWind20Beta.jar");
        var transformed = me.zed_0xff.zombie_buddy.transformers.Pipeline.transformPatchJar(jarPath, "com.yuruichang.alwayslightrainzb");
        check(transformed.patches().size() == 3, "Beta discovered three weather patches");
        Class<?> injector = Class.forName("me.zed_0xff.zombie_buddy.ModJarInjector");
        Method inject = injector.getDeclaredMethod("inject", me.zed_0xff.zombie_buddy.transformers.TransformedJar.class);
        inject.setAccessible(true);
        ClassLoader modLoader = (ClassLoader) inject.invoke(null, transformed);
        Method expose = injector.getDeclaredMethod("exposePatchesInClassLoader", me.zed_0xff.zombie_buddy.transformers.TransformedJar.class, ClassLoader.class);
        expose.setAccessible(true);
        expose.invoke(null, transformed, ClassLoader.getSystemClassLoader());
        Class<?> global = modLoader.loadClass("com.yuruichang.alwayslightrainzb.PatchLightRainGlobal");
        Class<?> local = modLoader.loadClass("com.yuruichang.alwayslightrainzb.PatchLightRainLocal");
        Class<?> wind = modLoader.loadClass("com.yuruichang.alwayslightrainzb.PatchLightWind");
        new ByteBuddy().redefine(AudioTarget.class)
                .visit(Advice.to(wind).on(named("wind")))
                .visit(Advice.to(global).on(named("calculateCurrentValue")))
                .visit(Advice.to(local).on(named("FMOD_Studio_EventInstance_SetParameterByName")))
                .make().load(AudioTarget.class.getClassLoader(), ClassReloadingStrategy.of(inst));

        AudioTarget target = new AudioTarget();
        for (float input : new float[]{Float.MIN_VALUE, 0.0001f, 0.01f, 0.1f, 0.3f, 0.5f, 0.7f, 0.9f, 1f, 2f}) {
            target.actual = input;
            equal(input * 0.20f, target.calculateCurrentValue());
            equal(input, target.actual); // No weather state mutation.
            check(AudioTarget.FMOD_Studio_EventInstance_SetParameterByName(1, "RainIntensity", input) == 7,
                    "Original native-wrapper return preserved");
            equal(input * 0.20f, AudioTarget.last);
        }
        for (float input : new float[]{0f, -1f, Float.NaN, Float.POSITIVE_INFINITY}) {
            target.actual = input;
            equal(0f, target.calculateCurrentValue());
            AudioTarget.FMOD_Studio_EventInstance_SetParameterByName(1, "RainIntensity", input);
            equal(0f, AudioTarget.last);
        }
        for (String name : new String[]{"Storm", "SnowIntensity", "Inside", "rainIntensity", null}) {
            AudioTarget.FMOD_Studio_EventInstance_SetParameterByName(1, name, 0.8f);
            equal(0.8f, AudioTarget.last);
        }
        for (float input : new float[]{0f, 0.01f, 0.1f, 0.3f, 0.5f, 0.7f, 0.9f, 1f}) {
            target.actual = input;
            equal(input > 0 ? input * 0.20f : 0f, target.wind()); equal(input, target.actual);
            AudioTarget.FMOD_Studio_EventInstance_SetParameterByName(1, "WindIntensity", input);
            equal(input > 0 ? input * 0.20f : 0f, AudioTarget.last);
        }
        check(new ByteBuddy().redefine(zombie.audio.parameters.ParameterWindIntensity.class)
            .visit(Advice.to(wind).on(named("calculateCurrentValue"))).make().getBytes().length > 0, "Actual wind class transformed");
        var sound = new zombie.audio.GameSound(); sound.name = "Thunder";
        var clip = new zombie.audio.GameSoundClip(sound); clip.volume = 0.4f;
        equal(0.4f * sound.getUserVolume(), clip.getEffectiveVolume());
        sound.name = "RumbleThunder";
        equal(0.4f * sound.getUserVolume(), clip.getEffectiveVolume());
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
            Object parsed = parse.invoke(null, Path.of(args[0], "Contents/mods/RainWind20", folder));
            check(parsed != null, "mod.info parsed: " + folder);
            Method accessor = info.getDeclaredMethod("jarPath"); accessor.setAccessible(true);
            check(Files.isRegularFile((Path) accessor.invoke(parsed)), "Declared JAR exists");
        }
        Method merged = info.getDeclaredMethod("parseMerged", Path.class, Path.class);
        merged.setAccessible(true);
        Path modRoot = Path.of(args[0], "Contents/mods/RainWind20");
        Object selected = merged.invoke(null, modRoot.resolve("common"), modRoot.resolve("42"));
        check(selected != null, "Beta common/version merged discovery");
        Method selectedJar = info.getDeclaredMethod("jarPath"); selectedJar.setAccessible(true);
        check(((Path) selectedJar.invoke(selected)).toRealPath().equals(jarPath.toRealPath()), "Beta selected correct signed jar");
        System.out.println("LightRain: " + checks + " checks passed, including real ZombieBuddy and game bytecode.");
    }
}
