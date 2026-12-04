package laoyu.pzopt;

import java.lang.instrument.ClassFileTransformer;
import java.security.ProtectionDomain;
import laoyu.viewpoint.asm.*;

public final class DisplayTransformer implements ClassFileTransformer {
    @Override
    public byte[] transform(ClassLoader loader, String name, Class<?> type, ProtectionDomain domain, byte[] bytes) {
        if (!"pzopt/Overlay".equals(name)) return null;
        try {
            ClassReader reader = new ClassReader(bytes);
            ClassWriter writer = new ClassWriter(reader, ClassWriter.COMPUTE_MAXS);
            boolean[] changed = {false};
            reader.accept(new ClassVisitor(Opcodes.ASM9, writer) {
                @Override public MethodVisitor visitMethod(int access, String method, String desc, String signature, String[] exceptions) {
                    return new MethodVisitor(Opcodes.ASM9, super.visitMethod(access, method, desc, signature, exceptions)) {
                        @Override public void visitInvokeDynamicInsn(String method,String desc,Handle bootstrap,Object... args) {
                            if(bootstrap.getOwner().equals("java/lang/invoke/StringConcatFactory")
                                    && bootstrap.getName().equals("makeConcatWithConstants")
                                    && args.length>0 && args[0] instanceof String recipe && Strings.TEXT.containsKey(recipe)) {
                                bootstrap=new Handle(bootstrap.getTag(),"laoyu/pzopt/Concat",bootstrap.getName(),bootstrap.getDesc(),false);
                                changed[0]=true;
                            }
                            super.visitInvokeDynamicInsn(method,desc,bootstrap,args);
                        }
                        @Override public void visitMethodInsn(int opcode, String owner, String method, String desc, boolean itf) {
                            if (owner.equals("zombie/ui/TextManager") && opcode == Opcodes.INVOKEVIRTUAL && (
                                    method.equals("MeasureStringX") && desc.equals("(Lzombie/ui/UIFont;Ljava/lang/String;)I") ||
                                    method.equals("getFontHeight") && desc.equals("(Lzombie/ui/UIFont;)I") ||
                                    method.equals("DrawString") && desc.equals("(Lzombie/ui/UIFont;DDLjava/lang/String;DDDD)V"))) {
                                super.visitMethodInsn(Opcodes.INVOKESTATIC, "laoyu/pzopt/DisplayCalls", method,
                                        "(Lzombie/ui/TextManager;" + desc.substring(1), false);
                                changed[0] = true;
                            } else super.visitMethodInsn(opcode, owner, method, desc, itf);
                        }
                    };
                }
            }, 0);
            return changed[0] ? writer.toByteArray() : null;
        } catch (Throwable error) {
            System.err.println("[LaoYu PZ Optimization CN] transform failed: " + error);
            return null;
        }
    }
}
