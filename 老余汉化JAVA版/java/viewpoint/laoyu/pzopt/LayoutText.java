package laoyu.pzopt;

import java.util.*;
import se.krka.kahlua.vm.*;
import zombie.Lua.LuaManager;

/** PZ's local display helpers translate before clipping and wrapping. */
public final class LayoutText {
    private static final JavaFunction HOOK = LayoutText::hook;
    private static final JavaFunction LAYOUT = LayoutText::layout;
    private static final Set<LuaClosure> WRAPPERS = Collections.newSetFromMap(new WeakHashMap<>());

    public static void install() { register(LuaManager.env); }

    public static void register(KahluaTable env) {
        if (env == null) return;
        env.rawset("LaoYuPzoptHookLayout", HOOK);
        env.rawset("LaoYuPzoptLayoutText", LAYOUT);
        laoyu.viewpoint.AddonText.register(env);
    }

    private static String kind(LuaClosure closure) {
        var p = closure.prototype;
        Set<Object> constants = p.constants == null ? Set.of() : new HashSet<>(Arrays.asList(p.constants));
        if ("clipText".equals(p.name) && p.numParams == 3
                && constants.contains("...") && constants.contains("sub")) return "clip";
        if ("wrapLines".equals(p.name) && p.numParams == 3
                && constants.contains("%S+") && constants.contains("insert")) return "wrap";
        // The main-menu screen's own helper takes (text, font, width).
        if ("wrap".equals(p.name) && p.numParams == 3
                && constants.contains("%S+") && constants.contains("insert")) return "wrapText";
        if ("firstSentence".equals(p.name) && p.numParams == 1
                && constants.contains("%. ") && constants.contains("sub")) return "first";
        return null;
    }

    private static int hook(LuaCallFrame frame, int count) {
        Object root = count > 0 ? frame.get(0) : null;
        Object factory = count > 1 ? frame.get(1) : null;
        if (!(factory instanceof LuaClosure)) return frame.push(0d);
        Set<Object> visited = Collections.newSetFromMap(new IdentityHashMap<>());
        Map<LuaClosure, Object> replacements = new IdentityHashMap<>();
        Deque<Object> pending = new ArrayDeque<>();
        if (root != null) pending.push(root);
        int changed = 0;
        while (!pending.isEmpty() && visited.size() < 4096) {
            Object value = pending.pop();
            if (!visited.add(value)) continue;
            if (value instanceof LuaClosure closure) {
                if (WRAPPERS.contains(closure)) continue;
                for (UpValue upvalue : closure.upvalues) {
                    if (upvalue == null) continue;
                    Object child = upvalue.getValue();
                    if (child instanceof LuaClosure helper) {
                        String mode = kind(helper);
                        if (mode != null) {
                            Object replacement = replacements.get(helper);
                            if (replacement == null) {
                                replacement = frame.getThread().call(factory, mode, helper, null);
                                if (!(replacement instanceof LuaClosure)) continue;
                                replacements.put(helper, replacement);
                                WRAPPERS.add((LuaClosure)replacement);
                            }
                            upvalue.setValue(replacement);
                            changed++;
                        } else pending.push(helper);
                    } else if (child instanceof KahluaTable) pending.push(child);
                }
            } else if (value instanceof KahluaTable table) {
                // Captured pageBuild/layoutPage tables hold their helpers directly.
                KahluaTableIterator it = table.iterator();
                while (it.advance()) if (it.getValue() instanceof LuaClosure) pending.push(it.getValue());
            }
        }
        return frame.push((double)changed);
    }

    private static double width(LuaCallFrame frame, Object measure, String text) {
        Object result = frame.getThread().call(measure, text, null, null);
        return result instanceof Number number ? number.doubleValue() : Double.POSITIVE_INFINITY;
    }

    private static String clip(LuaCallFrame frame, String text, double limit, Object measure) {
        if (width(frame, measure, text) <= limit) return text;
        String suffix = "...";
        if (width(frame, measure, suffix) > limit) return "";
        int count = text.codePointCount(0, text.length()), lo = 0, hi = count;
        while (lo < hi) {
            int mid = (lo + hi + 1) >>> 1;
            int end = text.offsetByCodePoints(0, mid);
            if (width(frame, measure, text.substring(0, end) + suffix) <= limit) lo = mid;
            else hi = mid - 1;
        }
        return text.substring(0, text.offsetByCodePoints(0, lo)) + suffix;
    }

    private static int layout(LuaCallFrame frame, int count) {
        if (count < 2 || !(frame.get(0) instanceof String mode) || !(frame.get(1) instanceof String text))
            return frame.push("");
        if (mode.equals("first")) {
            int end = text.length();
            for (String stop : new String[]{"。", "！", "？", ". "}) {
                int index = text.indexOf(stop);
                if (index >= 0) end = Math.min(end, index + (stop.equals(". ") ? 1 : stop.length()));
            }
            return frame.push(text.substring(0, end));
        }
        double limit = count > 2 && frame.get(2) instanceof Number number ? number.doubleValue() : 0;
        Object measure = count > 3 ? frame.get(3) : null;
        if (mode.equals("clip")) return frame.push(clip(frame, text, limit, measure));
        if (!mode.equals("wrap")) return frame.push(text);
        KahluaTable lines = frame.getPlatform().newTable();
        int line = 1;
        for (String paragraph : text.split("\\n", -1)) {
            String remaining = paragraph.strip();
            if (remaining.isEmpty()) { lines.rawset((double)line++, ""); continue; }
            while (!remaining.isEmpty()) {
                if (width(frame, measure, remaining) <= limit) { lines.rawset((double)line++, remaining); break; }
                int cpCount = remaining.codePointCount(0, remaining.length()), lo = 1, hi = cpCount;
                while (lo < hi) {
                    int mid = (lo + hi + 1) >>> 1;
                    if (width(frame, measure, remaining.substring(0, remaining.offsetByCodePoints(0, mid))) <= limit) lo = mid;
                    else hi = mid - 1;
                }
                int end = remaining.offsetByCodePoints(0, lo);
                int space = remaining.lastIndexOf(' ', end - 1);
                if (space > 0) end = space;
                lines.rawset((double)line++, remaining.substring(0, end).stripTrailing());
                remaining = remaining.substring(end).stripLeading();
            }
        }
        return frame.push(lines);
    }
}
