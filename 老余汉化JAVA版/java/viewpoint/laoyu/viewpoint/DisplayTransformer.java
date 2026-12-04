package laoyu.viewpoint;

import java.lang.instrument.ClassFileTransformer;
import java.security.ProtectionDomain;
import laoyu.viewpoint.asm.*;

public final class DisplayTransformer implements ClassFileTransformer {
    private static final String BRIDGE = "laoyu/viewpoint/DisplayCalls";

    public static boolean supports(String name) {
        return name!=null && (name.startsWith("viewpoint/") || name.equals("sourcemove/Wire"));
    }

    @Override
    public byte[] transform(ClassLoader loader, String name, Class<?> type,
                            ProtectionDomain domain, byte[] bytes) {
        if (!supports(name)) return null;
        try {
            ClassReader reader = new ClassReader(bytes);
            ClassWriter writer = new ClassWriter(reader, ClassWriter.COMPUTE_MAXS);
            boolean[] changed = {false};
            reader.accept(new ClassVisitor(Opcodes.ASM9, writer) {
                @Override
                public MethodVisitor visitMethod(int access, String method, String descriptor,
                                                 String signature, String[] exceptions) {
                    MethodVisitor base = super.visitMethod(access, method, descriptor, signature, exceptions);
                    return new MethodVisitor(Opcodes.ASM9, base) {
                        @Override
                        public void visitCode() {
                            super.visitCode();
                            // Caption uppercasing happens before the ordinary display hook.
                            if (name.equals("viewpoint/platform/Widgets") && method.equals("caption")
                                    && descriptor.equals("(Ljava/lang/String;)V")) {
                                super.visitVarInsn(Opcodes.ALOAD, 0);
                                super.visitMethodInsn(Opcodes.INVOKESTATIC, "laoyu/viewpoint/UiText", "text",
                                        "(Ljava/lang/String;)Ljava/lang/String;", false);
                                super.visitVarInsn(Opcodes.ASTORE, 0);
                                changed[0] = true;
                            }
                        }
                        @Override
                        public void visitInsn(int opcode) {
                            if(opcode==Opcodes.ARETURN && name.equals("viewpoint/iris/IrisPack")
                                    && method.equals("lang") && descriptor.equals("(Lviewpoint/iris/PackSource;)Ljava/util/Map;")) {
                                super.visitInsn(Opcodes.DUP);
                                super.visitVarInsn(Opcodes.ALOAD,0);
                                super.visitMethodInsn(Opcodes.INVOKESTATIC,"laoyu/viewpoint/ShaderPackText","register",
                                    "(Ljava/util/Map;Ljava/lang/Object;)V",false);
                                changed[0]=true;
                            }
                            super.visitInsn(opcode);
                        }
                        @Override
                        public void visitMethodInsn(int opcode, String owner, String called,
                                                    String desc, boolean itf) {
                            if (owner.equals("imgui/ImFontAtlas") && called.equals("clear") && desc.equals("()V")) {
                                super.visitMethodInsn(Opcodes.INVOKESTATIC,"laoyu/viewpoint/CnFont",
                                    "clearAtlas","(Limgui/ImFontAtlas;)V",false);
                                changed[0]=true;
                                return;
                            }
                            String bridge = DisplayCalls.bridge(owner, called, desc);
                            if (bridge != null) {
                                String bridgeDesc = opcode == Opcodes.INVOKESTATIC ? desc
                                    : "(L" + owner + ";" + desc.substring(1);
                                super.visitMethodInsn(Opcodes.INVOKESTATIC, BRIDGE, bridge, bridgeDesc, false);
                                changed[0] = true;
                                return;
                            }
                            if (name.equals("viewpoint/platform/ImGuiFrame")
                                    && called.equals("createContext") && owner.equals("imgui/ImGui")
                                    && desc.equals("()Limgui/internal/ImGuiContext;")) {
                                super.visitMethodInsn(Opcodes.INVOKESTATIC, "laoyu/viewpoint/CnFont",
                                    "createContext", desc, false);
                                changed[0] = true;
                                return;
                            }
                            if (name.equals("viewpoint/platform/ImGuiFrame")
                                    && called.equals("newFrame") && owner.equals("imgui/ImGui")
                                    && desc.equals("()V")) {
                                super.visitMethodInsn(Opcodes.INVOKESTATIC, "laoyu/viewpoint/CnFont",
                                    "newFrame", desc, false);
                                changed[0] = true;
                                return;
                            }
                            if (name.equals("viewpoint/platform/ImGuiFrame")
                                    && called.equals("getCurrentContext") && owner.equals("imgui/ImGui")
                                    && desc.equals("()Limgui/internal/ImGuiContext;")) {
                                super.visitMethodInsn(Opcodes.INVOKESTATIC, "laoyu/viewpoint/CnFont",
                                    "snapshotContext", desc, false);
                                changed[0] = true;
                                return;
                            }
                            super.visitMethodInsn(opcode, owner, called, desc, itf);
                        }
                    };
                }
            }, 0);
            return changed[0] ? writer.toByteArray() : null;
        } catch (Throwable error) {
            System.err.println("[LaoYu Viewpoint CN] transform failed " + name + ": " + error);
            return null;
        }
    }
}
