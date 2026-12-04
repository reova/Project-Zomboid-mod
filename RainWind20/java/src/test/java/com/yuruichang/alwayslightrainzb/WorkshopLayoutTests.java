package com.yuruichang.alwayslightrainzb;

import java.nio.file.*;
import java.lang.reflect.Method;
import zombie.core.znet.SteamWorkshopItem;

public final class WorkshopLayoutTests {
    public static void main(String[] args) throws Exception {
        Path root = Path.of(args[0]);
        // Standalone test JVM: initialize the filesystem base to our fixture.
        zombie.ZomboidFileSystem.instance.base.set(root.toFile());
        SteamWorkshopItem item = new SteamWorkshopItem(root.toString());
        for (String method : new String[]{"validateFileTypes", "validateModsFolder"}) {
            Method validate = SteamWorkshopItem.class.getDeclaredMethod(method, Path.class);
            validate.setAccessible(true);
            Path path = root.resolve(method.equals("validateFileTypes") ? "Contents" : "Contents/mods");
            Object error = validate.invoke(item, path);
            if (error != null) throw new AssertionError(method + ": " + error);
        }
        Path bundle = root.resolve("Contents/mods/RainWind20/Standalone");
        for (String name : new String[]{"Install.cmd", "Uninstall.cmd", "Launcher.ps1", "Install-LightRain.ps1", "LightRainLoader.jar", "README.md"}) {
            if (!Files.isRegularFile(bundle.resolve(name))) throw new AssertionError("Missing " + name);
        }
        System.out.println("Workshop: game file-type and mod-layout validators passed; standalone bundle complete.");
    }
}
