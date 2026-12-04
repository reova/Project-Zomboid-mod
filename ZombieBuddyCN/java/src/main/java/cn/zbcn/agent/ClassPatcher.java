package cn.zbcn.agent;

import java.util.Map;
import java.util.Set;

/**
 * Applies the localization patches to a single ZombieBuddy class:
 *
 * <ol>
 *   <li>{@link PoolStrings}: exact-match Utf8 constants are replaced with their
 *       Simplified Chinese counterparts. This covers LDC instructions,
 *       invokedynamic string-concat fragments and constant values alike.</li>
 *   <li>{@link CodePatcher}: the two stack-neutral hooks (Swing subprocess
 *       agent attachment, ImGui CJK font merge).</li>
 * </ol>
 *
 * Only display text and the two cosmetic/plumbing hooks are changed; security
 * and approval logic is untouched. Any failure degrades to the original bytes.
 */
public final class ClassPatcher {

    private ClassPatcher() {}

    /** Returns all string constants of a class (constant pool Utf8 entries). */
    public static Set<String> collectStrings(byte[] classBytes) {
        return PoolStrings.collect(classBytes);
    }

    /** True when none of the mapped EN strings remain in the class. */
    public static boolean isAlreadyLocalized(byte[] classBytes, String className) {
        Map<String, String> map = Strings.forClass(className);
        if (map.isEmpty()) {
            // Hook-only classes cannot be detected by string presence.
            return false;
        }
        return !PoolStrings.hasAnyKey(classBytes, map);
    }

    public static byte[] patch(byte[] classBytes, String className) {
        if (classBytes == null) {
            return null;
        }
        Map<String, String> map = Strings.forClass(className);
        byte[] poolRewritten = PoolStrings.rewrite(classBytes, map);
        byte[] source = poolRewritten != null ? poolRewritten : classBytes;
        byte[] codePatched = CodePatcher.patch(source);
        if (codePatched != null) {
            return codePatched;
        }
        return poolRewritten;
    }
}
