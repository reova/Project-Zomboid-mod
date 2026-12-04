package local.forceindoor;

import java.util.*;
import java.util.function.BiPredicate;

record Area(int x, int y, int w, int h, int z) {
    Area {
        if (w < 1 || h < 1 || w > 128 || h > 128 || (long) w * h > 4096
                || z < -32 || z > 31 || x < 0 || y < 0
                || x > 1000000 || y > 1000000) throw new IllegalArgumentException("invalid");
    }
    boolean contains(int px, int py, int pz) {
        return pz == z && px >= x && px < x + w && py >= y && py < y + h;
    }
    boolean overlaps(Area b) {
        return z == b.z && x < b.x + b.w && b.x < x + w && y < b.y + b.h && b.y < y + h;
    }
    static boolean selected(List<Area> parts, int x, int y, int z) {
        for (Area part : parts) if (part.contains(x, y, z)) return true;
        return false;
    }
    List<Area> without(List<Area> parts, int px, int py, int pz) {
        boolean[][] selected = new boolean[h][w];
        for (Area part : parts) {
            for (int yy = part.y; yy < part.y + part.h; yy++)
                for (int xx = part.x; xx < part.x + part.w; xx++) selected[yy - y][xx - x] = true;
        }
        if (contains(px, py, pz)) selected[py - y][px - x] = false;
        return carve((xx, yy) -> selected[yy - y][xx - x]);
    }
    // Keep each native building inside one B42 meta cell; merge equal row runs.
    List<Area> carve(BiPredicate<Integer, Integer> include) {
        List<Area> result = new ArrayList<>();
        Map<String, Integer> previous = new HashMap<>();
        for (int py = y; py < y + h; py++) {
            Map<String, Integer> row = new HashMap<>();
            for (int px = x; px < x + w;) {
                if (!include.test(px, py)) { px++; continue; }
                int start = px++;
                while (px < x + w && px / 256 == start / 256 && include.test(px, py)) px++;
                String key = start + ":" + (px - start);
                Integer last = py % 256 == 0 ? null : previous.get(key);
                if (last != null) {
                    Area a = result.get(last);
                    result.set(last, new Area(a.x, a.y, a.w, a.h + 1, z));
                    row.put(key, last);
                } else {
                    row.put(key, result.size());
                    result.add(new Area(start, py, px - start, 1, z));
                }
            }
            previous = row;
        }
        return result;
    }
}
