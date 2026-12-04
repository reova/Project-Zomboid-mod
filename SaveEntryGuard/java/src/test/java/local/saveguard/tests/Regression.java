package local.saveguard.tests;

import java.lang.reflect.*;
import java.nio.file.Path;
import java.util.*;
import net.bytebuddy.agent.ByteBuddyAgent;
import zombie.characterTextures.BloodBodyPartType;
import zombie.characterTextures.BloodClothingType;
import zombie.core.skinnedmodel.visual.HumanVisual;
import zombie.iso.IsoCell;
import zombie.iso.objects.IsoMannequin;

public final class Regression {
    private static int checks;
    private static ClassLoader modLoader = Regression.class.getClassLoader();
    private static void check(boolean value, String message) {
        if (!value) throw new AssertionError(message);
        checks++;
    }
    private static Field field(String name) throws Exception {
        Field field = IsoMannequin.class.getDeclaredField(name);
        field.setAccessible(true);
        return field;
    }
    private static void expectNullPointer(Runnable action) {
        try { action.run(); throw new AssertionError("Baseline did not reproduce null visual"); }
        catch (NullPointerException expected) { checks++; }
    }
    private static void sync(IsoMannequin mannequin) throws Exception {
        Method sync = IsoMannequin.class.getDeclaredMethod("syncModel");
        sync.setAccessible(true);
        sync.invoke(mannequin);
    }
    @SuppressWarnings("unchecked")
    private static void install(String mode, Path jar) throws Exception {
        var instrumentation = ByteBuddyAgent.install();
        Class<?> loader = Class.forName("me.zed_0xff.zombie_buddy.Loader");
        Field inst = loader.getDeclaredField("g_instrumentation");
        inst.setAccessible(true);
        inst.set(null, instrumentation);
        Class<?> engine = Class.forName("me.zed_0xff.zombie_buddy.PatchEngine");
        if (mode.startsWith("stable")) {
            // The real stable loader discovers, translates and installs both Patch annotations.
            engine.getMethod("applyPatches", String.class, ClassLoader.class)
                    .invoke(null, "local.saveguard", modLoader);
        } else {
            Object transformed = Class.forName("me.zed_0xff.zombie_buddy.transformers.Pipeline")
                    .getMethod("transformPatchJar", Path.class, String.class)
                    .invoke(null, jar, "local.saveguard");
            Field registry = loader.getDeclaredField("g_transformed_jars"); registry.setAccessible(true);
            ((Map<Path,Object>)registry.get(null)).put(jar, transformed);
            Method inject = Class.forName("me.zed_0xff.zombie_buddy.ModJarInjector")
                    .getDeclaredMethod("injectMerged", transformed.getClass());
            inject.setAccessible(true);
            modLoader = (ClassLoader)inject.invoke(null, transformed);
            List<String> patches = (List<String>)transformed.getClass().getMethod("patches").invoke(transformed);
            check(new HashSet<>(patches).equals(Set.of("local.saveguard.PatchClothingHoles", "local.saveguard.PatchMannequinSync")), "both patches discovered");
            engine.getMethod("applyPatches", List.class, ClassLoader.class, transformed.getClass())
                    .invoke(null, patches, modLoader, transformed);
        }
    }
    public static void main(String[] args) throws Exception {
        String mode = args[0];
        boolean patched = !mode.equals("baseline");
        if (mode.endsWith("-loaded")) {
            Class.forName("zombie.characterTextures.BloodClothingType");
            Class.forName("zombie.iso.objects.IsoMannequin");
        }
        if (patched) install(mode, Path.of(args[1]).toAbsolutePath());
        System.out.println("ZombieBuddy=" + Class.forName("me.zed_0xff.zombie_buddy.ZombieBuddy").getMethod("getVersion").invoke(null));
        BloodBodyPartType part = BloodBodyPartType.UpperLeg_L;
        if (!patched) {
            expectNullPointer(() -> BloodClothingType.addHole(part, null, new ArrayList<>()));
            expectNullPointer(() -> BloodClothingType.addHole(part, null, new ArrayList<>(), true));
        } else {
            BloodClothingType.addHole(part, null, new ArrayList<>());
            check(!BloodClothingType.addHole(part, null, new ArrayList<>(), false), "missing visual returns no clothing hole");
            check(!BloodClothingType.addHole(part, null, new ArrayList<>(), true), "allLayers overload guarded");
        }
        HumanVisual human = new HumanVisual(null);
        BloodClothingType.addHole(part, human, new ArrayList<>());
        check(human.getHole(part) > 0, "ordinary human hole still applied");
        HumanVisual another = new HumanVisual(null);
        BloodClothingType.addHole(part, another, new ArrayList<>(), true);
        check(another.getHole(part) > 0, "ordinary allLayers hole still applied");

        IsoMannequin mannequin = new IsoMannequin((IsoCell)null);
        Object inventory = mannequin.getWornItems();
        check(field("modelScriptName").get(mannequin) == null, "baseline mannequin starts without model");
        if (!patched) {
            try { sync(mannequin); throw new AssertionError("Baseline mannequin did not fail"); }
            catch (InvocationTargetException failure) {
                check(failure.getCause() instanceof NullPointerException, "baseline reproduces mannequin NPE");
            }
        } else {
            sync(mannequin);
            check(!field("init").getBoolean(mannequin), "deferred sync does not initialize or randomize outfit");
            check(field("modelScriptName").get(mannequin) == null, "deferred sync does not invent a model");
            check(mannequin.getWornItems() == inventory, "worn inventory retained");
            field("init").setBoolean(mannequin, true);
            sync(mannequin);
            check(field("init").getBoolean(mannequin), "null model also guarded on restored objects");
        }
        for (String model : List.of("MaleBody", "FemaleBody")) {
            field("modelScriptName").set(mannequin, model);
            field("textureName").set(mannequin, "M_Mannequin_White");
            sync(mannequin);
            check(model.equals(field("modelScriptName").get(mannequin)), "valid model preserved: " + model);
            check(mannequin.getWornItems() == inventory, "normal sync retains inventory");
        }
        if (patched) {
            Class<?> guards = Class.forName("local.saveguard.Guards", true, modLoader);
            check(((Number)guards.getMethod("holeCount").invoke(null)).longValue() == 3, "both hole overloads intercepted once each");
            check(((Number)guards.getMethod("mannequinCount").invoke(null)).longValue() == 2, "only null model syncs deferred");
            IsoMannequin deferred = new IsoMannequin((IsoCell)null);
            Object worn = deferred.getWornItems();
            sync(deferred);
            Method initialize = IsoMannequin.class.getDeclaredMethod("initMannequinScript");
            initialize.setAccessible(true);
            initialize.invoke(deferred);
            check("MaleBody".equals(field("modelScriptName").get(deferred)), "native initialization supplies the deferred model");
            long before = ((Number)guards.getMethod("mannequinCount").invoke(null)).longValue();
            sync(deferred);
            check(((Number)guards.getMethod("mannequinCount").invoke(null)).longValue() == before, "native sync resumes after initialization");
            check(deferred.getWornItems() == worn, "delayed initialization retains original worn inventory");
        }
        System.out.println("PASS " + mode + ": " + checks + " checks against real 42.21 game classes");
    }
}
