package local.basementrooms;

import java.lang.reflect.*;
import java.nio.file.*;
import java.util.jar.JarFile;

/** Execute the real loader shipped in each supported ZombieBuddy dependency. */
public final class MetadataTest {
    private static int checks;
    public static void main(String[] args) throws Exception {
        Path mod = Path.of(args[0]).toAbsolutePath().normalize();
        boolean modern = args[1].equals("zb3");
        Class<?> info = Class.forName("me.zed_0xff.zombie_buddy.JavaModInfo");
        Method parse = info.getDeclaredMethod("parse", Path.class); parse.setAccessible(true);
        Method merged = info.getDeclaredMethod("parseMerged", Path.class, Path.class); merged.setAccessible(true);
        Class<?> zb = Class.forName("me.zed_0xff.zombie_buddy.ZombieBuddy");
        Field version = zb.getDeclaredField("version"); version.setAccessible(true);
        String actual = (String) version.get(null);
        check(actual != null && actual.startsWith(modern ? "3." : "2.3.4"), "real framework version matches build");
        try {
            verify(info, parse.invoke(null, mod.resolve("42")), modern);
            verify(info, parse.invoke(null, mod.resolve("common")), modern);
            verify(info, merged.invoke(null, mod.resolve("common"), mod.resolve("42")), modern);
            zombie.network.GameServer.server = true;
            verify(info, parse.invoke(null, mod.resolve("42")), modern);
            zombie.network.GameServer.server = false;
            if (modern) {
                version.set(null, "3.0.0");
                verify(info, parse.invoke(null, mod.resolve("42")), true);
                version.set(null, "2.3.4");
                verify(info, parse.invoke(null, mod.resolve("42")), false);
                version.set(null, "4.0.0");
            } else { version.set(null, "2.3.3"); }
            check(parse.invoke(null, mod.resolve("42")) == null, "out-of-range version is rejected");
        } finally { version.set(null, actual); zombie.network.GameServer.server = false; }
        System.out.println("PASS: " + args[1] + " actual loader selection (" + checks + " assertions; runtime=" + actual + ")");
    }
    private static void verify(Class<?> owner, Object parsed, boolean modern) throws Exception {
        check(parsed != null, "metadata accepted");
        Method pathAccessor = owner.getDeclaredMethod("jarPath"); pathAccessor.setAccessible(true);
        Path path = (Path) pathAccessor.invoke(parsed);
        String expected = "BasementRoomPartitions-" + (modern ? "zb3" : "zb2") + ".jar";
        check(path.getFileName().toString().equals(expected), "exactly the matching JAR selected");
        check(Files.isRegularFile(path), "selected JAR exists");
        try (JarFile jar = new JarFile(path.toFile())) {
            check(jar.getEntry("local/basementrooms/Main.class") != null, "Main exists in selected package");
            check(jar.getManifest().getMainAttributes().getValue("ZombieBuddy-Target-API").equals(modern ? "3.0.0" : "2.3.4"),
                "JAR was separately built for selected API");
        }
    }
    private static void check(boolean value, String message) {
        checks++; if (!value) throw new AssertionError(message);
    }
}
