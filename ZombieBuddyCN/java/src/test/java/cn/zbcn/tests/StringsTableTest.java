package cn.zbcn.tests;

import java.nio.file.Files;
import java.nio.file.Path;
import java.util.HashSet;
import java.util.Map;
import java.util.Set;

import cn.zbcn.agent.ClassPatcher;
import cn.zbcn.agent.LocalizeTransformer;

import static cn.zbcn.tests.Tests.check;

/**
 * Validates the translation table against the real ZombieBuddy classes:
 * every EN key must exist as an LDC constant in the corresponding class, every
 * ZH value must be non-empty and different, and the patch must remove all keys.
 */
public final class StringsTableTest {

    private StringsTableTest() {}

    public static void main(String[] args) throws Exception {
        String projectRoot = args[0];
        Path zbJar = Path.of(args[1]);
        Map<String, Object> root = Tests.jsonObject(
                Files.readString(Path.of(projectRoot, "translations/zh_cn.json")));
        @SuppressWarnings("unchecked")
        Map<String, Object> classes = (Map<String, Object>) root.get("classes");

        check(classes.size() == LocalizeTransformer.TARGET_CLASSES.size(),
                "table covers exactly the transformer allowlist");

        for (String className : classes.keySet()) {
            check(LocalizeTransformer.TARGET_CLASSES.contains(className),
                    "table class is in the allowlist: " + className);
            @SuppressWarnings("unchecked")
            Map<String, Object> map = (Map<String, Object>) classes.get(className);
            byte[] bytes = Tests.classBytesFromJar(zbJar, className);
            Set<String> ldc = ClassPatcher.collectStrings(bytes);
            check(!ldc.isEmpty(), "class has string constants: " + className);
            for (String en : map.keySet()) {
                String zh = (String) map.get(en);
                check(zh != null && !zh.isBlank(), "zh value non-empty: " + className + " / " + en);
                check(!zh.equals(en), "zh differs from en: " + className + " / " + en);
                check(containsString(ldc, en), "EN key exists in " + className + ": " + show(en));
            }
            byte[] patched = ClassPatcher.patch(bytes, className);
            check(patched != null || map.size() == 0,
                    "patch produced output for " + className);
            if (patched != null) {
                Set<String> after = ClassPatcher.collectStrings(patched);
                for (String en : map.keySet()) {
                    check(!containsString(after, en), "EN key removed after patch: " + className + " / " + show(en));
                }
                if (!map.isEmpty()) {
                    check(ClassPatcher.isAlreadyLocalized(patched, className),
                            "patched class detected as localized (idempotent): " + className);
                }
            }
        }
        System.out.println("StringsTableTest: " + Tests.assertions + " assertions");
    }

    private static boolean containsString(Set<String> poolStrings, String needle) {
        if (poolStrings.contains(needle)) {
            return true;
        }
        for (String s : poolStrings) {
            boolean recipe = false;
            for (int i = 0; i < s.length(); i++) {
                char c = s.charAt(i);
                if (c >= 1 && c <= 6) {
                    recipe = true;
                    break;
                }
            }
            if (recipe && s.contains(needle)) {
                return true;
            }
        }
        return false;
    }

    private static String show(String s) {
        return s.length() > 60 ? s.substring(0, 57) + "..." : s;
    }
}
