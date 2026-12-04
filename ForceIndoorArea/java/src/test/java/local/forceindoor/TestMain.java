package local.forceindoor;

import java.util.*;
import zombie.iso.*;
import zombie.buildingRooms.*;

public final class TestMain {
    private static int checks;
    static void check(boolean value, String label) {
        checks++; if (!value) throw new AssertionError(label);
    }
    public static void main(String[] args) throws Exception {
        check(Native.isAvailable(), "native bridge fields");
        Area a = new Area(250, 250, 16, 16, 0);
        check(a.carve((x, y) -> true).size() == 4, "cross cell split");
        check(!a.overlaps(new Area(250, 250, 16, 16, 1)), "floor isolation");
        check(!a.overlaps(new Area(266, 250, 1, 1, 0)), "adjacent not overlapping");
        Area small = new Area(10, 10, 3, 3, 0);
        List<Area> full = small.carve((x, y) -> true);
        List<Area> erased = small.without(full, 11, 11, 0);
        check(erased.stream().mapToInt(p -> p.w() * p.h()).sum() == 8, "erase exactly one center tile");
        check(!Area.selected(erased, 11, 11, 0), "erased hole is not manual");
        check(Area.selected(erased, 10, 10, 0), "remaining region stays manual");
        check(small.without(full, 11, 11, 1).equals(full), "erasing other floor changes nothing");
        List<Area> naturalHole = small.carve((x, y) -> x != 11 || y != 11);
        List<Area> twice = small.without(naturalHole, 10, 10, 0);
        check(!Area.selected(twice, 11, 11, 0), "preexisting automatic room stays excluded");
        Area single = new Area(2, 3, 1, 1, -1);
        check(single.without(List.of(single), 2, 3, -1).isEmpty(), "erasing last tile removes region");
        Random random = new Random(1777);
        for (int i = 0; i < 300; i++) {
            boolean[][] selected = new boolean[16][16];
            for (int y = 0; y < 16; y++) for (int x = 0; x < 16; x++) selected[y][x] = random.nextBoolean();
            List<Area> parts = a.carve((x, y) -> selected[y - 250][x - 250]);
            Set<String> covered = new HashSet<>();
            for (Area part : parts) {
                check(part.x() / 256 == (part.x() + part.w() - 1) / 256, "cell x");
                check(part.y() / 256 == (part.y() + part.h() - 1) / 256, "cell y");
                for (int y = part.y(); y < part.y() + part.h(); y++) for (int x = part.x(); x < part.x() + part.w(); x++) {
                    check(selected[y - 250][x - 250], "existing room excluded");
                    check(covered.add(x + ":" + y), "no duplicate tiles");
                }
            }
            for (int y = 0; y < 16; y++) for (int x = 0; x < 16; x++)
                check(covered.contains((x + 250) + ":" + (y + 250)) == selected[y][x], "exact coverage");
            int ex = random.nextInt(16), ey = random.nextInt(16);
            List<Area> remaining = a.without(parts, ex + 250, ey + 250, 0);
            for (int y = 0; y < 16; y++) for (int x = 0; x < 16; x++)
                check(Area.selected(remaining, x + 250, y + 250, 0) == (selected[y][x] && (x != ex || y != ey)),
                    "random eraser preserves all other tiles");
        }
        for (int[] invalid : new int[][]{{0, 0, 129, 1, 0}, {0, 0, 65, 65, 0}, {0, 0, 1, 1, 32}, {-1, 0, 1, 1, 0}}) {
            boolean rejected = false;
            try { new Area(invalid[0], invalid[1], invalid[2], invalid[3], invalid[4]); }
            catch (IllegalArgumentException ex) { rejected = true; }
            check(rejected, "bounds rejected");
        }
        zombie.core.random.RandStandard.INSTANCE.init();
        RoomDef seed = Native.seed(0);
        BuildingRoomsEditor editor = new BuildingRoomsEditor();
        BRERoom room = editor.createBuilding().createRoom(0);
        room.copyFrom(seed); room.addRectangle(100, 100, 4, 3);
        check(editor.isValid(), "real native editor accepts open area");
        var field = BRERoom.class.getDeclaredField("roomDef"); field.setAccessible(true);
        RoomDef actual = (RoomDef) field.get(room);
        check(actual.doneSpawn && actual.explored && actual.spawnCount == 0 && actual.indoorZombies == 0, "new room does not spawn zombies");
        IsoGridSquare square = new IsoGridSquare(null, null, 100, 100, 0);
        square.propertiesDirty = false;
        square.getProperties().set(zombie.iso.SpriteDetails.IsoFlagType.exterior);
        check(square.isOutside(), "baseline is exterior");
        // Verify actual room behavior without requiring a graphics context.
        var iso = new zombie.iso.areas.IsoRoom(); iso.def = actual;
        square.roomId = 123L;
        square.setRoom(iso);
        square.getProperties().unset(zombie.iso.SpriteDetails.IsoFlagType.exterior);
        check(square.isInARoom() && !square.isOutside(), "actual game indoor and room predicates");
        square.roomId = -1L;
        square.setRoom(null); square.getProperties().set(zombie.iso.SpriteDetails.IsoFlagType.exterior);
        check(square.getRoom() == null && square.isOutside(), "room removal restores outside");
        boolean unsupported = false;
        try { square.getObjects().iterator(); }
        catch (UnsupportedOperationException expected) { unsupported = true; }
        check(unsupported, "real game list rejects iterator even when empty");
        RoomLedger.remapLights(square, 123L);
        var light = new zombie.iso.objects.IsoLightSwitch(null);
        light.lightRoom = true;
        square.getObjects().add(new IsoObject());
        square.getObjects().add(light);
        long exactID = 0x123456789ABCDEFL;
        RoomLedger.remapLights(square, exactID);
        check(light.roomId == exactID, "indexed real game object list updates exact long light-room ID");
        RoomDef survivor = new RoomDef(), deleted = new RoomDef();
        long old = 0x123456789ABCDEFL;
        survivor.id = old + 11;
        check(Arrays.equals(RoomLedger.remap(new long[]{old, old + 1, 77}, Map.of(old, survivor, old + 1, deleted), Set.of(survivor)),
            new long[]{old + 11, 77}), "exact 64 bit spawn ledger remap");
        check(Native.ROOM.equals(actual.name) && !actual.isEmptyOutside(), "custom room is indoors");
        TransactionCheck.run();
        HighlightCheck.run();
        BuildingDef orphan = new BuildingDef();
        RoomDef orphanRoom = Native.seed(0);
        orphanRoom.rects.add(new RoomDef.RoomRect(20, 20, 2, 1));
        orphanRoom.rects.add(new RoomDef.RoomRect(20, 21, 1, 1));
        orphan.getRooms().add(orphanRoom);
        RoomRecovery.Plan recovered = RoomRecovery.plan(orphan);
        check(recovered != null && recovered.parts().stream().mapToInt(p -> p.w() * p.h()).sum() == 3,
            "orphan recovery keeps irregular manual geometry");
        check(!Area.selected(recovered.parts(), 21, 21, 0), "orphan recovery does not fill automatic-room holes");
        orphan.getRooms().add(new RoomDef(1L, "kitchen"));
        check(RoomRecovery.plan(orphan) == null, "mixed building is never adopted");
        BuildingDef automatic = new BuildingDef();
        automatic.getRooms().add(new RoomDef(2L, "bedroom"));
        check(RoomRecovery.plan(automatic) == null, "system room is never adopted");
        TranslationCheck.run(java.nio.file.Path.of(args[0]));
        System.out.println("PASS " + checks + " checks, 300 random layouts, native B42 API");
    }
}
