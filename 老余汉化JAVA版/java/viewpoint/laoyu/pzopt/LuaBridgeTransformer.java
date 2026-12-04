package laoyu.pzopt;

import java.lang.instrument.ClassFileTransformer;
import java.security.ProtectionDomain;
import laoyu.viewpoint.asm.*;

public final class LuaBridgeTransformer implements ClassFileTransformer {
    @Override public byte[] transform(ClassLoader loader, String name, Class<?> type,
                                     ProtectionDomain domain, byte[] bytes) {
        if (!"zombie/Lua/LuaManager".equals(name)) return null;
        ClassReader reader = new ClassReader(bytes);
        ClassWriter writer = new ClassWriter(reader, ClassWriter.COMPUTE_MAXS);
        boolean[] changed = {false};
        reader.accept(new ClassVisitor(Opcodes.ASM9, writer) {
            @Override public MethodVisitor visitMethod(int access, String method, String desc,
                                                       String signature, String[] exceptions) {
                MethodVisitor base = super.visitMethod(access, method, desc, signature, exceptions);
                if (!method.equals("init") || !desc.equals("()V")) return base;
                return new MethodVisitor(Opcodes.ASM9, base) {
                    @Override public void visitInsn(int op) {
                        if (op == Opcodes.RETURN) {
                            super.visitMethodInsn(Opcodes.INVOKESTATIC, "laoyu/pzopt/LayoutText", "install", "()V", false);
                            changed[0] = true;
                        }
                        super.visitInsn(op);
                    }
                };
            }
        }, 0);
        return changed[0] ? writer.toByteArray() : null;
    }
}
