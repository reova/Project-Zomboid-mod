package local.basementrooms;

import java.lang.reflect.Field;
import java.nio.ByteBuffer;
import java.security.MessageDigest;
import java.util.*;
import me.zed_0xff.zombie_buddy.Exposer;
import se.krka.kahlua.vm.KahluaTable;
import zombie.Lua.LuaManager;
import zombie.buildingRooms.*;
import zombie.iso.*;
import zombie.iso.SpriteDetails.*;
import zombie.iso.areas.IsoRoom;
import zombie.iso.objects.IsoLightSwitch;
import zombie.network.GameClient;
import zombie.network.GameServer;
import zombie.world.moddata.GlobalModData;
import static local.basementrooms.Topology.*;

@Exposer.LuaClass(name = "BasementRoomPartitions.Native")
public final class PartitionRuntime {
    public static final String DATA_KEY = "BasementRoomPartitions_v1";
    private static final int MAX_TILES = 65536;
    private static final Map<String, State> states = new LinkedHashMap<>();
    private static List<State> rotation = List.of();
    private static int cursor;
    private static String lastError = "";
    private static final Field REMOVALS = removalField();
    private static final Field BUILDING = accessibleField(BREBuilding.class, "buildingDef");

    private static final class State {
        final String key, shape, name;
        final int z;
        final List<Tile> tiles;
        Set<Tile> previousTiles = Set.of();
        List<List<Rect>> plan;
        BuildingDef applied;
        byte[] observed, processed;
        long changedAt, nextScan;
        boolean force = true;
        State(String key, int z, String name, List<Tile> tiles) {
            this.key = key; this.z = z; this.name = name; this.tiles = tiles;
            this.shape = shapeOf(z, name, tiles);
        }
    }

    private PartitionRuntime() {}
    private static Field removalField() {
        return accessibleField(BuildingRoomsEditor.class, "preEditBuildings");
    }
    private static Field accessibleField(Class<?> type, String name) {
        try {
            Field f = type.getDeclaredField(name);
            f.setAccessible(true);
            return f;
        } catch (ReflectiveOperationException | RuntimeException e) {
            return null;
        }
    }
    public static String getVersion() { return "1.0.2"; }
    public static boolean isAvailable() { return REMOVALS != null && BUILDING != null && SpawnLedger.available(); }
    public static String getDiagnostics() {
        return "targetZB=" + BuildInfo.TARGET_API + ", records=" + states.size() + ", native=" + isAvailable() + ", error=" + lastError;
    }
    public static String describeAt(int x, int y, int z) {
        if (IsoWorld.instance == null || IsoWorld.instance.getMetaGrid() == null) return "world unavailable";
        RoomDef room = IsoWorld.instance.getMetaGrid().getRoomAt(x, y, z);
        if (room == null) return "room=none";
        return "room=" + room.getIDString() + ", name=" + room.name + ", area=" + room.getArea()
            + ", buildingRooms=" + room.building.getRooms().size() + ", spawnCount=" + room.spawnCount;
    }
    public static void reset() {
        states.clear(); rotation = List.of(); cursor = 0; lastError = "";
    }

    /** Called synchronously after the original mod registers a room. */
    public static void protectAt(int x, int y, int z) {
        if (IsoWorld.instance == null || IsoWorld.instance.getMetaGrid() == null) return;
        RoomDef room = IsoWorld.instance.getMetaGrid().getRoomAt(x, y, z);
        if (room != null && ownName(room.name)) protectBuilding(room.building);
    }
    private static boolean ownName(String name) {
        return "aparosa_basementdig".equals(name) || "aparosa_basementdig_derelict".equals(name);
    }
    static void protectRoom(RoomDef room) {
        room.explored = true; room.doneSpawn = true; room.spawnCount = 0; room.indoorZombies = 0;
    }
    private static void protectBuilding(BuildingDef building) {
        if (building == null) return;
        for (RoomDef room : building.getRooms()) if (ownName(room.name)) protectRoom(room);
    }

