package cn.zbcn.agent;

import java.io.IOException;
import java.io.InputStream;
import java.lang.reflect.Field;
import java.nio.file.Files;
import java.nio.file.Path;
import java.security.CodeSource;
import java.util.Map;

/** Resources retained by ZombieBuddy 3's in-memory mod loading pipeline. */
public final class ModResources {
    private ModResources() {}

    public static byte[] read(String name) throws IOException {
        if (name.startsWith("/") || name.contains("..")) {
            throw new IllegalArgumentException("resource must be relative to the mod JAR");
        }
        try (InputStream in = ModResources.class.getResourceAsStream("/" + name)) {
            if (in != null) {
                return in.readAllBytes();
            }
        }
        try {
            Registration registration = registration();
            if (registration != null) {
                Object resources = registration.transformed().getClass()
                        .getMethod("resources").invoke(registration.transformed());
                if (resources instanceof Map<?, ?> map && map.get(name) instanceof byte[] bytes) {
                    return bytes.clone();
                }
            }
        } catch (ReflectiveOperationException error) {
            throw new IOException("cannot read registered mod resource: " + name, error);
        }
        throw new IOException("resource absent from classpath and registered mod: " + name);
    }

    public static String sourceJar() {
        try {
            CodeSource source = ModResources.class.getProtectionDomain().getCodeSource();
            if (source != null && source.getLocation() != null) {
                Path path = Path.of(source.getLocation().toURI());
                if (Files.isRegularFile(path) && path.toString().endsWith(".jar")) {
                    return path.toAbsolutePath().normalize().toString();
                }
            }
            Registration registration = registration();
            if (registration != null && Files.isRegularFile(registration.path())) {
                return registration.path().toAbsolutePath().normalize().toString();
            }
        } catch (Exception ignored) {
            // Missing origin only disables the Swing child-agent fallback.
        }
        return null;
    }

    private static Registration registration() throws ReflectiveOperationException {
        Class<?> loaderClass = Class.forName("me.zed_0xff.zombie_buddy.Loader");
        Map<?, ?> loaders;
        Map<?, ?> jars;
        try {
            loaders = fieldMap(loaderClass, "g_mod_loaders");
            jars = fieldMap(loaderClass, "g_transformed_jars");
        } catch (NoSuchFieldException olderVersion) {
            return null; // 2.x exposes the original JAR resources directly.
        }
        ClassLoader ownLoader = ModResources.class.getClassLoader();
        for (var entry : loaders.entrySet()) {
            if (entry.getValue() != ownLoader || !(entry.getKey() instanceof Path path)) {
                continue;
            }
            Object transformed = jars.get(path);
            if (transformed == null) {
                continue;
            }
            Object classes = transformed.getClass().getMethod("classes").invoke(transformed);
            if (classes instanceof Map<?, ?> map && map.containsKey(ModResources.class.getName())) {
                return new Registration(path, transformed);
            }
        }
        return null;
    }

    private static Map<?, ?> fieldMap(Class<?> owner, String name) throws ReflectiveOperationException {
        Field field = owner.getDeclaredField(name);
        field.setAccessible(true);
        return (Map<?, ?>) field.get(null);
    }

    private record Registration(Path path, Object transformed) {}
}
