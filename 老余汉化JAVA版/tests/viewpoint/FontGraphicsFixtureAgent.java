package laoyu.viewpoint;

import java.lang.instrument.*;
import java.security.ProtectionDomain;
import laoyu.viewpoint.asm.*;

/** Test only: exercise the real upload method with OpenGL calls replaced. */
public final class FontGraphicsFixtureAgent {
    public static void premain(String args, Instrumentation instrumentation) {
        instrumentation.addTransformer(new ClassFileTransformer() {
            @Override public byte[] transform(ClassLoader loader,String name,Class<?> type,
                                               ProtectionDomain domain,byte[] bytes) {
                if (!"imgui/gl3/ImGuiImplGl3".equals(name)) return null;
                ClassReader reader = new ClassReader(bytes);
                ClassWriter writer = new ClassWriter(reader, 0);
                reader.accept(new ClassVisitor(Opcodes.ASM9, writer) {
                    @Override public MethodVisitor visitMethod(int access,String method,String desc,String sig,String[] errors) {
                        MethodVisitor base = super.visitMethod(access,method,desc,sig,errors);
                        if (!method.equals("updateFontsTexture")) return base;
                        return new MethodVisitor(Opcodes.ASM9,base) {
                            @Override public void visitMethodInsn(int op,String owner,String name,String desc,boolean itf) {
                                if (owner.equals("org/lwjgl/opengl/GL32"))
                                    owner = "laoyu/viewpoint/FontCompatibilityVerification$Graphics";
                                super.visitMethodInsn(op,owner,name,desc,itf);
                            }
                        };
                    }
                },0);
                return writer.toByteArray();
            }
        },true);
        if ("preload".equals(args)) {
            try {
                for (String name : new String[]{"imgui.ImGui","imgui.ImFontAtlas","imgui.ImFontConfig","imgui.gl3.ImGuiImplGl3"})
                    Class.forName(name,false,FontGraphicsFixtureAgent.class.getClassLoader());
            } catch (ClassNotFoundException error) { throw new IllegalStateException(error); }
        }
    }
}