    /** Parsing completes before changing the registry, including removed records. */
    public static boolean syncRecords(KahluaTable records) {
        try {
            Map<String, State> next = new LinkedHashMap<>();
            for (int i = 1; i <= records.len(); i++) {
                KahluaTable r = table(records.rawget((double) i));
                String key = string(r, "key"), name = string(r, "name");
                int z = number(r, "z");
                if (!ownName(name) || z >= 0 || z < -32) continue;
                List<Tile> tiles = expand(readRects(table(r.rawget("rects"))), MAX_TILES);
                if (tiles.isEmpty()) continue;
                State fresh = new State(key, z, name, tiles), old = states.get(key);
                if (old != null && old.shape.equals(fresh.shape)) {
                    fresh = old;
                } else if (old != null) {
                    fresh.previousTiles = new HashSet<>(old.tiles);
                    fresh.previousTiles.addAll(old.previousTiles);
                    fresh.applied = old.applied;
                }
                fresh.force = true; fresh.nextScan = 0;
                if (next.put(key, fresh) != null) throw new IllegalArgumentException("Duplicate basement key");
            }
            for (State old : states.values()) if (!next.containsKey(old.key)) removeTracked(old);
            states.clear(); states.putAll(next); rotation = List.copyOf(states.values()); cursor = 0;
            return true;
        } catch (Exception e) { report(e); return false; }
    }

    public static void tick() {
        if (!isAvailable() || rotation.isEmpty() || IsoWorld.instance == null || IsoWorld.instance.getCell() == null) return;
        int work = 0, visited = 0;
        long now = System.currentTimeMillis();
        while (visited++ < Math.min(4, rotation.size()) && work < 4096) {
            if (cursor >= rotation.size()) cursor = 0;
            State s = rotation.get(cursor++);
            if (now < s.nextScan) continue;
            try {
                if (s.force) {
                    List<List<Rect>> saved = loadPlan(s);
                    if (saved != null) {
                        if (!saved.equals(s.plan) || !stillApplied(s)) apply(s, saved);
                        s.force = false;
                    }
                }
                if (GameClient.client) { s.nextScan = now + 1000; continue; }
                byte[] edges = snapshot(s);
                if (edges == null) { s.nextScan = now + 2000; continue; }
                work += edges.length;
                s.nextScan = now + 750;
                if (!Arrays.equals(edges, s.observed)) {
                    s.observed = edges; s.changedAt = now;
                    continue;
                }
                if (now - s.changedAt < 500) continue;
                if (!s.force && stillApplied(s) && Arrays.equals(edges, s.processed)) continue;
                List<List<Rect>> plan = split(s.tiles, edges);
                if (s.force || !plan.equals(s.plan) || !stillApplied(s)) {
                    apply(s, plan);
                    savePlan(s, plan);
                    s.force = false;
                }
                s.processed = edges;
            } catch (Exception e) { s.nextScan = now + 10000; report(e); }
        }
    }

    /** Clients never calculate a replacement from their partial map. */
    public static void plansReceived() {
        if (!GameClient.client) return;
        for (State s : states.values()) { s.force = true; s.nextScan = 0; }
    }

    private static byte[] snapshot(State s) {
        IsoCell cell = IsoWorld.instance.getCell();
        byte[] flags = new byte[s.tiles.size()];
        for (int i = 0; i < s.tiles.size(); i++) {
            Tile t = s.tiles.get(i);
            IsoGridSquare sq = cell.getGridSquare(t.x(), t.y(), s.z);
            if (sq == null || sq.getChunk() == null) return null;
            flags[i] = edgesOf(sq);
        }
        return flags;
    }

