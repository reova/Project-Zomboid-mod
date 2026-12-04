package local.basementrooms;

import java.util.*;

/** Room geometry is independent of loading, furniture and door open state. */
public final class Topology {
    public static final int NORTH = 1, WEST = 2;
    public record Tile(int x, int y) implements Comparable<Tile> {
        public int compareTo(Tile other) {
            int c = Integer.compare(y, other.y);
            return c != 0 ? c : Integer.compare(x, other.x);
        }
    }
    public record Rect(int x, int y, int w, int h) {
        public Rect {
            if (w < 1 || h < 1 || w > 65536 || h > 65536) {
                throw new IllegalArgumentException("Invalid rectangle size");
            }
        }
    }
    private Topology() {}

    public static List<Tile> expand(List<Rect> rects, int limit) {
        TreeSet<Tile> tiles = new TreeSet<>();
        for (Rect r : rects) {
            if ((long) r.w * r.h > limit) throw new IllegalArgumentException("Basement exceeds tile limit");
            for (int dy = 0; dy < r.h; dy++) for (int dx = 0; dx < r.w; dx++) {
                tiles.add(new Tile(Math.addExact(r.x, dx), Math.addExact(r.y, dy)));
                if (tiles.size() > limit) throw new IllegalArgumentException("Basement exceeds tile limit");
            }
        }
        return List.copyOf(tiles);
    }

    public static List<List<Rect>> split(List<Tile> tiles, byte[] edges) {
        if (tiles.size() != edges.length) throw new IllegalArgumentException("Incomplete edge snapshot");
        Map<Tile, Integer> index = new HashMap<>();
        for (int i = 0; i < tiles.size(); i++) index.put(tiles.get(i), i);
        boolean[] seen = new boolean[tiles.size()];
        List<List<Rect>> rooms = new ArrayList<>();
        ArrayDeque<Integer> queue = new ArrayDeque<>();
        for (int seed = 0; seed < tiles.size(); seed++) {
            if (seen[seed]) continue;
            List<Tile> component = new ArrayList<>();
            seen[seed] = true;
            queue.add(seed);
            while (!queue.isEmpty()) {
                int i = queue.removeFirst();
                Tile t = tiles.get(i);
                component.add(t);
                visit(index.get(new Tile(t.x, t.y - 1)), (edges[i] & NORTH) != 0, seen, queue);
                visit(index.get(new Tile(t.x - 1, t.y)), (edges[i] & WEST) != 0, seen, queue);
                Integer east = index.get(new Tile(t.x + 1, t.y));
                Integer south = index.get(new Tile(t.x, t.y + 1));
                visit(east, east != null && (edges[east] & WEST) != 0, seen, queue);
                visit(south, south != null && (edges[south] & NORTH) != 0, seen, queue);
            }
            rooms.add(pack(component));
        }
        return List.copyOf(rooms);
    }

    private static void visit(Integer i, boolean blocked, boolean[] seen, Deque<Integer> queue) {
        if (i != null && !blocked && !seen[i]) {
            seen[i] = true;
            queue.addLast(i);
        }
    }

    public static List<Rect> pack(Collection<Tile> tiles) {
        TreeSet<Tile> remaining = new TreeSet<>(tiles);
        List<Rect> result = new ArrayList<>();
        while (!remaining.isEmpty()) {
            Tile first = remaining.first();
            int w = 1, h = 1;
            while (remaining.contains(new Tile(first.x + w, first.y))) w++;
            outer: while (true) {
                for (int dx = 0; dx < w; dx++) {
                    if (!remaining.contains(new Tile(first.x + dx, first.y + h))) break outer;
                }
                h++;
            }
            result.add(new Rect(first.x, first.y, w, h));
            for (int dy = 0; dy < h; dy++) for (int dx = 0; dx < w; dx++) {
                remaining.remove(new Tile(first.x + dx, first.y + dy));
            }
        }
        return List.copyOf(result);
    }

    public static boolean coversExactly(List<Tile> domain, List<List<Rect>> rooms) {
        if (rooms.isEmpty() || rooms.size() > domain.size()) return false;
        Set<Tile> expected = new HashSet<>(domain), found = new HashSet<>();
        for (List<Rect> room : rooms) {
            if (room.isEmpty()) return false;
            for (Rect r : room) {
                if ((long) r.w * r.h > domain.size()) return false;
                for (int dy = 0; dy < r.h; dy++) for (int dx = 0; dx < r.w; dx++) {
                    Tile t = new Tile(r.x + dx, r.y + dy);
                    if (!expected.contains(t) || !found.add(t)) return false;
                }
            }
        }
        return expected.equals(found);
    }
}
