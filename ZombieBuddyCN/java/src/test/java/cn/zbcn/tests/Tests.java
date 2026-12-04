package cn.zbcn.tests;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.jar.JarFile;

public final class Tests {

    public static int assertions = 0;

    private Tests() {}

    public static void check(boolean condition, String message) {
        assertions++;
        if (!condition) {
            throw new AssertionError(message);
        }
    }

    public static byte[] classBytesFromJar(Path jar, String className) throws IOException {
        String entryName = className.replace('.', '/') + ".class";
        try (JarFile jf = new JarFile(jar.toFile())) {
            var entry = jf.getJarEntry(entryName);
            if (entry == null) {
                throw new IOException("entry not found in " + jar + ": " + entryName);
            }
            try (var in = jf.getInputStream(entry)) {
                return in.readAllBytes();
            }
        }
    }

    public static byte[] classBytesFromDir(Path dir, String className) throws IOException {
        return Files.readAllBytes(dir.resolve(className.replace('.', '/') + ".class"));
    }

    public static String readText(Path path) throws IOException {
        return Files.readString(path, java.nio.charset.StandardCharsets.UTF_8);
    }

    /** Minimal JSON parser (objects/arrays/strings/numbers/bools) for test fixtures. */
    public static Object parseJson(String json) {
        return new MiniJson(json).parseValue();
    }

    public static Map<String, Object> jsonObject(String json) {
        @SuppressWarnings("unchecked")
        Map<String, Object> out = (Map<String, Object>) parseJson(json);
        return out;
    }

    private static final class MiniJson {
        private final String s;
        private int p;

        MiniJson(String s) {
            this.s = s;
        }

        Object parseValue() {
            skipWs();
            if (p >= s.length()) {
                throw new IllegalStateException("unexpected end of JSON");
            }
            char c = s.charAt(p);
            if (c == '{') {
                return parseObject();
            }
            if (c == '[') {
                return parseArray();
            }
            if (c == '"') {
                return parseString();
            }
            if (c == 't') {
                expect("true");
                return Boolean.TRUE;
            }
            if (c == 'f') {
                expect("false");
                return Boolean.FALSE;
            }
            if (c == 'n') {
                expect("null");
                return null;
            }
            int start = p;
            while (p < s.length() && "+-0123456789.eE".indexOf(s.charAt(p)) >= 0) {
                p++;
            }
            return Double.parseDouble(s.substring(start, p));
        }

        private Map<String, Object> parseObject() {
            Map<String, Object> out = new LinkedHashMap<>();
            p++; // {
            skipWs();
            if (peek() == '}') {
                p++;
                return out;
            }
            while (true) {
                skipWs();
                String key = parseString();
                skipWs();
                expect(":");
                out.put(key, parseValue());
                skipWs();
                char c = s.charAt(p++);
                if (c == '}') {
                    return out;
                }
                if (c != ',') {
                    throw new IllegalStateException("expected , or } at " + (p - 1));
                }
            }
        }

        private List<Object> parseArray() {
            List<Object> out = new ArrayList<>();
            p++; // [
            skipWs();
            if (peek() == ']') {
                p++;
                return out;
            }
            while (true) {
                out.add(parseValue());
                skipWs();
                char c = s.charAt(p++);
                if (c == ']') {
                    return out;
                }
                if (c != ',') {
                    throw new IllegalStateException("expected , or ] at " + (p - 1));
                }
            }
        }

        private String parseString() {
            if (s.charAt(p) != '"') {
                throw new IllegalStateException("expected string at " + p);
            }
            p++;
            StringBuilder sb = new StringBuilder();
            while (p < s.length()) {
                char c = s.charAt(p++);
                if (c == '"') {
                    return sb.toString();
                }
                if (c == '\\') {
                    char e = s.charAt(p++);
                    switch (e) {
                        case '"': sb.append('"'); break;
                        case '\\': sb.append('\\'); break;
                        case '/': sb.append('/'); break;
                        case 'b': sb.append('\b'); break;
                        case 'f': sb.append('\f'); break;
                        case 'n': sb.append('\n'); break;
                        case 'r': sb.append('\r'); break;
                        case 't': sb.append('\t'); break;
                        case 'u':
                            sb.append((char) Integer.parseInt(s.substring(p, p + 4), 16));
                            p += 4;
                            break;
                        default: throw new IllegalStateException("bad escape \\" + e);
                    }
                } else {
                    sb.append(c);
                }
            }
            throw new IllegalStateException("unterminated string");
        }

        private void skipWs() {
            while (p < s.length() && Character.isWhitespace(s.charAt(p))) {
                p++;
            }
        }

        private char peek() {
            return s.charAt(p);
        }

        private void expect(String token) {
            if (!s.startsWith(token, p)) {
                throw new IllegalStateException("expected " + token + " at " + p);
            }
            p += token.length();
        }
    }
}