    static byte edgesOf(IsoGridSquare sq) {
        // Match IsoRegions.calculateSquareFlags, including open door frames.
        int mask = 0;
        if (sq.has(IsoFlagType.cutN) || sq.has(IsoObjectType.doorFrN)) mask |= NORTH;
        if (!sq.has(IsoFlagType.WallSE) && (sq.has(IsoFlagType.cutW) || sq.has(IsoObjectType.doorFrW))) mask |= WEST;
        return (byte) mask;
    }

    private static boolean stillApplied(State s) {
        Tile t = s.tiles.get(0);
        RoomDef room = IsoWorld.instance.getMetaGrid().getRoomAt(t.x(), t.y(), s.z);
        return room != null && room.building == s.applied;
    }

    private static Set<BuildingDef> buildingsAt(State s) {
        Set<Tile> allowed = new HashSet<>(s.tiles); allowed.addAll(s.previousTiles);
        Set<BuildingDef> buildings = Collections.newSetFromMap(new IdentityHashMap<>());
        IsoMetaGrid grid = IsoWorld.instance.getMetaGrid();
        if (s.applied != null && grid.getBuildings().contains(s.applied)) buildings.add(s.applied);
        for (Tile t : allowed) {
            RoomDef room = grid.getRoomAt(t.x(), t.y(), s.z);
            if (room == null) continue;
            if (!ownName(room.name)) throw new IllegalStateException("Foreign room intersects basement; update deferred");
            buildings.add(room.building);
        }
        for (BuildingDef building : buildings) {
            if (building == null || !building.getEmptyOutside().isEmpty()) {
                throw new IllegalStateException("Mixed building; update deferred");
            }
            for (RoomDef room : building.getRooms()) {
                if (room.level != s.z || !ownName(room.name)) throw new IllegalStateException("Mixed building; update deferred");
                for (RoomDef.RoomRect r : room.getRects()) {
                    for (int y = r.getY(); y < r.getY() + r.getH(); y++) for (int x = r.getX(); x < r.getX() + r.getW(); x++) {
                        if (!allowed.contains(new Tile(x, y))) throw new IllegalStateException("Building extends outside basement; update deferred");
                    }
                }
            }
        }
        return buildings;
    }

    @SuppressWarnings("unchecked")
    private static void apply(State s, List<List<Rect>> plan) throws Exception {
        if (!coversExactly(s.tiles, plan)) throw new IllegalArgumentException("Invalid partition coverage");
        Set<BuildingDef> old = buildingsAt(s);
        BuildingRoomsEditor editor = new BuildingRoomsEditor();
        BREBuilding building = editor.createBuilding();
        for (List<Rect> rectangles : plan) {
            BRERoom room = building.createRoom(s.z);
            RoomDef seed = new RoomDef();
            seed.level = s.z; seed.name = s.name; protectRoom(seed);
            room.copyFrom(seed);
            for (Rect r : rectangles) room.addRectangle(r.x(), r.y(), r.w(), r.h());
        }
        if (!editor.isValid()) throw new IllegalStateException("Invalid editor: " + editor.getInvalidString());
        BuildingDef replacement = (BuildingDef) BUILDING.get(building);
        replacement.setUserDefined(false);
        // Take rollback copies before the native transaction clears old IsoRooms.
        BuildingRoomsEditor rollback = new BuildingRoomsEditor();
        for (BuildingDef b : old) rollback.copyExistingBuilding(b);
        SpawnLedger ledger = SpawnLedger.capture(old, s.tiles.get(0));
        // The public editor has no removal queue API. Use its existing transaction,
        // confined to verified basement buildings; never edit neighboring buildings.
        List<BuildingDef> removals = (List<BuildingDef>) REMOVALS.get(editor);
        removals.addAll(old);
        Map<BuildingDef, Boolean> oldFlags = new IdentityHashMap<>();
        for (BuildingDef b : old) { oldFlags.put(b, b.isUserDefined()); b.setUserDefined(true); }
        try { editor.applyChanges(false); }
        catch (RuntimeException failure) {
            List<BuildingDef> undo = (List<BuildingDef>) REMOVALS.get(rollback);
            if (IsoWorld.instance.getMetaGrid().getBuildings().contains(replacement)) undo.add(replacement);
            for (BuildingDef b : old) if (IsoWorld.instance.getMetaGrid().getBuildings().contains(b)) undo.add(b);
            try { rollback.applyChanges(false); }
            catch (RuntimeException recovery) { failure.addSuppressed(recovery); }
            for (Tile t : s.tiles) {
                RoomDef restored = IsoWorld.instance.getMetaGrid().getRoomAt(t.x(), t.y(), s.z);
                if (restored != null && ownName(restored.name)) restored.building.setUserDefined(false);
            }
            throw failure;
        }
        finally {
            for (Map.Entry<BuildingDef, Boolean> e : oldFlags.entrySet()) e.getKey().setUserDefined(e.getValue());
            ledger.restore();
        }
        Tile first = s.tiles.get(0);
        RoomDef root = IsoWorld.instance.getMetaGrid().getRoomAt(first.x(), first.y(), s.z);
        if (root == null || !ownName(root.name)) throw new IllegalStateException("New rooms missing from metagrid");
        s.applied = root.building;
        s.applied.setUserDefined(false);
        protectBuilding(s.applied);
        attachLoadedSquares(s);
        s.plan = plan; s.previousTiles = Set.of();
        System.out.println("[BasementRoomPartitions] " + s.key + " rooms=" + plan.size() + " tiles=" + s.tiles.size());
    }

