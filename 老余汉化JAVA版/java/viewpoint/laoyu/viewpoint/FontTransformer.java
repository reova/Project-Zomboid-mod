package laoyu.viewpoint;

import java.lang.instrument.ClassFileTransformer;
import java.security.ProtectionDomain;
import laoyu.viewpoint.asm.*;

/** Shared binding hooks check the active Viewpoint context before touching fonts. */
public final class FontTransformer implements ClassFileTransformer {
    public static boolean supports(String name) {
        return name.equals("imgui/ImGui") || name.equals("imgui/ImFontAtlas") || name.equals("imgui/ImFontConfig")
            || name.equals("imgui/gl3/ImGuiImplGl3");
    }

    @Override public byte[] transform(ClassLoader loader, String name, Class<?> type,
                                     ProtectionDomain domain, byte[] bytes) {
        if (name == null || !supports(name)) return null;
        try {
            ClassReader reader = new ClassReader(bytes);
            ClassWriter writer = new ClassWriter(reader, ClassWriter.COMPUTE_FRAMES | ClassWriter.COMPUTE_MAXS);
            boolean[] changed = {false};
            reader.accept(new ClassVisitor(Opcodes.ASM9, writer) {
                @Override public MethodVisitor visitMethod(int access, String method, String desc,
                                                           String signature, String[] exceptions) {
                    MethodVisitor base = super.visitMethod(access, method, desc, signature, exceptions);
                    if ((access & (Opcodes.ACC_NATIVE | Opcodes.ACC_ABSTRACT)) != 0) return base;
                    boolean add = name.equals("imgui/ImFontAtlas") && method.startsWith("addFont")
                        && desc.endsWith(")Limgui/ImFont;");
                    return new MethodVisitor(Opcodes.ASM9, base) {
                        @Override public void visitCode() {
                            super.visitCode();
                            if (name.equals("imgui/ImFontAtlas") && desc.equals("()V")
                                    && (method.equals("clear") || method.equals("clearFonts"))) {
                                super.visitVarInsn(Opcodes.ALOAD, 0);
                                super.visitMethodInsn(Opcodes.INVOKESTATIC, "laoyu/viewpoint/CnFont",
                                    "atlasCleared", "(Limgui/ImFontAtlas;)V", false);
                                changed[0] = true;
                            }
                            if (add) {
                                int index = 1;
                                for (Type arg : Type.getArgumentTypes(desc)) {
                                    if (arg.getDescriptor().equals("Limgui/ImFontConfig;")) {
                                        super.visitVarInsn(Opcodes.ALOAD, index);
                                        super.visitMethodInsn(Opcodes.INVOKESTATIC, "laoyu/viewpoint/CnFont",
                                            "prepareConfig", "(Limgui/ImFontConfig;)V", false);
                                        changed[0] = true;
                                    }
                                    index += arg.getSize();
                                }
                            }
                            if (name.equals("imgui/ImGui") && method.equals("destroyContext")
                                    && desc.equals("(Limgui/internal/ImGuiContext;)V")) {
                                super.visitVarInsn(Opcodes.ALOAD, 0);
                                super.visitMethodInsn(Opcodes.INVOKESTATIC, "laoyu/viewpoint/CnFont",
                                    "contextDestroyed", "(Limgui/internal/ImGuiContext;)V", false);
                                changed[0] = true;
                            }
                            if (name.equals("imgui/gl3/ImGuiImplGl3")
                                    && method.equals("updateFontsTexture") && desc.equals("()V")) {
                                super.visitMethodInsn(Opcodes.INVOKESTATIC, "laoyu/viewpoint/CnFont",
                                    "beforeFontUpload", "()V", false);
                                changed[0] = true;
                            }
                        }

                        @Override public void visitMethodInsn(int op, String owner, String called,
                                                              String signature, boolean itf) {
                            if (add && owner.equals("imgui/ImFontAtlas") && called.startsWith("nAddFont")
                                    && signature.endsWith("[S)J")) {
                                Label original = new Label(), done = new Label();
                                Label start = new Label(), end = new Label(), failed = new Label();
                                super.visitVarInsn(Opcodes.ALOAD, 0);
                                super.visitMethodInsn(Opcodes.INVOKESTATIC, "laoyu/viewpoint/CnFont",
                                    "isViewpointAtlas", "(Limgui/ImFontAtlas;)Z", false);
                                super.visitJumpInsn(Opcodes.IFEQ, original);
                                boolean config = signature.endsWith("J[S)J");
                                super.visitMethodInsn(Opcodes.INVOKESTATIC, "laoyu/viewpoint/NativeGlyphRanges",
                                    "begin", config ? "(J[S)J" : "([S)J", false);
                                super.visitTryCatchBlock(start, end, failed, null);
                                super.visitLabel(start);
                                String stable = signature.substring(0, signature.length() - 4)
                                    + (config ? "" : "J") + ")J";
                                super.visitMethodInsn(op, owner, called, stable, itf);
                                super.visitLabel(end);
                                super.visitMethodInsn(Opcodes.INVOKESTATIC, "laoyu/viewpoint/NativeGlyphRanges",
                                    "end", "()V", false);
                                super.visitJumpInsn(Opcodes.GOTO, done);
                                super.visitLabel(failed);
                                super.visitMethodInsn(Opcodes.INVOKESTATIC, "laoyu/viewpoint/NativeGlyphRanges",
                                    "end", "()V", false);
                                super.visitInsn(Opcodes.ATHROW);
                                super.visitLabel(original);
                                super.visitMethodInsn(op, owner, called, signature, itf);
                                super.visitLabel(done);
                                changed[0] = true;
                                return;
                            }
                            super.visitMethodInsn(op, owner, called, signature, itf);
                            if (name.equals("imgui/ImFontConfig") && method.equals("setGlyphRanges")
                                    && called.equals("nSetGlyphRanges")) {
                                super.visitVarInsn(Opcodes.ALOAD, 0);
                                super.visitVarInsn(Opcodes.ALOAD, 1);
                                super.visitMethodInsn(Opcodes.INVOKESTATIC, "laoyu/viewpoint/CnFont",
                                    "glyphRangesChanged", "(Limgui/ImFontConfig;[S)V", false);
                                changed[0] = true;
                            }
                        }

                        @Override public void visitInsn(int opcode) {
                            if (name.equals("imgui/ImGui") && method.equals("createContext")
                                    && opcode == Opcodes.ARETURN) {
                                super.visitInsn(Opcodes.DUP);
                                super.visitMethodInsn(Opcodes.INVOKESTATIC, "laoyu/viewpoint/CnFont",
                                    "contextCreated", "(Limgui/internal/ImGuiContext;)V", false);
                                changed[0] = true;
                            }
                            if (add && opcode == Opcodes.ARETURN) {
                                super.visitInsn(Opcodes.DUP);
                                super.visitVarInsn(Opcodes.ALOAD, 0);
                                int index = 1, sizeIndex = -1, configIndex = -1;
                                for (Type arg : Type.getArgumentTypes(desc)) {
                                    if (arg.getSort() == Type.FLOAT) sizeIndex = index;
                                    if (arg.getDescriptor().equals("Limgui/ImFontConfig;")) configIndex = index;
                                    index += arg.getSize();
                                }
                                if (sizeIndex >= 0) super.visitVarInsn(Opcodes.FLOAD, sizeIndex);
                                else if (configIndex >= 0) {
                                    super.visitVarInsn(Opcodes.ALOAD, configIndex);
                                    super.visitMethodInsn(Opcodes.INVOKEVIRTUAL, "imgui/ImFontConfig",
                                        "getSizePixels", "()F", false);
                                }
                                else super.visitLdcInsn(13f);
                                super.visitMethodInsn(Opcodes.INVOKESTATIC, "laoyu/viewpoint/CnFont",
                                    "fontAdded", "(Limgui/ImFont;Limgui/ImFontAtlas;F)V", false);
                                changed[0] = true;
                            }
                            super.visitInsn(opcode);
                        }
                    };
                }
            }, 0);
            return changed[0] ? writer.toByteArray() : null;
        } catch (Throwable error) {
            System.err.println("[LaoYu Viewpoint CN] font transform failed " + name + ": " + error);
            return null;
        }
    }
}
