package local.vpcompat;

import java.lang.instrument.ClassFileTransformer;
import java.security.MessageDigest;
import java.security.ProtectionDomain;
import java.util.HexFormat;
import java.util.*;
import java.io.IOException;
import me.zed_0xff.zombie_buddy.ZombieBuddy;
import net.bytebuddy.jar.asm.*;

public final class InjectorTransformer implements ClassFileTransformer {
    public static final String TARGET = "me/zed_0xff/zombie_buddy/ModJarInjector";
    private static final String ORIGINAL_HASH = "7d88d0b2fdf02b596036fac9c1134bcd9a1e488969b5e8cb5d80efa40cc1e521";
    private static final String JAR = "Lme/zed_0xff/zombie_buddy/transformers/TransformedJar;";
    volatile boolean applied;
    private final String expectedMethod;

    public InjectorTransformer() throws IOException {
        try (var input = ZombieBuddy.class.getResourceAsStream("/" + TARGET + ".class")) {
            if (input == null) throw new IOException("Missing official injector resource");
            byte[] original = input.readAllBytes();
            if (!ORIGINAL_HASH.equals(hash(original))) throw new IOException("Unsupported official injector");
            expectedMethod = fingerprint(original);
        }
    }

    private static String hash(byte[] bytes) {
        try { return HexFormat.of().formatHex(MessageDigest.getInstance("SHA-256").digest(bytes)); }
        catch (java.security.NoSuchAlgorithmException error) { throw new AssertionError(error); }
    }

    // Retransformation may rearrange the constant pool. Compare resolved instructions instead.
    private static String fingerprint(byte[] bytes) {
        List<String> instructions = new ArrayList<>();
        Map<Label, Integer> positions = new IdentityHashMap<>();
        Map<Integer, Label> jumps = new HashMap<>();
        List<Label[]> catchLabels = new ArrayList<>();
        List<String> catchTypes = new ArrayList<>();
        new ClassReader(bytes).accept(new ClassVisitor(Opcodes.ASM9) {
            @Override
            public MethodVisitor visitMethod(int access, String name, String descriptor, String signature, String[] exceptions) {
                if (!name.equals("injectMerged") || !descriptor.equals("(" + JAR + ")Ljava/lang/ClassLoader;")) return null;
                instructions.add("access " + access);
                return new MethodVisitor(Opcodes.ASM9) {
                    @Override public void visitLabel(Label label) { positions.put(label, instructions.size()); }
                    @Override public void visitInsn(int opcode) { instructions.add("insn " + opcode); }
                    @Override public void visitIntInsn(int opcode, int operand) { instructions.add("int " + opcode + " " + operand); }
                    @Override public void visitVarInsn(int opcode, int variable) { instructions.add("var " + opcode + " " + variable); }
                    @Override public void visitTypeInsn(int opcode, String type) { instructions.add("type " + opcode + " " + type); }
                    @Override public void visitFieldInsn(int opcode, String owner, String name, String descriptor) { instructions.add("field " + opcode + " " + owner + " " + name + " " + descriptor); }
                    @Override public void visitMethodInsn(int opcode, String owner, String name, String descriptor, boolean isInterface) { instructions.add("method " + opcode + " " + owner + " " + name + " " + descriptor + " " + isInterface); }
                    @Override public void visitInvokeDynamicInsn(String name, String descriptor, Handle bootstrap, Object... arguments) { instructions.add("dynamic " + name + " " + descriptor + " " + bootstrap + " " + Arrays.toString(arguments)); }
                    @Override public void visitJumpInsn(int opcode, Label label) { jumps.put(instructions.size(), label); instructions.add("jump " + opcode); }
                    @Override public void visitLdcInsn(Object value) { instructions.add("ldc " + value); }
                    @Override public void visitIincInsn(int variable, int increment) { instructions.add("inc " + variable + " " + increment); }
                    @Override public void visitTryCatchBlock(Label start, Label end, Label handler, String type) {
                        catchLabels.add(new Label[] {start, end, handler});
                        catchTypes.add(type);
                    }
                    @Override public void visitTableSwitchInsn(int min, int max, Label dflt, Label... labels) { instructions.add("unsupported switch"); }
                    @Override public void visitLookupSwitchInsn(Label dflt, int[] keys, Label[] labels) { instructions.add("unsupported switch"); }
                    @Override public void visitMultiANewArrayInsn(String descriptor, int dimensions) { instructions.add("array " + descriptor + " " + dimensions); }
                };
            }
        }, ClassReader.SKIP_DEBUG | ClassReader.SKIP_FRAMES);
        for (var entry : jumps.entrySet()) instructions.set(entry.getKey(), instructions.get(entry.getKey()) + " " + positions.get(entry.getValue()));
        for (int i = 0; i < catchLabels.size(); i++) {
            Label[] labels = catchLabels.get(i);
            instructions.add("catch " + catchTypes.get(i) + " " + positions.get(labels[0]) + " " + positions.get(labels[1]) + " " + positions.get(labels[2]));
        }
        return String.join("\n", instructions);
    }

    @Override
    public byte[] transform(ClassLoader loader, String name, Class<?> redefined,
            ProtectionDomain domain, byte[] bytes) {
        if (!TARGET.equals(name)) return null;
        try {
            if (!expectedMethod.equals(fingerprint(bytes))) {
                System.err.println("[ViewpointZB3Compatibility] Unsupported injector bytecode; patch skipped");
                return null;
            }
            ClassReader reader = new ClassReader(bytes);
            ClassWriter writer = new ClassWriter(reader, ClassWriter.COMPUTE_MAXS);
            boolean[] found = {false};
            reader.accept(new ClassVisitor(Opcodes.ASM9, writer) {
                @Override
                public MethodVisitor visitMethod(int access, String method, String descriptor, String signature, String[] exceptions) {
                    MethodVisitor delegate = super.visitMethod(access, method, descriptor, signature, exceptions);
                    if (!method.equals("injectMerged") || !descriptor.equals("(" + JAR + ")Ljava/lang/ClassLoader;")) return delegate;
                    found[0] = true;
                    return new MethodVisitor(Opcodes.ASM9, delegate) {
                        @Override
                        public void visitCode() {
                            super.visitCode();
                            Label original = new Label();
                            visitVarInsn(Opcodes.ALOAD, 0);
                            visitMethodInsn(Opcodes.INVOKESTATIC, "local/vpcompat/RuntimeFix", "handles", "(" + JAR + ")Z", false);
                            visitJumpInsn(Opcodes.IFEQ, original);
                            visitVarInsn(Opcodes.ALOAD, 0);
                            visitMethodInsn(Opcodes.INVOKESTATIC, "local/vpcompat/RuntimeFix", "inject", "(" + JAR + ")Ljava/lang/ClassLoader;", false);
                            visitInsn(Opcodes.ARETURN);
                            visitLabel(original);
                            visitFrame(Opcodes.F_SAME, 0, null, 0, null);
                        }
                    };
                }
            }, 0);
            if (!found[0]) return null;
            applied = true;
            return writer.toByteArray();
        } catch (Throwable error) {
            System.err.println("[ViewpointZB3Compatibility] Transformer failed: " + error);
            return null;
        }
    }
}
