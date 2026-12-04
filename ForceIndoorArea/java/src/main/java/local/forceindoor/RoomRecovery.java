package local.forceindoor;

import java.util.*;
import zombie.iso.*;

final class RoomRecovery {
    record Plan(Area bounds, List<Area> parts) {}

    static Plan plan(BuildingDef building) {
        if (building.getRooms().isEmpty() || !building.getEmptyOutside().isEmpty()) return null;
        try {
            int z = building.getRooms().get(0).level;
            List<Area> raw = new ArrayList<>();
            int x1 = Integer.MAX_VALUE, y1 = Integer.MAX_VALUE, x2 = 0, y2 = 0;
            for (RoomDef room : building.getRooms()) {
                if (!Native.ROOM.equals(room.name) || room.level != z) return null;
                for (RoomDef.RoomRect rect : room.getRects()) {
                    Area part = new Area(rect.getX(), rect.getY(), rect.getW(), rect.getH(), z);
                    raw.add(part);
                    x1 = Math.min(x1, part.x()); y1 = Math.min(y1, part.y());
                    x2 = Math.max(x2, part.x() + part.w()); y2 = Math.max(y2, part.y() + part.h());
                }
            }
            if (raw.isEmpty()) return null;
            Area bounds = new Area(x1, y1, x2 - x1, y2 - y1, z);
            return new Plan(bounds, List.copyOf(bounds.carve((x, y) -> Area.selected(raw, x, y, z))));
        } catch (IllegalArgumentException invalid) { return null; }
    }
}
