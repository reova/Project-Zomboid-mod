package local.basementrooms;

import java.lang.reflect.Field;
import java.util.*;
import gnu.trove.list.array.TLongArrayList;
import zombie.iso.*;
import zombie.iso.objects.IsoLightSwitch;

/** Preserve room-based chunk records when the native editor renumbers a cell. */
final class SpawnLedger {
    private static final Field SPAWNED = spawnedField();
    private final Map<IsoMetaCell, List<RoomDef>> cells = new IdentityHashMap<>();
    private final Map<Long, RoomDef> original = new HashMap<>();
    private final Map<IsoChunk, long[]> chunks = new IdentityHashMap<>();

    private static Field spawnedField() {
        try {
            Field field = IsoChunk.class.getDeclaredField("spawnedRooms");
            field.setAccessible(true);
            return field;
        } catch (ReflectiveOperationException | RuntimeException e) { return null; }
    }
    static boolean available() { return SPAWNED != null && RoomOrder.available(); }

    static SpawnLedger capture(Set<BuildingDef> buildings, Topology.Tile anchor) throws IllegalAccessException {
        SpawnLedger ledger = new SpawnLedger();
        IsoMetaGrid grid = IsoWorld.instance.getMetaGrid();
        ledger.addCell(grid.getCellData(Math.floorDiv(anchor.x(), 256), Math.floorDiv(anchor.y(), 256)));
        for (BuildingDef b : buildings) ledger.addCell(grid.getCellData(Math.floorDiv(b.x, 256), Math.floorDiv(b.y, 256)));
        for (List<RoomDef> rooms : ledger.cells.values()) for (RoomDef room : rooms) {
            ledger.original.put(room.id, room);
            room.forEachChunk((r, chunk) -> {
                if (!ledger.chunks.containsKey(chunk)) {
                    try { ledger.chunks.put(chunk, ((TLongArrayList) SPAWNED.get(chunk)).toArray()); }
                    catch (IllegalAccessException e) { throw new IllegalStateException(e); }
                }
            });
        }
        return ledger;
    }

    private void addCell(IsoMetaCell cell) {
        if (cell != null) cells.putIfAbsent(cell, List.copyOf(cell.roomList));
    }

    static long[] remap(long[] ids, Map<Long, RoomDef> original, Set<RoomDef> surviving) {
        TLongArrayList result = new TLongArrayList();
        for (long id : ids) {
            RoomDef room = original.get(id);
            if (room == null) result.add(id);
            else if (surviving.contains(room)) result.add(room.id);
        }
        return result.toArray();
    }

    void restore() {
        RoomOrder.canonicalize(cells.keySet());
        Set<RoomDef> surviving = Collections.newSetFromMap(new IdentityHashMap<>());
        for (IsoMetaCell cell : cells.keySet()) surviving.addAll(cell.roomList);
        for (Map.Entry<IsoChunk, long[]> entry : chunks.entrySet()) {
            IsoChunk chunk = entry.getKey();
            try {
                TLongArrayList spawned = (TLongArrayList) SPAWNED.get(chunk);
                spawned.clear();
                spawned.add(remap(entry.getValue(), original, surviving));
                for (int z = chunk.getMinLevel(); z <= chunk.getMaxLevel(); z++) {
                    IsoGridSquare[] squares = chunk.getSquaresForLevel(z);
                    if (squares == null) continue;
                    for (IsoGridSquare square : squares) {
                        if (square == null) continue;
                        RoomDef room = IsoWorld.instance.getMetaGrid().getRoomAt(square.x, square.y, square.z);
                        if (room == null) { square.setRoomID(-1L); square.setRoom(null); continue; }
                        square.setRoomID(room.id);
                        square.setRoom(room.getIsoRoom());
                        for (int i = 0; i < square.getObjects().size(); i++) {
                            if (square.getObjects().get(i) instanceof IsoLightSwitch light && light.lightRoom) light.roomId = room.id;
                        }
                    }
                }
            } catch (IllegalAccessException e) { throw new IllegalStateException(e); }
        }
    }
}
