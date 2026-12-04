package cn.zbcn.tests;

import java.awt.image.BufferedImage;
import java.lang.reflect.Constructor;
import java.lang.reflect.Method;
import java.nio.ByteBuffer;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.concurrent.atomic.AtomicReference;
import java.util.jar.JarFile;
import javax.imageio.ImageIO;

import imgui.ImGui;
import imgui.gl3.ImGuiImplGl3;
import org.lwjgl.glfw.GLFW;
import org.lwjgl.opengl.GL;
import org.lwjgl.opengl.GL11;
import org.lwjgl.system.MemoryUtil;

/** Offscreen rendering of the translated upstream approval dialog. */
public final class PipelineDialogRender {
    private PipelineDialogRender() {}

    public static void save(ClassLoader modLoader, Path frameworkJar, Path output) throws Exception {
        String name = "me.zed_0xff.zombie_buddy.frontend.ImguiApprovalDialog";
        Class<?> patcher = Class.forName("cn.zbcn.agent.ClassPatcher", true, modLoader);
        Method patch = patcher.getMethod("patch", byte[].class, String.class);
        ClassLoader frontendLoader = new ClassLoader(modLoader) {
            @Override protected Class<?> loadClass(String className, boolean resolve) throws ClassNotFoundException {
                if (!className.equals(name) && !className.startsWith(name + "$")) {
                    return super.loadClass(className, resolve);
                }
                synchronized (getClassLoadingLock(className)) {
                    Class<?> type = findLoadedClass(className);
                    if (type == null) {
                        try (JarFile jar = new JarFile(frameworkJar.toFile())) {
                            var entry = jar.getJarEntry(className.replace('.', '/') + ".class");
                            byte[] bytes;
                            try (var in = jar.getInputStream(entry)) { bytes = in.readAllBytes(); }
                            if (className.equals(name)) bytes = (byte[]) patch.invoke(null, bytes, className);
                            type = defineClass(className, bytes, 0, bytes.length);
                        } catch (Exception error) { throw new ClassNotFoundException(className, error); }
                    }
                    if (resolve) resolveClass(type);
                    return type;
                }
            }
        };
        Class<?> dialogClass = Class.forName(name, true, frontendLoader);
        Constructor<?> constructor = dialogClass.getDeclaredConstructor(java.util.List.class, AtomicReference.class);
        constructor.setAccessible(true);
        Object dialog = constructor.newInstance(new ArrayList<>(), new AtomicReference<>());
        Method draw = dialogClass.getDeclaredMethod("draw");
        draw.setAccessible(true);

        if (!GLFW.glfwInit()) throw new IllegalStateException("GLFW initialization failed");
        long window = 0;
        ImGuiImplGl3 renderer = new ImGuiImplGl3();
        boolean initialized = false;
        try {
            GLFW.glfwDefaultWindowHints();
            GLFW.glfwWindowHint(GLFW.GLFW_VISIBLE, GLFW.GLFW_FALSE);
            window = GLFW.glfwCreateWindow(1200, 720, "Font regression", 0, 0);
            if (window == 0) throw new IllegalStateException("offscreen GL window unavailable");
            GLFW.glfwMakeContextCurrent(window);
            GL.createCapabilities();
            ImGui.getIO().setIniFilename(null);
            ImGui.getIO().setDisplaySize(1200, 720);
            ImGui.getIO().setDeltaTime(1.0f / 60);
            renderer.init();
            initialized = true;
            for (int frame = 0; frame < 2; frame++) {
                GL11.glViewport(0, 0, 1200, 720);
                GL11.glClearColor(0.02f, 0.02f, 0.02f, 1);
                GL11.glClear(GL11.GL_COLOR_BUFFER_BIT);
                ImGui.newFrame();
                draw.invoke(dialog);
                ImGui.render();
                renderer.renderDrawData(ImGui.getDrawData());
            }
            ByteBuffer pixels = MemoryUtil.memAlloc(1200 * 720 * 4);
            try {
                GL11.glReadPixels(0, 0, 1200, 720, GL11.GL_RGBA, GL11.GL_UNSIGNED_BYTE, pixels);
                BufferedImage image = new BufferedImage(1200, 720, BufferedImage.TYPE_INT_ARGB);
                for (int y = 0; y < 720; y++) for (int x = 0; x < 1200; x++) {
                    int offset = ((719 - y) * 1200 + x) * 4;
                    int color = 0xff000000 | (pixels.get(offset) & 255) << 16
                            | (pixels.get(offset + 1) & 255) << 8 | (pixels.get(offset + 2) & 255);
                    image.setRGB(x, y, color);
                }
                ImageIO.write(image, "png", output.toFile());
                System.out.println("PIPELINE_RENDER_SAVED=" + output);
            } finally { MemoryUtil.memFree(pixels); }
        } finally {
            if (initialized) renderer.dispose();
            if (window != 0) GLFW.glfwDestroyWindow(window);
            GLFW.glfwTerminate();
        }
    }
}
