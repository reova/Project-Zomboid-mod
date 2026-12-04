package com.yuruichang.trailerstayattachedzb;

import java.lang.reflect.Method;
import java.nio.file.Files;
import java.nio.file.Path;

public final class ZombieBuddyModInfoTests {
    private static int assertions;

    private ZombieBuddyModInfoTests() {
    }

    public static void main(String[] args) throws Exception {
        if (args.length != 2) {
            throw new IllegalArgumentException("Provide project root and stable/beta channel");
        }

        Path projectRoot = Path.of(args[0]).toAbsolutePath().normalize();
        Path modInfo = projectRoot.resolve(
                "Contents/mods/TrailerStayAttachedZombieBuddyEnhanced/42/mod.info");

        Class<?> javaModInfoClass = Class.forName("me.zed_0xff.zombie_buddy.JavaModInfo");
        Method parse = javaModInfoClass.getDeclaredMethod("parse", Path.class);
        parse.setAccessible(true);
        Object parsed = parse.invoke(null, modInfo.getParent());
        check(parsed != null, "ZombieBuddy parsed the Build 42 mod.info");

        Path jarPath = (Path) invokeAccessor(javaModInfoClass, parsed, "jarPath");
        String packageName = (String) invokeAccessor(javaModInfoClass, parsed, "javaPkgName");
        String minimumVersion = (String) invokeAccessor(javaModInfoClass, parsed, "zbVersionMin");

        check(Files.isRegularFile(jarPath), "declared Java patch JAR exists");
        check("com.yuruichang.trailerstayattachedzb".equals(packageName),
                "declared Java package matches compiled classes");
        boolean beta = args[1].equals("beta");
        check((beta ? "3.0.0-beta1" : "2.3.2").equals(minimumVersion),
                "selected minimum version matches running framework");
        check(jarPath.getFileName().toString().equals(beta
                ? "TrailerStayAttachedZombieBuddyEnhanced-beta.jar"
                : "TrailerStayAttachedZombieBuddyEnhanced.jar"),
                "framework automatically selected the correct release JAR");
        check(jarPath.toString().contains("media\\java\\client"),
                "JAR is correctly marked client-only by its path");
        check(Files.readString(modInfo).lines().anyMatch("author=老余"::equals),
                "Build 42 metadata declares the Mod author as 老余");
        Path commonModInfo = projectRoot.resolve(
                "Contents/mods/TrailerStayAttachedZombieBuddyEnhanced/common/mod.info");
        check(Files.readString(commonModInfo).lines().anyMatch("author=老余"::equals),
                "common metadata declares the Mod author as 老余");

        System.out.println("ZombieBuddy mod.info parsing: " + assertions + " assertions passed");
    }

    private static Object invokeAccessor(Class<?> owner, Object instance, String name) throws Exception {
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