    private static void attachLoadedSquares(State s) {
        IsoMetaGrid grid = IsoWorld.instance.getMetaGrid();
        IsoCell cell = IsoWorld.instance.getCell();
        Set<IsoRoom> rooms = Collections.newSetFromMap(new IdentityHashMap<>());
        for (Tile t : s.tiles) {
            IsoGridSquare sq = cell.getGridSquare(t.x(), t.y(), s.z);
            RoomDef def = grid.getRoomAt(t.x(), t.y(), s.z);
            if (sq == null || def == null) continue;
            IsoRoom room = def.getIsoRoom();
            if (room == null) continue;
            sq.setRoomID(def.id); sq.setRoom(room);
            if (sq.getChunk() != null) sq.getChunk().addSpawnedRoom(def.id);
            for (int i = 0; i < sq.getObjects().size(); i++) {
                if (sq.getObjects().get(i) instanceof IsoLightSwitch light && light.lightRoom) {
                    light.roomId = def.id;
                    if (!room.lightSwitches.contains(light)) room.lightSwitches.add(light);
                    if (light.isActivated()) def.lightsActive = true;
                }
            }
            rooms.add(room);
            sq.RecalcProperties();
        }
        for (IsoRoom room : rooms) {
            room.createLights(false);
            if (!GameServer.server) for (IsoRoomLight light : room.roomLights) {
                if (!cell.roomLights.contains(light)) cell.roomLights.add(light);
            }
            for (IsoLightSwitch light : room.lightSwitches) if (light.lightRoom && light.isActivated()) light.switchLight(true);
        }
    }

    @SuppressWarnings("unchecked")
    private static void removeTracked(State s) throws Exception {
        if (s.applied == null) return;
        if (!IsoWorld.instance.getMetaGrid().getBuildings().contains(s.applied)) return;
        BuildingRoomsEditor editor = new BuildingRoomsEditor();
        ((List<BuildingDef>) REMOVALS.get(editor)).add(s.applied);
        boolean flag = s.applied.isUserDefined();
        SpawnLedger ledger = SpawnLedger.capture(Set.of(s.applied), s.tiles.get(0));
        s.applied.setUserDefined(true);
        try { editor.applyChanges(false); }
        finally { s.applied.setUserDefined(flag); ledger.restore(); }
        if (!GameClient.client) {
            KahluaTable data = GlobalModData.instance.get(DATA_KEY);
            if (data != null) data.rawset(s.key, null);
        }
    }

