package local.forceindoor;

import java.lang.reflect.Field;
import java.util.*;
import zombie.iso.fboRenderChunk.FBORenderAreaHighlights;
import zombie.ui.UIManager;
import me.zed_0xff.zombie_buddy.annotations.Patch;

final class HighlightCheck {
    @SuppressWarnings("unchecked")
    static void run() throws Exception {
        TestMain.check(PersistentHighlights.available(), "native highlight fields exist");
        Patch patch = PatchAreaHighlights.class.getAnnotation(Patch.class);
        TestMain.check(patch.className().equals("zombie.iso.fboRenderChunk.FBORenderAreaHighlights")
            && patch.methodName().equals("render"), "overlay refresh attaches to actual world highlight rendering");
        PatchAreaHighlights.enter();
        FBORenderAreaHighlights renderer = FBORenderAreaHighlights.getInstance();
        Field field = FBORenderAreaHighlights.class.getDeclaredField("highlights"); field.setAccessible(true);
        List<Object> pending = (List<Object>) field.get(renderer);
        int base = pending.size();
        UIManager.uiRenderTimeMS = 100;
        renderer.addHighlightForPlayer(0, 1, 1, 2, 2, 0, 1, 0, 0, 0.2f);
        Object foreign = pending.get(base);
        for (int frame = 0; frame < 300; frame++) {
            // A slower UI clock changes only every three world frames.
            UIManager.uiRenderTimeMS = 100 + frame / 3;
            PersistentHighlights.submit(List.of(new PersistentHighlights.Paint(0, new Area(10, 10, 3, 3, 0), 0.2f, 0.9f, 0.4f)));
            TestMain.check(pending.size() == base + 2 && pending.contains(foreign), "no duplicate alpha stacking; foreign highlights preserved");
            Object marker = pending.get(pending.size() - 1);
            Field stamp = marker.getClass().getDeclaredField("renderTimeMs"); stamp.setAccessible(true);
            TestMain.check(stamp.getLong(marker) == UIManager.uiRenderTimeMS, "every world frame has a current timestamp without UI redraw");
        }
        PersistentHighlights.submit(List.of(new PersistentHighlights.Paint(0, new Area(20, 20, 1, 1, 1), 0.2f, 0.9f, 0.4f)));
        Object marker = pending.get(pending.size() - 1);
        Field z = marker.getClass().getDeclaredField("z"); z.setAccessible(true);
        TestMain.check(z.getInt(marker) == 1 && pending.size() == base + 2, "floor change replaces old markers in same UI frame");
        Field poolField = FBORenderAreaHighlights.class.getDeclaredField("highlightPool"); poolField.setAccessible(true);
        zombie.popman.ObjectPool<Object> pool = (zombie.popman.ObjectPool<Object>) poolField.get(renderer);
        pending.remove(marker); pool.release(marker);
        UIManager.uiRenderTimeMS++;
        renderer.addHighlightForPlayer(0, 40, 40, 41, 41, 0, 1, 0, 0, 0.2f);
        Object recycled = pending.get(pending.size() - 1);
        TestMain.check(recycled == marker, "real engine pool reuses expired marker identity");
        PersistentHighlights.submit(List.of(new PersistentHighlights.Paint(0, new Area(20, 20, 1, 1, 1), 0.2f, 0.9f, 0.4f)));
        TestMain.check(pending.contains(recycled) && pending.size() == base + 3,
            "UI/event refresh cannot remove a recycled marker now owned by another caller");
        PersistentHighlights.submit(List.of());
        TestMain.check(pending.size() == base + 2 && pending.contains(foreign) && pending.contains(recycled),
            "hiding removes only this mod's overlay immediately");
        pending.remove(foreign); pending.remove(recycled);
        // Exercise the complete Native.renderOverlay path, not only queue submission.
        // A data-only player fixture avoids starting a graphics context or loading a save.
        Field unsafeField = Class.forName("sun.misc.Unsafe").getDeclaredField("theUnsafe"); unsafeField.setAccessible(true);
        Object unsafe = unsafeField.get(null);
        var allocate = unsafe.getClass().getMethod("allocateInstance", Class.class);
        var fixture = (zombie.characters.IsoPlayer) allocate.invoke(unsafe, zombie.characters.IsoPlayer.class);
        for (String coordinate : new String[]{"x", "y", "z"}) {
            Field value = zombie.iso.IsoMovingObject.class.getDeclaredField(coordinate); value.setAccessible(true);
            value.setFloat(fixture, coordinate.equals("z") ? 0 : 10);
        }
        var previousPlayer = zombie.characters.IsoPlayer.players[0];
        Field entriesField = Native.class.getDeclaredField("entries"); entriesField.setAccessible(true);
        List<Object> entries = (List<Object>) entriesField.get(null);
        List<Object> previousEntries = new ArrayList<>(entries);
        Class<?> entryType = Class.forName("local.forceindoor.Native$Entry");
        var constructor = entryType.getDeclaredConstructor(Area.class, List.class, List.class); constructor.setAccessible(true);
        Area area = new Area(10, 10, 3, 3, 0);
        try {
            entries.clear(); entries.add(constructor.newInstance(area, List.of(area), List.of()));
            zombie.characters.IsoPlayer.players[0] = fixture;
            Native.setHighlightsVisible(0, true);
            for (int frame = 0; frame < 300; frame++) {
                UIManager.uiRenderTimeMS = 1000 + frame / 3;
                Native.renderOverlay();
                TestMain.check(pending.size() == base + 1, "live bridge collects saved parts and submits actual native overlay without advice");
            }
            Native.setHighlightsVisible(0, false); Native.renderOverlay();
            TestMain.check(pending.size() == base, "live bridge clears actual overlay on hide");
        } finally {
            Native.setHighlightsVisible(0, false); Native.renderOverlay();
            entries.clear(); entries.addAll(previousEntries);
            zombie.characters.IsoPlayer.players[0] = previousPlayer;
        }
    }
}
