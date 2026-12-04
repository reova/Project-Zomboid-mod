package local.forceindoor;

import java.lang.reflect.Field;
import java.util.*;
import zombie.iso.fboRenderChunk.FBORenderAreaHighlights;
import zombie.popman.ObjectPool;

final class PersistentHighlights {
    record Paint(int player, Area area, float r, float g, float b) {}
    private static final Field PENDING = field("highlights"), POOL = field("highlightPool");
    private static final Map<Object, Long> owned = new IdentityHashMap<>();
    private static final Field STAMP = stampField();
    private static Field field(String name) {
        try { Field f = FBORenderAreaHighlights.class.getDeclaredField(name); f.setAccessible(true); return f; }
        catch (ReflectiveOperationException unavailable) { return null; }
    }
    private static Field stampField() {
        try {
            Class<?> type = Class.forName("zombie.iso.fboRenderChunk.FBORenderAreaHighlights$AreaHighlight",
                false, FBORenderAreaHighlights.class.getClassLoader());
            Field field = type.getDeclaredField("renderTimeMs"); field.setAccessible(true); return field;
        } catch (ReflectiveOperationException unavailable) { return null; }
    }
    static boolean available() { return PENDING != null && POOL != null && STAMP != null; }
    static boolean hasOwned() { return !owned.isEmpty(); }

    @SuppressWarnings("unchecked")
    static void submit(List<Paint> paints) throws IllegalAccessException {
        if (!available()) return;
        FBORenderAreaHighlights renderer = FBORenderAreaHighlights.getInstance();
        List<Object> pending = (List<Object>) PENDING.get(renderer);
        ObjectPool<Object> pool = (ObjectPool<Object>) POOL.get(renderer);
        // Drawers keep their own copies. Replace only our pending markers before
        // the engine checks UI timestamps; never accumulate overlapping copies.
        for (int i = pending.size() - 1; i >= 0; i--) {
            Object marker = pending.get(i);
            Long stamp = owned.remove(marker);
            // An expired pooled marker may already belong to another caller.
            if (stamp != null && STAMP.getLong(marker) == stamp) { pending.remove(i); pool.release(marker); }
        }
        owned.clear();
        for (Paint paint : paints) {
            Area a = paint.area;
            renderer.addHighlightForPlayer(paint.player, a.x(), a.y(), a.x() + a.w(), a.y() + a.h(),
                a.z(), paint.r, paint.g, paint.b, 0.32f);
            Object marker = pending.get(pending.size() - 1);
            owned.put(marker, STAMP.getLong(marker));
        }
    }
}
