package cn.zbcn.tests;

import java.lang.reflect.Method;
import java.nio.file.Path;
import java.util.Map;

import cn.zbcn.agent.CnFonts;
import cn.zbcn.agent.ClassPatcher;
import cn.zbcn.agent.CodePatcher;
import imgui.ImFont;
import imgui.ImFontAtlas;
import imgui.ImFontConfig;
import imgui.ImGui;
import imgui.ImGuiIO;

import static cn.zbcn.tests.Tests.check;

/** Builds a real imgui-native atlas and verifies the merged CJK glyphs. */
public final class CnFontsNativeTest {

    private CnFontsNativeTest() {}

    public static void main(String[] args) throws Exception {
        if (args.length >= 2 && "--transformed-only".equals(args[0])) {
            testTransformedRealFrontend(Path.of(args[1]));
            System.out.println("CnFontsNativeTest: " + Tests.assertions + " assertions");
            return;
        }
        testDirectInstall();
        testTransformedRealFrontend(Path.of(args[1]));
        System.out.println("CnFontsNativeTest: " + Tests.assertions + " assertions");
    }

    private static void testDirectInstall() {
        ImGui.createContext();
        try {
            ImFontAtlas atlas = ImGui.getIO().getFonts();
            ImFontConfig defaultConfig = new ImFontConfig();
            ImFont baseFont;
            try {
                defaultConfig.setSizePixels(16.0f);
                baseFont = atlas.addFontDefault(defaultConfig);
                CnFonts.install(defaultConfig);
                check(atlas.isBuilt(), "direct install eagerly builds the CJK atlas");
            } finally {
                defaultConfig.destroy();
            }

            // The real approval frontend builds the atlas only after the
            // configure-style method and its temporary ImFontConfig return.
            System.gc();
            byte[][] pressure = new byte[32][];
            for (int i = 0; i < pressure.length; i++) {
                pressure[i] = new byte[64 * 1024];
            }

            assertCjkAtlas(atlas, baseFont, "direct install");
        } finally {
            ImGui.destroyContext();
        }
    }

    private static void testTransformedRealFrontend(Path zombieBuddyJar) throws Exception {
        String mainName = "me.zed_0xff.zombie_buddy.frontend.ImguiApprovalMain";
        String frontendName = "me.zed_0xff.zombie_buddy.frontend.ImguiModApprovalFrontend";
        byte[] originalMain = Tests.classBytesFromJar(zombieBuddyJar, mainName);
        byte[] transformedMain = ClassPatcher.patch(originalMain, mainName);
        check(transformedMain != null, "real ImguiApprovalMain transformed");
        check(CodePatcher.callOwners(transformedMain).contains("cn/zbcn/agent/CnFonts.install"),
                "real ImguiApprovalMain contains CnFonts.install hook");

        Map<String, byte[]> classes = Map.of(
                mainName, transformedMain,
                frontendName, Tests.classBytesFromJar(zombieBuddyJar, frontendName));
        ClassLoader loader = new MultiClassLoader(classes);
        Class<?> transformedClass = Class.forName(mainName, true, loader);
        Method configure = transformedClass.getDeclaredMethod("configureImguiStyle");
        configure.setAccessible(true);

        ImGui.createContext();
        try {
            configure.invoke(null);
            ImFontAtlas atlas = ImGui.getIO().getFonts();
            check(atlas.isBuilt(), "transformed real frontend eagerly builds the CJK atlas");
            assertCjkAtlas(atlas, null, "transformed real frontend");
        } finally {
            ImGui.destroyContext();
        }
    }

    private static void assertCjkAtlas(ImFontAtlas atlas, ImFont expectedFont, String label) {
        System.gc();
        check(atlas.isBuilt() || atlas.build(), label + ": imgui native atlas builds");
        if (expectedFont != null) {
            check(expectedFont.isLoaded(), label + ": merged base font is loaded");
        }

        ImGuiIO io = ImGui.getIO();
        io.setDisplaySize(1024.0f, 768.0f);
        io.setDeltaTime(1.0f / 60.0f);
        atlas.setTexID(1);
        ImGui.newFrame();
        try {
            ImFont activeFont = ImGui.getFont();
            for (char glyph : "模组审批信任作者取消确定预加载".toCharArray()) {
                check(activeFont.findGlyphNoFallback(glyph).isValidPtr(),
                        label + ": active glyph U+" + Integer.toHexString(glyph).toUpperCase());
            }
        } finally {
            ImGui.endFrame();
        }
    }

    private static final class MultiClassLoader extends ClassLoader {
        private final Map<String, byte[]> definitions;

        private MultiClassLoader(Map<String, byte[]> definitions) {
            super(CnFontsNativeTest.class.getClassLoader());
            this.definitions = definitions;
        }

        @Override
        protected Class<?> loadClass(String name, boolean resolve) throws ClassNotFoundException {
            synchronized (getClassLoadingLock(name)) {
                Class<?> loaded = findLoadedClass(name);
                if (loaded == null && definitions.containsKey(name)) {
                    byte[] bytes = definitions.get(name);
                    loaded = defineClass(name, bytes, 0, bytes.length);
                }
                if (loaded == null) {
                    loaded = super.loadClass(name, false);
                }
                if (resolve) {
                    resolveClass(loaded);
                }
                return loaded;
            }
        }
    }
}
