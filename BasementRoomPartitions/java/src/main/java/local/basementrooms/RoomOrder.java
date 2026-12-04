package local.basementrooms;

import java.lang.reflect.Method;
import java.util.*;
import zombie.buildingRooms.BuildingRoomsEditor;
import zombie.iso.*;

/** Use the same room order on the server and on a client joining later. */
final class RoomOrder {
    private static final Method REINDEX = reindexMethod();
    private static Method reindexMethod() {
        try {
            Method m = BuildingRoomsEditor.class.getDeclaredMethod("recalculateBuildingAndRoomIDs", IsoMetaCell.class);
            m.setAccessible(true); return m;
        } catch (ReflectiveOperationException | RuntimeException e) { return null; }
    }
    static boolean available() { return REINDEX != null; }
    private static boolean ownRoom(RoomDef r) {
        return "aparosa_basementdig".equals(r.name) || "aparosa_basementdig_derelict".equals(r.name);
    }
    private static boolean ownBuilding(BuildingDef b) {
        return !b.getRooms().isEmpty() && b.getEmptyOutside().isEmpty() && b.getRooms().stream().allMatch(RoomOrder::ownRoom);
    }
    static <T> void order(List<T> list, java.util.function.Predicate<T> ours, Comparator<T> comparator) {
        List<T> fixed = new ArrayList<>(), dynamic = new ArrayList<>();
        for (T item : list) (ours.test(item) ? dynamic : fixed).add(item);
        dynamic.sort(comparator);
        list.clear(); list.addAll(fixed); list.addAll(dynamic);
    }
    static void canonicalize(Collection<IsoMetaCell> cells) {
        try {
            BuildingRoomsEditor editor = new BuildingRoomsEditor();
            for (IsoMetaCell cell : cells) {
                order(cell.roomList, RoomOrder::ownRoom, Comparator.comparingLong(r -> r.metaId));
                order(cell.buildings, RoomOrder::ownBuilding, Comparator.comparingLong(b -> b.metaId));
                REINDEX.invoke(editor, cell);
            }
        } catch (ReflectiveOperationException e) { throw new IllegalStateException("Room ID normalization failed", e); }
    }
}
