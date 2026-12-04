package cn.zbcn.tests;

import java.lang.reflect.Field;
import java.lang.reflect.Method;
import java.nio.file.Path;
import java.util.Map;

import imgui.ImFontConfig;
import imgui.ImGui;

/** Standalone probe: the parent classpath must contain no localization classes or font. */
public final class PipelineFontProbe {
    private PipelineFontProbe() {}

    public static void main(String[] args) throws Exception {
        Path jarPath = Path.of(args[0]).toAbsolutePath().normalize();
        Class<?> pipeline = Class.forName("me.zed_0xff.zombie_buddy.transformers.Pipeline");
        Object transformed = pipeline.getMethod("transformPatchJar", Path.class, String.class)
                .invoke(null, jarPath, "cn.zbcn");
        Class<?> injector = Class.forName("me.zed_0xff.zombie_buddy.ModJarInjector");
        Method inject = injector.getDeclaredMethod("inject", transformed.getClass());
        inject.setAccessible(true);
        ClassLoader modLoader = (ClassLoader) inject.invoke(null, transformed);

        Class<?> frameworkLoader = Class.forName("me.zed_0xff.zombie_buddy.Loader");
        register(frameworkLoader, "g_mod_loaders", jarPath, modLoader);
        register(frameworkLoader, "g_transformed_jars", jarPath, transformed);
        Class<?> fonts = Class.forName("cn.zbcn.agent.CnFonts", true, modLoader);
        if (fonts.getClassLoader() != modLoader) {
            throw new AssertionError("localization escaped the actual ZombieBuddy mod loader");
        }
        if (fonts.getResource("/fonts/NotoSansSC-subset.ttf") != null) {
            throw new AssertionError("probe must reproduce the resource-invisible 3.0 loader");
        }
        System.out.println("PIPELINE_RESOURCE_INVISIBLE");

        for (int i = 0; i < 2; i++) {
            ImGui.createContext();
            try {
                ImFontConfig config = new ImFontConfig();
                try {
                    config.setSizePixels(13.0f);
                    ImGui.getIO().getFonts().addFontDefault(config);
                    fonts.getMethod("install", ImFontConfig.class).invoke(null, config);
                } finally {
                    config.destroy();
                }
                if (!ImGui.getIO().getFonts().isBuilt()) {
                    throw new AssertionError("pipeline font did not build");
                }
                ImGui.getIO().setDisplaySize(1024, 768);
                ImGui.getIO().setDeltaTime(1.0f / 60);
                ImGui.getIO().getFonts().setTexID(1);
                ImGui.newFrame();
                try {
                    for (char c : "模组审批允许取消确定老余预加载".toCharArray()) {
                        if (!ImGui.getFont().findGlyphNoFallback(c).isValidPtr()) {
                            throw new AssertionError("pipeline active font missing U+" + Integer.toHexString(c));
                        }
                    }
                } finally {
                    ImGui.endFrame();
                }
                if (i == 1 && args.length >= 3) {
                    PipelineDialogRender.save(modLoader, Path.of(args[2]), Path.of(args[1]));
                }
            } finally {
                ImGui.destroyContext();
            }
        }
        Class<?> resources = Class.forName("cn.zbcn.agent.ModResources", true, modLoader);
        String source = (String) resources.getMethod("sourceJar").invoke(null);
        if (!jarPath.equals(Path.of(source))) {
            throw new AssertionError("original mod JAR path unavailable for Swing child");
        }
        System.out.println("PIPELINE_FONT_OK");
    }

    @SuppressWarnings("unchecked")
    private static void register(Class<?> owner, String name, Path path, Object value) throws Exception {
        Field field = owner.getDeclaredField(name);
        field.setAccessible(true);
        ((Map<Object, Object>) field.get(null)).put(path, value);
    }
}