    private static void savePlan(State s, List<List<Rect>> plan) {
        KahluaTable data = GlobalModData.instance.getOrCreate(DATA_KEY), entry = newTable(), groups = newTable();
        entry.rawset("shape", s.shape); entry.rawset("name", s.name); entry.rawset("z", (double) s.z);
        for (int i = 0; i < plan.size(); i++) {
            KahluaTable rects = newTable();
            for (int j = 0; j < plan.get(i).size(); j++) {
                Rect r = plan.get(i).get(j); KahluaTable value = newTable();
                value.rawset("x", (double) r.x()); value.rawset("y", (double) r.y());
                value.rawset("w", (double) r.w()); value.rawset("h", (double) r.h());
                rects.rawset((double) j + 1, value);
            }
            groups.rawset((double) i + 1, rects);
        }
        entry.rawset("rooms", groups); data.rawset(s.key, entry);
        if (GameServer.server) GlobalModData.instance.transmit(DATA_KEY);
    }

    private static List<List<Rect>> loadPlan(State s) {
        KahluaTable data = GlobalModData.instance.get(DATA_KEY);
        if (data == null || !(data.rawget(s.key) instanceof KahluaTable entry)) return null;
        if (!s.shape.equals(entry.rawget("shape"))) return null;
        KahluaTable groups = table(entry.rawget("rooms"));
        if (groups.len() > s.tiles.size()) throw new IllegalArgumentException("Too many rooms");
        List<List<Rect>> result = new ArrayList<>();
        for (int i = 1; i <= groups.len(); i++) result.add(readRects(table(groups.rawget((double) i))));
        if (!coversExactly(s.tiles, result)) throw new IllegalArgumentException("Stored partition does not cover basement");
        return List.copyOf(result);
    }

    private static KahluaTable newTable() { return LuaManager.platform.newTable(); }
    private static KahluaTable table(Object value) {
        if (!(value instanceof KahluaTable table)) throw new IllegalArgumentException("Expected table");
        return table;
    }
    private static String string(KahluaTable table, String key) {
        if (!(table.rawget(key) instanceof String value)) throw new IllegalArgumentException("Expected string: " + key);
        return value;
    }
    private static int number(KahluaTable table, String key) {
        Object value = table.rawget(key);
        if (!(value instanceof Number n) || !Double.isFinite(n.doubleValue()) || n.doubleValue() != n.intValue()) {
            throw new IllegalArgumentException("Expected integer: " + key);
        }
        return n.intValue();
    }
    private static List<Rect> readRects(KahluaTable table) {
        if (table.len() > MAX_TILES) throw new IllegalArgumentException("Too many rectangles");
        List<Rect> result = new ArrayList<>();
        for (int i = 1; i <= table.len(); i++) {
            KahluaTable r = table(table.rawget((double) i));
            result.add(new Rect(number(r, "x"), number(r, "y"), number(r, "w"), number(r, "h")));
        }
        return List.copyOf(result);
    }
    private static String shapeOf(int z, String name, List<Tile> tiles) {
        try {
            MessageDigest hash = MessageDigest.getInstance("SHA-256");
            ByteBuffer buf = ByteBuffer.allocate(12); buf.putInt(z).putInt(tiles.size());
            hash.update(buf.array(), 0, 8);
            hash.update(name.getBytes(java.nio.charset.StandardCharsets.UTF_8));
            for (Tile t : tiles) { buf.clear(); buf.putInt(t.x()).putInt(t.y()); hash.update(buf.array(), 0, 8); }
            return HexFormat.of().formatHex(hash.digest());
        } catch (java.security.NoSuchAlgorithmException e) { throw new IllegalStateException(e); }
    }
    private static void report(Exception e) {
        String message = e.getClass().getSimpleName() + ": " + e.getMessage();
        if (!message.equals(lastError)) System.out.println("[BasementRoomPartitions] " + message);
        lastError = message;
    }
}
