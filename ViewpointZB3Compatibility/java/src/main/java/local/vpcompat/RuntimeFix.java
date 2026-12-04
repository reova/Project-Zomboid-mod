package local.vpcompat;

import java.io.*;
import java.lang.instrument.Instrumentation;
import java.nio.file.*;
import java.util.*;
import java.util.jar.*;
import me.zed_0xff.zombie_buddy.ZombieBuddy;
import me.zed_0xff.zombie_buddy.transformers.TransformedJar;
import net.bytebuddy.dynamic.loading.ClassInjector;
import net.bytebuddy.jar.asm.ClassReader;

public final class RuntimeFix {
    static volatile Instrumentation instrumentation;
    private static final List<JarFile> resourceJars = new ArrayList<>();
    private RuntimeFix() {}

    public static boolean handles(TransformedJar jar) {
        return jar != null && jar.classes().containsKey("viewpoint.platform.Caches$Cache");
    }

    public static synchronized ClassLoader inject(TransformedJar jar) {
        ClassLoader parent = ZombieBuddy.class.getClassLoader();
        if (parent != ClassLoader.getSystemClassLoader() || instrumentation == null
                || !ClassInjector.UsingUnsafe.isAvailable()) {
            throw new IllegalStateException("Unsupported Viewpoint target class loader");
        }
        Map<String, byte[]> definitions = new LinkedHashMap<>();
        for (var entry : jar.classes().entrySet()) {
            try { parent.loadClass(entry.getKey()); }
            catch (ClassNotFoundException ignored) { definitions.put(entry.getKey(), entry.getValue()); }
        }
        if (definitions.isEmpty()) return parent;
        Map<String, byte[]> ordered = order(definitions);
        // Only the approved, transformed data supplied by ZombieBuddy enters the search path.
        exposeResources(definitions, jar.resources());
        new ClassInjector.UsingUnsafe(parent).injectRaw(ordered);
        System.out.println("[ViewpointZB3Compatibility] Loaded " + definitions.size()
                + " Viewpoint classes with " + jar.resources().size() + " resources");
        return parent;
    }

    static Map<String, byte[]> order(Map<String, byte[]> definitions) {
        Map<String, byte[]> ordered = new LinkedHashMap<>();
        Set<String> visiting = new HashSet<>();
        for (String name : definitions.keySet()) visit(name, definitions, ordered, visiting);
        return ordered;
    }

    private static void visit(String name, Map<String, byte[]> definitions,
            Map<String, byte[]> ordered, Set<String> visiting) {
        if (ordered.containsKey(name) || !definitions.containsKey(name)) return;
        if (!visiting.add(name)) throw new IllegalArgumentException("Cyclic class hierarchy: " + name);
        ClassReader reader = new ClassReader(definitions.get(name));
        if (reader.getSuperName() != null) visit(reader.getSuperName().replace('/', '.'), definitions, ordered, visiting);
        for (String iface : reader.getInterfaces()) visit(iface.replace('/', '.'), definitions, ordered, visiting);
        visiting.remove(name);
        ordered.put(name, definitions.get(name));
    }

    private static void exposeResources(Map<String, byte[]> definitions, Map<String, byte[]> resources) {
        Path file = null;
        try {
            file = Files.createTempFile("viewpoint-zb3-", ".jar");
            file.toFile().deleteOnExit();
            try (JarOutputStream output = new JarOutputStream(Files.newOutputStream(file))) {
                for (var entry : definitions.entrySet()) write(output, entry.getKey().replace('.', '/') + ".class", entry.getValue());
                for (var entry : resources.entrySet()) {
                    String upper = entry.getKey().toUpperCase(Locale.ROOT);
                    if (upper.startsWith("META-INF/") && (upper.endsWith(".SF") || upper.endsWith(".RSA")
                            || upper.endsWith(".DSA") || upper.endsWith(".EC"))) continue;
                    byte[] bytes = entry.getValue();
                    if (upper.equals(JarFile.MANIFEST_NAME)) {
                        Manifest manifest = new Manifest(new ByteArrayInputStream(bytes));
                        manifest.getEntries().clear();
                        ByteArrayOutputStream buffer = new ByteArrayOutputStream();
                        manifest.write(buffer);
                        bytes = buffer.toByteArray();
                    }
                    write(output, entry.getKey(), bytes);
                }
            }
            JarFile resourceJar = new JarFile(file.toFile());
            instrumentation.appendToSystemClassLoaderSearch(resourceJar);
            resourceJars.add(resourceJar);
        } catch (IOException error) {
            throw new UncheckedIOException("Cannot expose Viewpoint resources", error);
        }
    }

    private static void write(JarOutputStream output, String name, byte[] bytes) throws IOException {
        output.putNextEntry(new JarEntry(name));
        output.write(bytes);
        output.closeEntry();
    }
}
