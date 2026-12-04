package local.forceindoor;

import java.lang.reflect.Field;
import java.util.*;
import gnu.trove.list.array.TLongArrayList;
import zombie.iso.*;
import zombie.iso.objects.IsoLightSwitch;

// The native editor renumbers rooms. Preserve exact long IDs in chunk spawn records.
final class RoomLedger {
    private static final Field SPAWNED;
    static {
        Field f = null;
        try { f = IsoChunk.class.getDeclaredField("spawnedRooms"); f.setAccessible(true); }
        catch (ReflectiveOperationException ignored) {}
        SPAWNED = f;
    }
    private final Set<IsoMetaCell> cells = Collections.newSetFromMap(new IdentityHashMap<>());
    private final Map<Long, RoomDef> original = new HashMap<>();
    private final Map<IsoChunk, long[]> chunks = new IdentityHashMap<>();
    static boolean available() { return SPAWNED != null; }
    static RoomLedger capture(Area a) throws IllegalAccessException {
        return capture(a,List.of());
    }
    static RoomLedger capture(Area a,Collection<BuildingDef> buildings) throws IllegalAccessException {
        return capture(a,buildings,List.of());
    }
    static RoomLedger capture(Area a,Collection<BuildingDef> buildings,Collection<IsoMetaCell> additional) throws IllegalAccessException {
        RoomLedger ledger = new RoomLedger();
        ledger.cells.addAll(additional);
        for (int cy = a.y() / 256; cy <= (a.y() + a.h() - 1) / 256; cy++)
            for (int cx = a.x() / 256; cx <= (a.x() + a.w() - 1) / 256; cx++) {
                IsoMetaCell cell = IsoWorld.instance.getMetaGrid().getCellData(cx, cy);
                if (cell != null) ledger.cells.add(cell);
            }
        for(BuildingDef building:buildings) {
            IsoMetaCell cell=IsoWorld.instance.getMetaGrid().getCellData(building.getCellX(),building.getCellY());
            if(cell!=null) ledger.cells.add(cell);
        }
        for (IsoMetaCell cell : ledger.cells) for (RoomDef room : cell.roomList) {
            ledger.original.put(room.id, room);
            room.forEachChunk((r, chunk) -> {
                if (ledger.chunks.containsKey(chunk)) return;
                try { ledger.chunks.put(chunk, ((TLongArrayList) SPAWNED.get(chunk)).toArray()); }
                catch (IllegalAccessException e) { throw new IllegalStateException(e); }
            });
        }
        return ledger;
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
    void restore() throws IllegalAccessException {
        Set<RoomDef> surviving = Collections.newSetFromMap(new IdentityHashMap<>());
        for (IsoMetaCell cell : cells) surviving.addAll(cell.roomList);
        for (Map.Entry<IsoChunk, long[]> entry : chunks.entrySet()) {
            IsoChunk chunk = entry.getKey(); TLongArrayList spawned = (TLongArrayList) SPAWNED.get(chunk);
            spawned.clear(); spawned.add(remap(entry.getValue(), original, surviving));
            for (int z = chunk.getMinLevel(); z <= chunk.getMaxLevel(); z++) {
                IsoGridSquare[] squares = chunk.getSquaresForLevel(z);
                if (squares == null) continue;
                for (IsoGridSquare sq : squares) {
                    if (sq == null) continue;
                    RoomDef room = IsoWorld.instance.getMetaGrid().getRoomAt(sq.x, sq.y, sq.z);
                    sq.setRoomID(room == null ? -1L : room.id);
                    sq.setRoom(room == null ? null : room.getIsoRoom());
                    if (room != null) remapLights(sq, room.id);
                    sq.RecalcProperties();
                }
            }
        }
    }
    static void remapLights(IsoGridSquare square, long roomID) {
        // PZArrayList.iterator() throws UnsupportedOperationException, even when empty.
        var objects = square.getObjects();
        for (int i = 0; i < objects.size(); i++) {
            if (objects.get(i) instanceof IsoLightSwitch light && light.lightRoom) light.roomId = roomID;
        }
    }
}
