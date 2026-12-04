package cn.zbcn.tests;

import java.lang.reflect.Method;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.jar.JarFile;
import java.util.jar.Manifest;

import static cn.zbcn.tests.Tests.check;

/**
 * Validates that ZombieBuddy's own parser accepts our mod.info files as
 * preload Java mods and that the JAR carries the required manifest entries.
 */
public final class ModInfoPreloadTest {

    private ModInfoPreloadTest() {}

    public static void main(String[] args) throws Exception {
        String projectRoot = args[0];
        Path modRoot = Path.of(projectRoot, "Contents/mods/ZombieBuddyCN");
        Path jar = modRoot.resolve("libs/ZombieBuddyCN.jar");
        check(Files.isRegularFile(jar), "built JAR exists");
        check(Files.isRegularFile(modRoot.resolve("libs/ZombieBuddyCN.jar.zbs")),
                "signed .zbs sidecar exists");

        Class<?> javaModInfo = Class.forName("me.zed_0xff.zombie_buddy.JavaModInfo");
        Method parse = javaModInfo.getDeclaredMethod("parse", Path.class);
        parse.setAccessible(true);
        Method accessor;

        for (String version : new String[] {"41", "42"}) {
            Path modInfoDir = modRoot.resolve(version);
            check(Files.isRegularFile(modInfoDir.resolve("mod.info")), version + "/mod.info exists");
            Object parsed = parse.invoke(null, modInfoDir);
            check(parsed != null, "ZombieBuddy parsed " + version + "/mod.info");
            accessor = javaModInfo.getDeclaredMethod("javaPkgName");
            accessor.setAccessible(true);
            check("cn.zbcn".equals(accessor.invoke(parsed)), version + ": javaPkgName = cn.zbcn");
            accessor = javaModInfo.getDeclaredMethod("jarPath");
            accessor.setAccessible(true);
            Path jarPath = (Path) accessor.invoke(parsed);
            check(Files.isRegularFile(jarPath), version + ": declared JAR exists: " + jarPath);
            accessor = javaModInfo.getDeclaredMethod("javaPreload");
            accessor.setAccessible(true);
            check(Boolean.TRUE.equals(accessor.invoke(parsed)), version + ": javaPreload=true");
            accessor = javaModInfo.getDeclaredMethod("zbVersionMin");
            accessor.setAccessible(true);
            check("2.3.4".equals(accessor.invoke(parsed)), version + ": ZBVersionMin=2.3.4");
        }

        check(Files.readString(modRoot.resolve("41/mod.info")).toLowerCase().contains("require=zombiebuddy"),
                "B41 requires ZombieBuddy");
        check(Files.readString(modRoot.resolve("42/mod.info")).toLowerCase().contains("require=\\zombiebuddy"),
                "B42 requires ZombieBuddy");

        try (JarFile jf = new JarFile(jar.toFile())) {
            Manifest mf = jf.getManifest();
            check(mf != null, "JAR has manifest");
            check("true".equalsIgnoreCase(mf.getMainAttributes().getValue("ZB-Preload")),
                    "manifest ZB-Preload=true");
            check("cn.zbcn.agent.AgentMain".equals(mf.getMainAttributes().getValue("Premain-Class")),
                    "manifest Premain-Class set (Swing child agent)");
            check("true".equalsIgnoreCase(mf.getMainAttributes().getValue("Can-Retransform-Classes")),
                    "manifest Can-Retransform-Classes=true");
        }

        Class<?> preloadMods = Class.forName("me.zed_0xff.zombie_buddy.Loader$PreloadMods");
        Method hasManifestPreload = preloadMods.getDeclaredMethod("hasManifestPreload", Path.class);
        hasManifestPreload.setAccessible(true);
        check(Boolean.TRUE.equals(hasManifestPreload.invoke(null, jar)),
                "ZombieBuddy PreloadMods.hasManifestPreload() = true");

        check(jfContains(jar, "cn/zbcn/agent/LocalizeTransformer.class"), "transformer class bundled");
        check(jfContains(jar, "cn/zbcn/agent/CodePatcher.class"), "bytecode hook engine bundled");
        check(jfContains(jar, "cn/zbcn/agent/PoolStrings.class"), "string pool engine bundled");
        check(jfContains(jar, "fonts/NotoSansSC-subset.ttf"), "CJK font bundled");
        System.out.println("ModInfoPreloadTest: " + Tests.assertions + " assertions");
    }

    private static boolean jfContains(Path jar, String entry) throws Exception {
        try (JarFile jf = new JarFile(jar.toFile())) {
            return jf.getJarEntry(entry) != null;
        }
    }
}
