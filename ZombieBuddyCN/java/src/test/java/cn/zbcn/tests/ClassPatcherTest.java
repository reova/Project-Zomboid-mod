package cn.zbcn.tests;

import java.lang.reflect.Method;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

import cn.zbcn.agent.ClassPatcher;
import cn.zbcn.agent.CodePatcher;
import cn.zbcn.agent.LocalizeTransformer;

import static cn.zbcn.tests.Tests.check;

/**
 * Patches the real ZombieBuddy classes and verifies structure, then loads and
 * runs transformed fixtures (real verifier, no game process needed).
 */
public final class ClassPatcherTest {

    private ClassPatcherTest() {}

    public static void main(String[] args) throws Exception {
        Path zbJar = Path.of(args[1]);

        for (String className : LocalizeTransformer.TARGET_CLASSES) {
            byte[] bytes = Tests.classBytesFromJar(zbJar, className);
            byte[] patched = ClassPatcher.patch(bytes, className);
            boolean mustPatch = !cn.zbcn.agent.Strings.forClass(className).isEmpty()
                    || className.equals("me.zed_0xff.zombie_buddy.frontend.SwingModApprovalFrontend")
                    || className.equals("me.zed_0xff.zombie_buddy.frontend.ImguiModApprovalFrontend$OwnedImguiContext")
                    || className.equals("me.zed_0xff.zombie_buddy.frontend.ImguiApprovalMain");
            check(!mustPatch || patched != null, "patch non-null: " + className);
            if (patched != null) {
                check(CodePatcher.methodNames(patched).equals(CodePatcher.methodNames(bytes)),
                        "method table parses after patch: " + className);
            }
        }

        testChildProcessFixture();
        testWatermarkFixture();
        testSwingFixture();
        testImguiStructure();
        System.out.println("ClassPatcherTest: " + Tests.assertions + " assertions");
    }

    private static final class TransformLoader extends ClassLoader {
        private final String name;
        private final byte[] bytes;

        TransformLoader(String name, byte[] bytes) {
            super(ClassLoader.getSystemClassLoader());
            this.name = name;
            this.bytes = bytes;
        }

        @Override
        protected Class<?> loadClass(String cn, boolean resolve) throws ClassNotFoundException {
            if (cn.equals(name)) {
                Class<?> c = findLoadedClass(cn);
                if (c == null) {
                    c = defineClass(cn, bytes, 0, bytes.length);
                }
                if (resolve) {
                    resolveClass(c);
                }
                return c;
            }
            return super.loadClass(cn, resolve);
        }
    }

    private static Object loadTransformed(String fixtureName, byte[] transformed) throws Exception {
        TransformLoader loader = new TransformLoader(fixtureName, transformed);
        return Class.forName(fixtureName, true, loader);
    }

    private static void testChildProcessFixture() throws Exception {
        String fixture = "cn.zbcn.tests.fixtures.ChildProcessFixture";
        byte[] src = fixtureBytes(fixture);
        byte[] transformed = ClassPatcher.patch(src,
                "me.zed_0xff.zombie_buddy.frontend.SwingModApprovalFrontend");
        check(transformed != null, "fixture transformed");
        Class<?> cls = (Class<?>) loadTransformed(fixture, transformed);
        Method m = cls.getMethod("buildCommand");
        Path fakeJar = Files.createTempFile("zbcn-test-", ".jar");
        System.setProperty(cn.zbcn.agent.EarlyLocalizer.JAR_PROP,
                fakeJar.toAbsolutePath().toString());
        try {
            @SuppressWarnings("unchecked")
            List<String> cmd = (List<String>) m.invoke(null);
            check(cmd != null && cmd.size() == 8, "command gained exactly one argument");
            check(cmd.get(1).equals("-javaagent:" + fakeJar.toAbsolutePath()),
                    "agent argument injected at index 1: " + cmd);
            check(cmd.contains("-Djava.awt.headless=false"), "headless flag preserved");
            check(cmd.contains("-cp"), "classpath flag preserved");
            check(cmd.contains("me.zed_0xff.zombie_buddy.frontend.SwingApprovalMain"),
                    "main class preserved");
        } finally {
            System.clearProperty(cn.zbcn.agent.EarlyLocalizer.JAR_PROP);
        }
    }

