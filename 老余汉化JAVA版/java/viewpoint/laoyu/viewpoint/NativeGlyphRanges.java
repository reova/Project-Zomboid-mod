package laoyu.viewpoint;

import imgui.ImFontConfig;
import java.lang.reflect.Method;
import java.nio.ShortBuffer;
import java.util.*;
import org.lwjgl.system.MemoryUtil;
import org.lwjgl.system.Pointer;

/** Glyph range pointers copied by ImGui must remain stable across atlas rebuilds. */
public final class NativeGlyphRanges {
    private static final Map<Key, ShortBuffer> BUFFERS = new HashMap<>();
    private static final ThreadLocal<Deque<Patch>> PATCHES = ThreadLocal.withInitial(ArrayDeque::new);

    private static final class Layout {
        static final long OFFSET = locate();

        private static long locate() {
            // Detect the field through the binding instead of assuming a C++ ABI offset.
            ImFontConfig probe = new ImFontConfig();
            try {
                int step = Pointer.POINTER_SIZE;
                long[] before = new long[64 / step];
                for (int i = 0; i < before.length; i++)
                    before[i] = MemoryUtil.memGetAddress(probe.ptr + (long)i * step);
                Method setter = ImFontConfig.class.getDeclaredMethod("nSetGlyphRanges", short[].class);
                setter.setAccessible(true);
                setter.invoke(probe, (Object)new short[]{0x20, 0x20, 0});
                long found = -1;
                for (int i = 0; i < before.length; i++) {
                    long offset = (long)i * step;
                    if (before[i] == MemoryUtil.memGetAddress(probe.ptr + offset)) continue;
                    if (found != -1 || before[i] != 0) throw new IllegalStateException("ambiguous font range field");
                    found = offset;
                }
                if (found < 0) throw new IllegalStateException("font range field unavailable");
                return found;
            } catch (ReflectiveOperationException error) {
                throw new IllegalStateException("font range binding unavailable", error);
            } finally { probe.destroy(); }
        }
    }

    private record Key(short[] values) {
        @Override public boolean equals(Object other) {
            return other instanceof Key key && Arrays.equals(values, key.values);
        }
        @Override public int hashCode() { return Arrays.hashCode(values); }
    }

    private record Patch(long config, long previous, ImFontConfig owner) {}

    private static synchronized long address(short[] ranges) {
        if (ranges == null) return 0;
        Key lookup = new Key(ranges);
        ShortBuffer buffer = BUFFERS.get(lookup);
        if (buffer == null) {
            short[] copy = ranges.clone();
            buffer = MemoryUtil.memAllocShort(copy.length);
            buffer.put(copy).flip();
            // Atlas inputs keep these addresses, even after a context is recreated.
            BUFFERS.put(new Key(copy), buffer);
        }
        return MemoryUtil.memAddress(buffer);
    }

    static void stabilize(ImFontConfig config, short[] ranges) {
        MemoryUtil.memPutAddress(config.ptr + Layout.OFFSET, address(ranges));
    }

    // Substitute JNI overloads which retain pointers into moving Java arrays.
    public static long begin(short[] ranges) { return begin(0, ranges); }

    public static long begin(long config, short[] ranges) {
        long stable = address(ranges);
        long offset = Layout.OFFSET;
        ImFontConfig owner = config == 0 ? new ImFontConfig() : null;
        if (owner != null) config = owner.ptr;
        long previous = MemoryUtil.memGetAddress(config + offset);
        PATCHES.get().push(new Patch(config, previous, owner));
        MemoryUtil.memPutAddress(config + offset, stable);
        return config;
    }

    public static void end() {
        Patch patch = PATCHES.get().pop();
        MemoryUtil.memPutAddress(patch.config + Layout.OFFSET, patch.previous);
        if (patch.owner != null) patch.owner.destroy();
    }
}
