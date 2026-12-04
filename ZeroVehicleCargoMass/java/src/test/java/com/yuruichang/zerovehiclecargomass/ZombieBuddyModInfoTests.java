package com.yuruichang.zerovehiclecargomass;

import java.lang.reflect.Method;
import java.nio.file.Files;
import java.nio.file.Path;

public final class ZombieBuddyModInfoTests {
    private static int assertions;

    private ZombieBuddyModInfoTests() {
    }

    public static void main(String[] args) throws Exception {
        if (args.length != 1) {
            throw new IllegalArgumentException("Provide the actual mod root containing 42 and common");
        }

        Path modRoot = Path.of(args[0]).toAbsolutePath().normalize();
        check(Files.isRegularFile(modRoot.resolve("42/mod.info")), "42 metadata is directly below mod root");
        check(Files.isRegularFile(modRoot.resolve("common/mod.info")), "common metadata is directly below mod root");
        Class<?> javaModInfoClass = Class.forName("me.zed_0xff.zombie_buddy.JavaModInfo");
        Method parse = javaModInfoClass.getDeclaredMethod("parse", Path.class);
        parse.setAccessible(true);

        Object parsed42 = parse.invoke(null, modRoot.resolve("42"));
        Object parsedCommon = parse.invoke(null, modRoot.resolve("common"));
        check(parsed42 != null, "ZombieBuddy parses the Build 42 metadata");
        check(parsedCommon != null, "ZombieBuddy parses the common metadata");

        Path jar42 = (Path) invokeAccessor(javaModInfoClass, parsed42, "jarPath");
        Path jarCommon = (Path) invokeAccessor(javaModInfoClass, parsedCommon, "jarPath");
        String packageName = (String) invokeAccessor(javaModInfoClass, parsed42, "javaPkgName");
        String minimumVersion = (String) invokeAccessor(javaModInfoClass, parsed42, "zbVersionMin");

        check(Files.isRegularFile(jar42), "declared Java patch JAR exists");
        check(jar42.toAbsolutePath().normalize().equals(jarCommon.toAbsolutePath().normalize()),
                "common and Build 42 metadata resolve the same JAR");
        check("com.yuruichang.zerovehiclecargomass".equals(packageName),
                "declared Java package matches compiled classes");
        boolean beta;
        try { Class.forName("me.zed_0xff.zombie_buddy.annotations.Patch"); beta = true; }
        catch (ClassNotFoundException stable) { beta = false; }
        check((beta ? "3.0.0-beta1" : "2.3.2").equals(minimumVersion),
                "loader selects its own version range");
        check(jar42.getFileName().toString().equals(beta ? "ZeroVehicleCargoMass-beta.jar" : "ZeroVehicleCargoMass.jar"),
                "loader selects exactly the matching stable or beta JAR");
        check(jar42.toString().replace('\\', '/').contains("media/java/shared/"),
                "JAR path is shared by clients and dedicated servers");
        check(Files.readString(modRoot.resolve("42/mod.info")).lines()
                        .anyMatch("author=老余"::equals),
                "Build 42 metadata declares the author");
        check(Files.readString(modRoot.resolve("42/mod.info")).lines()
                        .anyMatch("modversion=1.1.1"::equals),
                "Build 42 metadata declares beta release 1.1.0");
        check(Files.readString(modRoot.resolve("common/mod.info")).lines()
                        .anyMatch("modversion=1.1.1"::equals),
                "common metadata declares beta release 1.1.0");

        Method merged = javaModInfoClass.getDeclaredMethod("parseMerged", Path.class, Path.class);
        merged.setAccessible(true);
        Object parsedMerged = merged.invoke(null, modRoot.resolve("common"), modRoot.resolve("42"));
        check(parsedMerged != null, "beta merged metadata is accepted");
        check(jar42.toAbsolutePath().normalize().equals(
                ((Path) invokeAccessor(javaModInfoClass, parsedMerged, "jarPath")).toAbsolutePath().normalize()),
                "merged metadata selects the same shared JAR");

        System.out.println(
                "ZeroVehicleCargoMass mod.info: "
                        + assertions
                        + " assertions passed");
    }

    private static Object invokeAccessor(
            Class<?> owner,
            Object instance,
            String name) throws Exception {
        Method accessor = owner.getDeclaredMethod(name);
        accessor.setAccessible(true);
        return accessor.invoke(instance);
    }

    private static void check(boolean condition, String message) {
        assertions++;
        if (!condition) {
            throw new AssertionError(message);
        }
    }
}
