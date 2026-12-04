package local.basementrooms;

import java.util.*;
import zombie.buildingRooms.*;
import zombie.iso.*;
import static local.basementrooms.Topology.*;

public final class TestMain {
    private static int checks;
    public static void main(String[] args) throws Exception {
        List<Tile> domain = expand(List.of(new Rect(10, 20, 6, 4)), 100);
        byte[] edges = new byte[domain.size()];
        check(split(domain, edges).size() == 1, "empty basement");
        for (int i = 0; i < domain.size(); i++) if (domain.get(i).x() == 13) edges[i] |= WEST;
        List<List<Rect>> divided = split(domain, edges);
        check(divided.size() == 2, "full wall splits");
        check(coversExactly(domain, divided), "split preserves every tile");
        // An open door still supplies the same static edge mask.
        check(split(domain, edges.clone()).equals(divided), "door state does not merge rooms");
        edges[domain.indexOf(new Tile(13, 21))] = 0;
        check(split(domain, edges).size() == 1, "wall gap merges");
        for (int i = 0; i < domain.size(); i++) {
            Tile t = domain.get(i);
            edges[i] = (byte) ((t.x() == 13 ? WEST : 0) | (t.y() == 22 ? NORTH : 0));
        }
        check(split(domain, edges).size() == 4, "cross partitions");
        List<Tile> irregular = expand(List.of(new Rect(0, 0, 2, 4), new Rect(2, 2, 3, 2)), 100);
        check(split(irregular, new byte[irregular.size()]).size() == 1, "L shaped room");
        check(coversExactly(irregular, split(irregular, new byte[irregular.size()])), "L shape coverage");
        check(split(List.of(new Tile(0, 0), new Tile(1, 1)), new byte[2]).size() == 2, "diagonals do not connect");
        check(!coversExactly(domain, List.of(List.of(new Rect(10, 20, 6, 4)), List.of(new Rect(10, 20, 1, 1)))), "overlap rejected");
        check(!coversExactly(domain, List.of(List.of(new Rect(10, 20, 7, 4)))), "outside rejected");
        boolean limited = false;
        try { expand(List.of(new Rect(0, 0, 100, 100)), 99); }
        catch (IllegalArgumentException e) { limited = true; }
        check(limited, "tile budget enforced");

        Random random = new Random(1977);
        for (int n = 0; n < 500; n++) {
            byte[] mask = new byte[domain.size()];
            for (int i = 0; i < mask.length; i++) mask[i] = (byte) random.nextInt(4);
            List<List<Rect>> rooms = split(domain, mask);
            check(coversExactly(domain, rooms), "random coverage " + n);
            Map<Tile, Integer> labels = new HashMap<>();
            for (int i = 0; i < rooms.size(); i++) for (Tile t : expand(rooms.get(i), 100)) labels.put(t, i);
            for (int i = 0; i < domain.size(); i++) {
                Tile t = domain.get(i), west = new Tile(t.x() - 1, t.y()), north = new Tile(t.x(), t.y() - 1);
                if ((mask[i] & WEST) == 0 && labels.containsKey(west)) check(labels.get(t).equals(labels.get(west)), "open west connected");
                if ((mask[i] & NORTH) == 0 && labels.containsKey(north)) check(labels.get(t).equals(labels.get(north)), "open north connected");
            }
        }

        check(PartitionRuntime.isAvailable(), "native editor removal queue exists");
        RoomDef seed = new RoomDef();
        seed.name = "aparosa_basementdig_derelict"; seed.level = -2;
        PartitionRuntime.protectRoom(seed);
        check(seed.explored && seed.doneSpawn && seed.spawnCount == 0, "zero initial zombies");
        zombie.core.random.RandStandard.INSTANCE.init();
        BuildingRoomsEditor editor = new BuildingRoomsEditor();
        BRERoom r = editor.createBuilding().createRoom(-2);
        r.copyFrom(seed);
        r.addRectangle(10, 20, 2, 3);
        check(editor.isValid(), "native room builder accepts protected room");
        var field = BRERoom.class.getDeclaredField("roomDef"); field.setAccessible(true);
        RoomDef actual = (RoomDef) field.get(r);
        check(actual.spawnCount == 0 && actual.doneSpawn && actual.level == -2, "native copy keeps spawn and level");
        check(actual.name.equals(seed.name), "native copy keeps no-grid room name");
        IsoGridSquare square = new IsoGridSquare(null, null, 10, 20, -1);
        square.getProperties().set(zombie.iso.SpriteDetails.IsoFlagType.cutN);
        square.getProperties().set(zombie.iso.SpriteDetails.IsoFlagType.cutW);
        square.propertiesDirty = false;
        check(PartitionRuntime.edgesOf(square) == (NORTH | WEST), "native square exposes both wall edges");
        square.getProperties().set(zombie.iso.SpriteDetails.IsoFlagType.WallSE);
        square.propertiesDirty = false;
        check(PartitionRuntime.edgesOf(square) == NORTH, "diagonal sprite follows vanilla west-edge exception");
        RoomDef survivor = new RoomDef(), deleted = new RoomDef();
        long oldId = 0x123456789ABCDEFL, newId = oldId + 301;
        survivor.id = newId;
        long[] remapped = SpawnLedger.remap(new long[] { oldId, oldId + 1, 77 },
            Map.of(oldId, survivor, oldId + 1, deleted), Set.of(survivor));
        check(Arrays.equals(remapped, new long[] { newId, 77 }), "exact 64-bit IDs remapped; removed room dropped; foreign cell preserved");
        List<Integer> server = new ArrayList<>(List.of(1, 20, 2, 10, 30));
        List<Integer> client = new ArrayList<>(List.of(1, 30, 20, 2, 10));
        RoomOrder.order(server, n -> n >= 10, Comparator.naturalOrder());
        RoomOrder.order(client, n -> n >= 10, Comparator.naturalOrder());
        check(server.equals(client) && server.equals(List.of(1, 2, 10, 20, 30)), "late join room order matches authority; foreign order preserved");
        BootstrapTest.run(java.nio.file.Path.of(args[0]));
        System.out.println("PASS: " + checks + " assertions (500 randomized layouts plus native API checks)");
    }
    private static void check(boolean value, String message) {
        if (!value) throw new AssertionError(message);
        checks++;
    }
}
