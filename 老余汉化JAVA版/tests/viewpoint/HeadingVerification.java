package laoyu.viewpoint;

import java.util.*;
import java.util.jar.JarFile;
import laoyu.viewpoint.asm.*;
import zombie.core.*;

/** Screenshot regressions against the packaged runtime with PZO absent. */
public final class HeadingVerification {
    public static void main(String[] args) throws Exception {
        for (String name : List.of("pzopt/Config.class", "pzopt/Overlay.class"))
            if (ClassLoader.getSystemResource(name) != null) throw new AssertionError("PZO present: " + name);
        zombie.ZomboidFileSystem.instance.init();
        Languages.instance.init();
        Translator.setLanguage(Languages.instance.getByName("CN"));
        for (String text : List.of("Graphics mode", "Vanilla", "Modern", "Custom", "Off", "Native",
                "High", "Extreme", "On", "Medium", "Discard", "No changes held"))
            if (UiText.text(text).equals(text)) throw new AssertionError("Untranslated screenshot text: " + text);
        Map<String,String> headings = Map.of("Options", "选项", "Advanced", "高级",
                "Quality", "质量", "Estimated load", "预计负载");
        for (var entry : headings.entrySet())
            equal(entry.getValue(), UiText.text(entry.getKey()).toUpperCase(Locale.ROOT));
        for (String title : List.of("Options", "Advanced"))
            equal(headings.get(title) + "  /  ", UiText.text(title + "  /  "));
        // Translating stored page names or graphics values would break matching.
        String[] values = {"Vanilla", "Modern"};
        UiText.values(values);
        equal("Modern", values[1]);
        try (JarFile jar = new JarFile(args[0])) {
            String name = "viewpoint/platform/Widgets";
            byte[] original = jar.getInputStream(jar.getJarEntry(name + ".class")).readAllBytes();
            byte[] patched = new DisplayTransformer().transform(null, name, null, null, original);
            if (patched == null) throw new AssertionError("Widgets was not transformed");
            boolean[] beforeUppercase = {false}, foundUppercase = {false};
            new ClassReader(patched).accept(new ClassVisitor(Opcodes.ASM9) {
                @Override public MethodVisitor visitMethod(int access, String method, String desc, String sig, String[] errors) {
                    if (!method.equals("caption") || !desc.equals("(Ljava/lang/String;)V")) return null;
                    return new MethodVisitor(Opcodes.ASM9) {
                        @Override public void visitMethodInsn(int op, String owner, String called, String descriptor, boolean itf) {
                            if (owner.equals("laoyu/viewpoint/UiText") && called.equals("text") && !foundUppercase[0])
                                beforeUppercase[0] = true;
                            if (owner.equals("java/lang/String") && called.equals("toUpperCase")) {
                                foundUppercase[0] = true;
                                if (!beforeUppercase[0]) throw new AssertionError("Caption translation occurs after uppercasing");
                            }
                        }
                    };
                }
            }, 0);
            if (!foundUppercase[0]) throw new AssertionError("Upstream caption path changed");
            Class.forName("viewpoint.platform.Widgets", false, HeadingVerification.class.getClassLoader()).getDeclaredMethods();
        }
        Translator.setLanguage(Languages.instance.getByName("EN"));
        for (String title : headings.keySet()) equal(title, UiText.text(title));
        equal("Options  /  ", UiText.text("Options  /  "));
        equal("Advanced  /  ", UiText.text("Advanced  /  "));
        System.out.println("PASS_VP_HEADINGS_BREADCRUMBS_SCREENSHOT_TEXT_AND_EN_WITHOUT_PZO");
    }

    private static void equal(String expected, String actual) {
        if (!expected.equals(actual)) throw new AssertionError(expected + " != " + actual);
    }
}
