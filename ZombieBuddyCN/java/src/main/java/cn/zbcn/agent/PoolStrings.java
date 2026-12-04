package cn.zbcn.agent;

import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * Class-file constant-pool helper. Java's string-concat (invokedynamic) and
 * constant-value references share the same {@code CONSTANT_Utf8} entries that
 * LDC instructions use, so replacing exact-match Utf8 values covers every
 * display string in a class regardless of how javac emitted it. The pool is
 * rebuilt in place; all references are by index, so the remainder of the class
 * file is copied verbatim.
 */
public final class PoolStrings {

    private PoolStrings() {}

    public static Set<String> collect(byte[] classBytes) {
        Set<String> out = new HashSet<>();
        try {
            for (String s : utf8Entries(classBytes)) {
                out.add(s);
            }
        } catch (Throwable ignored) {
            // diagnostics helper: never throw
        }
        return out;
    }

    public static boolean hasAnyKey(byte[] classBytes, Map<String, String> map) {
        try {
            for (String s : utf8Entries(classBytes)) {
                if (containsAnyKey(s, map)) {
                    return true;
                }
            }
        } catch (Throwable ignored) {
            // conservative: assume not localized
        }
        return false;
    }

    /**
     * Replaces exact-match Utf8 constants with their Chinese counterparts.
     *
     * @return rewritten bytes, or {@code null} when nothing matched.
     */
    public static byte[] rewrite(byte[] classBytes, Map<String, String> map) {
        if (classBytes == null || classBytes.length < 10 || map.isEmpty()) {
            return null;
        }
        if (classBytes[0] != (byte) 0xCA
                || classBytes[1] != (byte) 0xFE
                || classBytes[2] != (byte) 0xBA
                || classBytes[3] != (byte) 0xBE) {
            return null;
        }
        int count = ((classBytes[8] & 0xFF) << 8) | (classBytes[9] & 0xFF);
        if (count < 1) {
            return null;
        }
        int pos = 10;
        List<Integer> tags = new ArrayList<>();
        List<byte[]> payloads = new ArrayList<>();
        boolean changed = false;
        int slots = 0;
        try {
            while (slots < count - 1) {
                int tag = classBytes[pos++] & 0xFF;
                tags.add(tag);
                if (tag == 1) {
                    int len = ((classBytes[pos] & 0xFF) << 8) | (classBytes[pos + 1] & 0xFF);
                    pos += 2;
                    byte[] raw = java.util.Arrays.copyOfRange(classBytes, pos, pos + len);
                    pos += len;
                    String key = new String(raw, StandardCharsets.UTF_8);
                    String zh = map.get(key);
                    if (zh != null && !zh.equals(key)) {
                        raw = zh.getBytes(StandardCharsets.UTF_8);
                        changed = true;
                    } else if (isConcatRecipe(key)) {
                        String replaced = replaceRecipeFragments(key, map);
                        if (!replaced.equals(key)) {
                            raw = replaced.getBytes(StandardCharsets.UTF_8);
                            changed = true;
                        }
                    }
                    payloads.add(raw);
                    slots++;
                } else if (tag == 3 || tag == 4) {
                    payloads.add(java.util.Arrays.copyOfRange(classBytes, pos, pos + 4));
                    pos += 4;
                    slots++;
                } else if (tag == 5 || tag == 6) {
                    payloads.add(java.util.Arrays.copyOfRange(classBytes, pos, pos + 8));
                    pos += 8;
                    slots += 2;
                } else if (tag == 7 || tag == 8 || tag == 16 || tag == 19 || tag == 20) {
                    payloads.add(java.util.Arrays.copyOfRange(classBytes, pos, pos + 2));
                    pos += 2;
                    slots++;
                } else if (tag == 15) {
                    payloads.add(java.util.Arrays.copyOfRange(classBytes, pos, pos + 3));
                    pos += 3;
                    slots++;
                } else if (tag == 9 || tag == 10 || tag == 11 || tag == 12 || tag == 17 || tag == 18) {
                    payloads.add(java.util.Arrays.copyOfRange(classBytes, pos, pos + 4));
                    pos += 4;
                    slots++;
                } else {
                    return null;
                }
            }
        } catch (RuntimeException e) {
            return null;
        }
        if (!changed) {
            return null;
        }

        java.io.ByteArrayOutputStream out = new java.io.ByteArrayOutputStream(classBytes.length + 64);
        out.writeBytes(java.util.Arrays.copyOfRange(classBytes, 0, 10));
        for (int i = 0; i < tags.size(); i++) {
            int tag = tags.get(i);
            byte[] payload = payloads.get(i);
            out.write(tag);
            if (tag == 1) {
                out.write((payload.length >>> 8) & 0xFF);
                out.write(payload.length & 0xFF);
                out.writeBytes(payload);
            } else {
                out.writeBytes(payload);
            }
        }
        out.writeBytes(java.util.Arrays.copyOfRange(classBytes, pos, classBytes.length));
        return out.toByteArray();
    }

    private static List<String> utf8Entries(byte[] classBytes) throws Exception {
        List<String> out = new ArrayList<>();
        if (classBytes == null || classBytes.length < 10) {
            return out;
        }
        int count = ((classBytes[8] & 0xFF) << 8) | (classBytes[9] & 0xFF);
        int pos = 10;
        int slots = 0;
        while (slots < count - 1) {
            int tag = classBytes[pos++] & 0xFF;
            if (tag == 1) {
                int len = ((classBytes[pos] & 0xFF) << 8) | (classBytes[pos + 1] & 0xFF);
                pos += 2;
                out.add(new String(classBytes, pos, len, StandardCharsets.UTF_8));
                pos += len;
                slots++;
            } else if (tag == 3 || tag == 4) {
                pos += 4;
                slots++;
            } else if (tag == 5 || tag == 6) {
                pos += 8;
                slots += 2;
            } else if (tag == 7 || tag == 8 || tag == 16 || tag == 19 || tag == 20) {
                pos += 2;
                slots++;
            } else if (tag == 15) {
                pos += 3;
                slots++;
            } else if (tag == 9 || tag == 10 || tag == 11 || tag == 12 || tag == 17 || tag == 18) {
                pos += 4;
                slots++;
            } else {
                throw new IllegalStateException("unknown pool tag " + tag);
            }
        }
        return out;
    }

    /** True when any mapped key is present (exact, or inside a concat recipe). */
    private static boolean containsAnyKey(String s, Map<String, String> map) {
        if (map.containsKey(s)) {
            return true;
        }
        if (!isConcatRecipe(s)) {
            return false;
        }
        for (String k : map.keySet()) {
            if (s.contains(k)) {
                return true;
            }
        }
        return false;
    }

    private static boolean isConcatRecipe(String s) {
        for (int i = 0; i < s.length(); i++) {
            char c = s.charAt(i);
            if (c >= 1 && c <= 6) {
                return true;
            }
        }
        return false;
    }

    private static String replaceRecipeFragments(String recipe, Map<String, String> map) {
        String out = recipe;
        for (Map.Entry<String, String> e : map.entrySet()) {
            if (!e.getKey().isEmpty()) {
                out = out.replace(e.getKey(), e.getValue());
            }
        }
        return out;
    }
}