    private static void testWatermarkFixture() throws Exception {
        String fixture = "cn.zbcn.tests.fixtures.WatermarkFixture";
        byte[] src = fixtureBytes(fixture);
        byte[] transformed = ClassPatcher.patch(src, "me.zed_0xff.zombie_buddy.Watermark");
        check(transformed != null, "watermark fixture transformed");
        Class<?> cls = (Class<?>) loadTransformed(fixture, transformed);
        check(invoke(cls, "base", "1.2.3").equals("ZombieBuddy v1.2.3 已加载"), "base localized");
        check(invoke(cls, "newVersion", "1.2.4").equals("（检测到新版本 1.2.4 已安装，请重启游戏）"),
                "new-version notice localized");
        check(invoke(cls, "activeJavaMods", 0).equals("0 个活跃 Java 模组"), "zero count localized");
        check(invoke(cls, "activeJavaMods", 3).equals("3 个活跃 Java 模组"), "count localized");
        check(invoke(cls, "preloadSuffix", "FooMod").equals("FooMod（预加载）"), "preload suffix localized");
    }

    private static void testSwingFixture() throws Exception {
        String fixture = "cn.zbcn.tests.fixtures.SwingFixture";
        byte[] src = fixtureBytes(fixture);
        byte[] transformed = ClassPatcher.patch(src,
                "me.zed_0xff.zombie_buddy.frontend.SwingApprovalMain");
        check(transformed != null, "swing fixture transformed");
        Class<?> cls = (Class<?>) loadTransformed(fixture, transformed);
        check(invoke(cls, "header", "Mod").equals("Mod|作者|更新时间|允许"), "headers localized");
        check(invoke(cls, "yesNo", true).equals("是"), "yes localized");
        check(invoke(cls, "yesNo", false).equals("否"), "no localized");
        check(invoke(cls, "unknown").equals("？"), "question mark localized");
        check(invoke(cls, "unsigned").equals("<html><i>（未签名）</i></html>"), "unsigned localized");
        check(invoke(cls, "intro").equals("<html>请为每个模组选择<b>是</b>（加载 JAR）或<b>否</b>（阻止）。</html>"),
                "intro localized");
        check(((String) invoke(cls, "trustNotice")).contains("“信任作者”"), "trust notice localized");
        check(invoke(cls, "buttons", "OK").equals("OK|取消"), "buttons localized (runtime arg stays, label localized)");
    }

    private static void testImguiStructure() throws Exception {
        String fixture = "cn.zbcn.tests.fixtures.ImGuiStyleFixture";
        byte[] src = fixtureBytes(fixture);
        byte[] transformed = ClassPatcher.patch(src,
                "me.zed_0xff.zombie_buddy.frontend.ImguiModApprovalFrontend$OwnedImguiContext");
        check(transformed != null, "imgui style fixture transformed");
        List<String> calls = CodePatcher.callOwners(transformed);
        check(containsCall(calls, "imgui/ImFontConfig.destroy"),
                "original font config destroy kept");
        check(containsCall(calls, "imgui/ImGui.styleColorsDark"),
                "original styleColorsDark call kept");
        check(containsCall(calls, "cn/zbcn/agent/CnFonts.install"),
                "font install hook injected");
        int idxInstall = indexOfCall(calls, "cn/zbcn/agent/CnFonts.install");
        int idxDestroy = indexOfCall(calls, "imgui/ImFontConfig.destroy");
        check(idxInstall >= 0 && idxDestroy >= 0 && idxInstall < idxDestroy,
                "hook precedes font config destroy (default font already added)");
        // The class defines cleanly (no ClassFormatError / verify-at-load issues).
        Class<?> cls = (Class<?>) loadTransformed(fixture, transformed);
        check(cls.getDeclaredMethod("configureStyle", float.class) != null, "method still present");
    }

    private static byte[] fixtureBytes(String fixture) throws Exception {
        return Tests.classBytesFromDir(Path.of(Tests.class.getProtectionDomain()
                .getCodeSource().getLocation().toURI()), fixture);
    }

    private static boolean containsCall(List<String> calls, String call) {
        return indexOfCall(calls, call) >= 0;
    }

    private static int indexOfCall(List<String> calls, String call) {
        for (int i = 0; i < calls.size(); i++) {
            if (calls.get(i).equals(call)) {
                return i;
            }
        }
        return -1;
    }

    private static Object invoke(Class<?> cls, String name, Object... args) throws Exception {
        Class<?>[] types = new Class<?>[args.length];
        for (int i = 0; i < args.length; i++) {
            Object a = args[i];
            types[i] = a instanceof Integer ? int.class
                    : a instanceof Boolean ? boolean.class
                    : a instanceof Byte ? byte.class
                    : a instanceof Short ? short.class
                    : a instanceof Long ? long.class
                    : a instanceof Float ? float.class
                    : a instanceof Double ? double.class
                    : a instanceof Character ? char.class
                    : a.getClass();
        }
        return cls.getMethod(name, types).invoke(null, args);
    }
}
