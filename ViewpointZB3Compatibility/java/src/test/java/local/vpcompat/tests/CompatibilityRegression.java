package local.vpcompat.tests;

import java.nio.file.*;
import java.util.*;
import me.zed_0xff.zombie_buddy.transformers.*;
import net.bytebuddy.jar.asm.*;

public final class CompatibilityRegression {
    private static ClassLoader inject(TransformedJar jar) throws Exception {
        var method = Class.forName("me.zed_0xff.zombie_buddy.ModJarInjector").getDeclaredMethod("injectMerged", TransformedJar.class);
        method.setAccessible(true);
        try { return (ClassLoader) method.invoke(null, jar); }
        catch (java.lang.reflect.InvocationTargetException error) { if (error.getCause() instanceof RuntimeException runtime) throw runtime; throw error; }
    }
    public static void main(String[] args) throws Exception {
        var verbosity = Class.forName("me.zed_0xff.zombie_buddy.Loader").getDeclaredField("g_verbosity"); verbosity.setAccessible(true); verbosity.set(null, 1);
        TransformedJar fix = Pipeline.transformPatchJar(Path.of(args[1]), "local.vpcompat");
        if (!"local.vpcompat.Main".equals(fix.mainClassName())) throw new AssertionError("Missing mod entry point");
        ClassLoader shared = inject(fix);
        if (shared != ClassLoader.getSystemClassLoader()) throw new AssertionError("Changed fix loader");
        if (args[0].equals("unsupported")) {
            var version = Class.forName("me.zed_0xff.zombie_buddy.ZombieBuddy").getDeclaredField("version");
            version.setAccessible(true);
            version.set(null, "3.0.0-beta2");
        }
        if (!args[0].equals("baseline")) {
            Class<?> main = shared.loadClass(fix.mainClassName());
            main.getMethod("main", String[].class).invoke(null, (Object) new String[0]);
            checkGuards(shared);
            main.getMethod("main", String[].class).invoke(null, (Object) new String[0]);
        }
        TransformedJar viewpoint = Pipeline.transformPatchJar(Path.of(args[2]), "viewpoint");
        System.out.println("VIEWPOINT_TRANSFORMED_CLASSES=" + viewpoint.classes().size());
        ClassLoader loader;
        try {
            loader = inject(viewpoint);
        } catch (Throwable error) {
            if (args[0].equals("fixed")) throw error;
            if (!error.toString().contains("viewpoint/platform/Caches$Cache")) throw new AssertionError("Different baseline error", error);
            System.out.println("PASS: " + args[0] + " leaves original Caches$Cache failure unchanged");
            return;
        }
        if (!args[0].equals("fixed")) throw new AssertionError("Unpatched version unexpectedly loaded Viewpoint");
        if (loader != shared) throw new AssertionError("Changed shared static state loader");
        for (String name : viewpoint.classes().keySet()) loader.loadClass(name);
        int resources = 0;
        for (var entry : viewpoint.resources().entrySet()) {
            if (entry.getKey().startsWith("META-INF/")) continue;
            try (var input = loader.getResourceAsStream(entry.getKey())) {
                if (input == null || !Arrays.equals(input.readAllBytes(), entry.getValue())) {
                    throw new AssertionError("Missing or changed Viewpoint resource " + entry.getKey());
                }
            }
            resources++;
        }
        if (resources == 0) throw new AssertionError("No real resources exercised");
        if (inject(viewpoint) != loader) throw new AssertionError("Repeated injection changed loader");
        // A following unrelated Java mod must still use the original injector branch.
        TransformedJar following = Pipeline.transformPatchJar(Path.of(args[3]), "local.basementrooms");
        if (inject(following) != loader) throw new AssertionError("Following mod loader changed");
        loader.loadClass("local.basementrooms.Main");
        System.out.println("PASS: all Viewpoint classes and " + resources + " resources; repeat load; following BasementRoomPartitions");
    }

    private static void checkGuards(ClassLoader loader) throws Exception {
        String target = "me/zed_0xff/zombie_buddy/ModJarInjector";
        byte[] bytes;
        try (var input = loader.getResourceAsStream(target + ".class")) { bytes = input.readAllBytes(); }
        var transformer = (java.lang.instrument.ClassFileTransformer) loader.loadClass("local.vpcompat.InjectorTransformer").getConstructor().newInstance();
        if (transformer.transform(loader, "unrelated/Class", null, null, bytes) != null) throw new AssertionError("Touched unrelated class");
        if (transformer.transform(loader, target, null, null, bytes) == null) throw new AssertionError("Rejected supported method");
        ClassReader reader = new ClassReader(bytes);
        ClassWriter writer = new ClassWriter(reader, 0);
        reader.accept(new ClassVisitor(Opcodes.ASM9, writer) {
            @Override public MethodVisitor visitMethod(int access, String name, String desc, String sig, String[] exceptions) {
                MethodVisitor delegate = super.visitMethod(access, name, desc, sig, exceptions);
                if (!name.equals("injectMerged")) return delegate;
                return new MethodVisitor(Opcodes.ASM9, delegate) {
                    @Override public void visitMethodInsn(int opcode, String owner, String method, String descriptor, boolean isInterface) {
                        super.visitMethodInsn(opcode, owner, method.equals("injectRaw") ? "changedInjectRaw" : method, descriptor, isInterface);
                    }
                };
            }
        }, 0);
        if (transformer.transform(loader, target, null, null, writer.toByteArray()) != null) throw new AssertionError("Patched changed injector");
        System.out.println("PASS: unrelated class and changed injector guards");
    }
}

