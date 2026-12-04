package com.yuruichang.trailerstayattachedzb;

import static net.bytebuddy.matcher.ElementMatchers.named;
import static net.bytebuddy.matcher.ElementMatchers.takesArguments;

import java.lang.instrument.Instrumentation;
import java.lang.reflect.Method;

import me.zed_0xff.zombie_buddy.annotations.Patch;
import net.bytebuddy.ByteBuddy;
import net.bytebuddy.agent.ByteBuddyAgent;
import net.bytebuddy.asm.Advice;
import net.bytebuddy.dynamic.loading.ClassReloadingStrategy;
import zombie.characters.IsoPlayer;
import zombie.core.physics.Bullet;
import zombie.vehicles.BaseVehicle;

public final class ZombieBuddyAdviceCompatibilityTests {
    private static int assertions;

    private ZombieBuddyAdviceCompatibilityTests() {
    }

    public static void main(String[] args) throws Exception {
        Instrumentation instrumentation = ByteBuddyAgent.install();

        Class<?> addPointPatch = transformPatch(PatchAddPointConstraint.class, instrumentation);
        Class<?> impulsePatch = transformPatch(PatchConstraintImpulse.class, instrumentation);
        Class<?> verticalPatch = transformPatch(PatchTrailerVerticalAlignment.class, instrumentation);
        Class<?> attachTimePatch = transformPatch(PatchTrailerAttachTime.class, instrumentation);

        assertAdviceAnnotation(addPointPatch, "exit", Advice.OnMethodExit.class);
        assertAdviceAnnotation(impulsePatch, "enter", Advice.OnMethodEnter.class);
        assertAdviceAnnotation(verticalPatch, "enter", Advice.OnMethodEnter.class);
        assertAdviceAnnotation(attachTimePatch, "exit", Advice.OnMethodExit.class);

        verifyAdviceCanTransform(
                BaseVehicle.class,
                addPointPatch,
                named("addPointConstraint").and(takesArguments(
                        IsoPlayer.class,
                        BaseVehicle.class,
                        String.class,
                        String.class,
                        Boolean.class)),
                instrumentation);

        verifyAdviceCanTransform(
                Bullet.class,
                impulsePatch,
                named("onVehicleConstraintImpulse").and(takesArguments(
                        int.class,
                        int.class,
                        int.class,
                        float.class)),
                instrumentation);

        verifyAdviceCanTransform(
                BaseVehicle.class,
                verticalPatch,
                named("checkTrailerVerticalAlignment").and(takesArguments(0)),
                instrumentation);

        verifyAdviceCanTransform(
                BaseVehicle.class,
                attachTimePatch,
                named("checkTrailerAttachTime").and(takesArguments(0)),
                instrumentation);

        System.out.println("ZombieBuddy Advice compatibility: " + assertions + " assertions passed");
    }

    private static Class<?> transformPatch(Class<?> patchClass, Instrumentation instrumentation) throws Exception {
        Class<?> transformer = Class.forName("me.zed_0xff.zombie_buddy.PatchTransformer");
        Class<?> transformed;
        try {
            Method transform = transformer.getDeclaredMethod("preparePatch", Class.class,
                    net.bytebuddy.description.type.TypeDescription.class);
            transform.setAccessible(true);
            transformed = (Class<?>) transform.invoke(null, patchClass, null);
        } catch (NoSuchMethodException legacy) {
            Method transform = transformer.getDeclaredMethod("transformPatchClass", Class.class,
                    Instrumentation.class, int.class, boolean.class);
            transform.setAccessible(true);
            transformed = (Class<?>) transform.invoke(null, patchClass, instrumentation, 0, false);
        }
        check(transformed != null, patchClass.getSimpleName() + " was prepared by framework pipeline");
        return transformed;
    }

    private static void assertAdviceAnnotation(
            Class<?> patchClass,
            String methodName,
            Class<? extends java.lang.annotation.Annotation> annotationClass) {
        boolean found = false;
        for (Method method : patchClass.getDeclaredMethods()) {
            if (method.getName().equals(methodName) && method.isAnnotationPresent(annotationClass)) {
                found = true;
                break;
            }
        }
        check(found, patchClass.getSimpleName() + " contains transformed " + annotationClass.getSimpleName());
    }

    private static <T> void verifyAdviceCanTransform(
            Class<T> targetClass,
            Class<?> adviceClass,
            net.bytebuddy.matcher.ElementMatcher<? super net.bytebuddy.description.method.MethodDescription> matcher,
            Instrumentation instrumentation) {
        new ByteBuddy()
                .redefine(targetClass)
                .visit(Advice.to(adviceClass).on(matcher))
                .make()
                .load(targetClass.getClassLoader(), ClassReloadingStrategy.of(instrumentation));
        assertions++;
    }

    private static void check(boolean condition, String message) {
        assertions++;
        if (!condition) {
            throw new AssertionError(message);
        }
    }
}
