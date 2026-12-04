package local.forceindoor;

import java.lang.reflect.Field;
import java.util.*;
import me.zed_0xff.zombie_buddy.Exposer;
import se.krka.kahlua.vm.KahluaTable;
import zombie.Lua.LuaManager;
import zombie.buildingRooms.*;
import zombie.iso.*;
import zombie.network.GameClient;
import zombie.network.GameServer;
import zombie.characters.IsoPlayer;

@Exposer.LuaClass(name = "ForceIndoorArea.Native")
public final class Native {
    static final String ROOM = "forceindoorarea";
    static final Field REMOVALS = field(BuildingRoomsEditor.class, "preEditBuildings");
    static final Field BUILDING = field(BREBuilding.class, "buildingDef");
    private static final List<Entry> entries = new ArrayList<>();
    private static String error = "";
    private static boolean reloadRequired;
    private static final boolean[] highlightsVisible = new boolean[4];
    private static boolean overlayFailed;
    private static boolean overlayLogged;
    private record Entry(Area bounds, List<Area> parts, List<RoomDef> rooms) {}
    private static boolean synchronizing;
    private Native() {}
    private static Field field(Class<?> type, String name) {
        try { Field f = type.getDeclaredField(name); f.setAccessible(true); return f; }
        catch (ReflectiveOperationException e) { return null; }
    }
    public static boolean isAvailable() { return !reloadRequired && REMOVALS != null && BUILDING != null && RoomLedger.available(); }
    public static String getError() { return error; }
    public static int getCount() { return entries.size(); }
    public static void synchronizeAutomaticNeighbors() {
        if (synchronizing || reloadRequired || entries.isEmpty() || IsoWorld.instance == null || grid() == null) return;
        synchronizing=true;
        try {
            for(int i=0;i<entries.size();i++) {
                Entry entry=entries.get(i);
                List<RoomDef> live=new ArrayList<>();
                for(RoomDef room:entry.rooms) if(live(room)) live.add(room);
                List<Area> missing=entry.bounds.carve((x,y)->Area.selected(entry.parts,x,y,entry.bounds.z()) && grid().getRoomAt(x,y,entry.bounds.z())==null);
                if(!missing.isEmpty()) live.addAll(register(entry.bounds,missing).rooms);
                entries.set(i,new Entry(entry.bounds,entry.parts,List.copyOf(live)));
            }
            attachExistingRooms();
            for(Entry entry:entries) refresh(entry.bounds);
        } catch (Exception failure) {
            System.out.println("[ForceIndoorArea] Automatic room synchronization failed: " + failure);
            failure.printStackTrace(System.out);
        } finally { synchronizing=false; }
    }
    public static void reset() {
        entries.clear(); error = ""; reloadRequired = false; overlayFailed = false; synchronizing=false;
        Arrays.fill(highlightsVisible, false);
    }
    public static void setHighlightsVisible(int player, boolean visible) {
        if (player >= 0 && player < highlightsVisible.length) {
            if (highlightsVisible[player] != visible) {
                overlayLogged = false;
                System.out.println("[ForceIndoorArea] Overlay " + (visible ? "shown" : "hidden")
                    + " player=" + player + " records=" + entries.size() + " renderer=" + PersistentHighlights.available());
            }
            highlightsVisible[player] = visible;
        }
    }
    public static void renderOverlay() {
        if (overlayFailed || !PersistentHighlights.available()) return;
        boolean active = false;
        for (boolean visible : highlightsVisible) active |= visible;
        if (!active && !PersistentHighlights.hasOwned()) return;
        try {
            List<PersistentHighlights.Paint> paints = new ArrayList<>();
            if (isAvailable() && !GameClient.client && !GameServer.server) {
                for (int player = 0; player < highlightsVisible.length; player++) {
                    IsoPlayer character = IsoPlayer.players[player];
                    if (!highlightsVisible[player] || character == null) continue;
                    int px = (int) Math.floor(character.getX()), py = (int) Math.floor(character.getY());
                    int z = (int) Math.floor(character.getZ());
                    for (int i = 0; i < entries.size(); i++) {
                        int color = (i + 1) % 3;
                        float r = color == 0 ? 0.25f : (color == 1 ? 0.2f : 0.95f);
                        float g = color == 1 ? 0.9f : 0.75f;
                        float b = color == 0 ? 1f : (color == 1 ? 0.4f : 0.2f);
                        for (Area part : entries.get(i).parts) {
                            int x1 = Math.max(part.x(), px - 80), y1 = Math.max(part.y(), py - 80);
                            int x2 = Math.min(part.x() + part.w(), px + 81), y2 = Math.min(part.y() + part.h(), py + 81);
                            if (part.z() == z && x2 > x1 && y2 > y1)
                                paints.add(new PersistentHighlights.Paint(player, new Area(x1, y1, x2 - x1, y2 - y1, z), r, g, b));
                        }
                    }
                }
            }
            PersistentHighlights.submit(paints);
            if (active && !overlayLogged) {
                System.out.println("[ForceIndoorArea] Overlay submitted parts=" + paints.size() + " records=" + entries.size());
                overlayLogged = true;
            }
        } catch (Exception failure) {
            overlayFailed = true;
            System.out.println("[ForceIndoorArea] Overlay disabled: " + failure);
            failure.printStackTrace(System.out);
        }
    }
    private static IsoMetaGrid grid() { return IsoWorld.instance.getMetaGrid(); }
    private static boolean installed(BuildingDef building) {
        if (grid().getBuildings().contains(building)) return true;
        IsoMetaCell cell = grid().getCellData(building.getCellX(), building.getCellY());
        if (cell == null) return false;
        if (cell.buildings.contains(building)) return true;
        for (RoomDef room : building.getRooms()) if (cell.roomList.contains(room)) return true;
        return false;
    }
    private static void ready() {
        if (!isAvailable()) throw new IllegalStateException("bridge");
        if (GameClient.client || GameServer.server) throw new IllegalStateException("multiplayer");
        if (IsoWorld.instance == null || grid() == null || IsoWorld.instance.getCell() == null)
            throw new IllegalStateException("world");
    }
    private static boolean fail(Exception e) {
        error = e.getMessage() == null ? e.toString() : e.getMessage();
        System.out.println("[ForceIndoorArea] " + e);
        if (!(e instanceof IllegalArgumentException)) e.printStackTrace(System.out);
        return false;
    }
    public static int findAt(int x, int y, int z) {
        for (int i = entries.size() - 1; i >= 0; i--)
            if (Area.selected(entries.get(i).parts, x, y, z)) return i + 1;
        return 0;
    }
    public static int recoverOrphans() {
        try {
            ready();
            Set<RoomDef> tracked = Collections.newSetFromMap(new IdentityHashMap<>());
            int total = 0, recovered = 0;
            for (Entry e : entries) { tracked.addAll(e.rooms); total += e.bounds.w() * e.bounds.h(); }
            for (BuildingDef building : grid().getBuildings()) {
                if (tracked.containsAll(building.rooms) || entries.size() >= 64) continue;
                RoomRecovery.Plan plan = RoomRecovery.plan(building);
                if (plan == null || total + plan.bounds().w() * plan.bounds().h() > 65536) continue;
                boolean overlaps = false;
                for (Area part : plan.parts()) for (Entry e : entries) for (Area existing : e.parts)
                    if (part.overlaps(existing)) overlaps = true;
                if (overlaps) continue;
                entries.add(new Entry(plan.bounds(), plan.parts(), List.copyOf(building.rooms)));
                total += plan.bounds().w() * plan.bounds().h(); recovered++;
            }
            if (recovered > 0) System.out.println("[ForceIndoorArea] Recovered " + recovered + " untracked manual buildings");
            return recovered;
        } catch (Exception e) { fail(e); return -1; }
    }
    public static boolean eraseAt(int x, int y, int z) {
        try {
            ready();
            int index = findAt(x, y, z);
            if (index == 0) throw new IllegalArgumentException("missing");
            if (IsoWorld.instance.getCell().getGridSquare(x, y, z) == null)
                throw new IllegalArgumentException("unloaded");
            RoomDef room = grid().getRoomAt(x, y, z);
            if (room == null || !ROOM.equals(room.name)) throw new IllegalArgumentException("conflict");
            Entry old = entries.get(index - 1);
            List<Area> remaining = old.bounds.without(old.parts, x, y, z);
            if (!remove(index)) return false;
            if (remaining.isEmpty()) return true;
            // Both native edits run synchronously. Save the new shape only on success.
            try { entries.add(index - 1, register(old.bounds, remaining)); }
            catch (Exception failure) {
                try { entries.add(index - 1, register(old.bounds, old.parts)); }
                catch (Exception recovery) { reloadRequired = true; failure.addSuppressed(recovery); }
                throw failure;
            }
            error = ""; return true;
        } catch (Exception e) { return fail(e); }
    }
    public static boolean add(int x1, int y1, int x2, int y2, int z) {
        try {
            ready();
            Area a = new Area(Math.min(x1, x2), Math.min(y1, y2), Math.abs(x2 - x1) + 1, Math.abs(y2 - y1) + 1, z);
            if (entries.size() >= 64 || entries.stream().mapToInt(e -> e.bounds.w() * e.bounds.h()).sum() + a.w() * a.h() > 65536)
                throw new IllegalArgumentException("limit");
            for (Entry e : entries) for (Area part : e.parts)
                if (a.overlaps(part)) throw new IllegalArgumentException("overlap");
            for (int y = a.y(); y < a.y() + a.h(); y++) for (int x = a.x(); x < a.x() + a.w(); x++)
                if (IsoWorld.instance.getCell().getGridSquare(x, y, z) == null) throw new IllegalArgumentException("unloaded");
            List<Area> parts = a.carve((x, y) -> grid().getRoomAt(x, y, z) == null);
            if (parts.isEmpty()) throw new IllegalArgumentException("inside");
            entries.add(register(a, parts)); error = ""; return true;
        } catch (Exception e) { return fail(e); }
    }
    static RoomDef seed(int z) {
        RoomDef r = new RoomDef();
        r.name = ROOM; r.level = z; r.explored = true; r.doneSpawn = true;
        r.spawnCount = 0; r.indoorZombies = 0;
        return r;
    }
    private static boolean live(RoomDef room) {
        return room!=null && ROOM.equals(room.name) && grid().getRoomDefByID(room.id)==room;
    }
    private static final class Edit {
        final BuildingDef source;
        final List<RoomDef> rooms;
        final List<RoomDef> outside;
        final boolean playerBuilt;
        Edit(BuildingDef source) {
            this.source=source;
            rooms=source==null?new ArrayList<>():new ArrayList<>(source.rooms);
            outside=source==null?List.of():List.copyOf(source.emptyoutside);
            playerBuilt=source!=null && source.isUserDefined();
        }
        RoomEdits.Change change() { return new RoomEdits.Change(source,List.copyOf(rooms),outside,playerBuilt); }
    }
    private static Edit edit(Map<BuildingDef,Edit> edits,BuildingDef source) {
        return edits.computeIfAbsent(source,Edit::new);
    }
    private static BuildingDef probe(Collection<RoomDef> rooms) {
        BuildingDef building=new BuildingDef(); building.rooms.addAll(rooms); building.CalculateBounds(new ArrayList<>());
        return building;
    }
    private static Entry register(Area bounds,List<Area> parts) throws Exception {
        Map<String,List<Area>> groups=new LinkedHashMap<>();
        for(Area part:parts) {
            if(part.z()!=bounds.z() || !bounds.contains(part.x(),part.y(),part.z())
                    || !bounds.contains(part.x()+part.w()-1,part.y()+part.h()-1,part.z())) throw new IllegalArgumentException("data");
            if(part.x()/256!=(part.x()+part.w()-1)/256 || part.y()/256!=(part.y()+part.h()-1)/256) throw new IllegalArgumentException("data");
            for(int y=part.y();y<part.y()+part.h();y++) for(int x=part.x();x<part.x()+part.w();x++)
                if(grid().getRoomAt(x,y,part.z())!=null) throw new IllegalArgumentException("conflict");
            groups.computeIfAbsent(part.x()/256+":"+part.y()/256,k->new ArrayList<>()).add(part);
        }
        List<RoomDef> added=new ArrayList<>(); List<RoomEdits.Change> changes=new ArrayList<>();
        Map<BuildingDef,Edit> edits=new LinkedHashMap<>();
        for(List<Area> group:groups.values()) {
            Area first=group.get(0);
            if(grid().getCellData(first.x()/256,first.y()/256)==null) throw new IllegalArgumentException("map");
            RoomDef room=seed(bounds.z());
            for(Area part:group) room.rects.add(new RoomDef.RoomRect(part.x(),part.y(),part.w(),part.h()));
            room.CalculateBounds();
            BuildingDef host=ManualBuildings.host(probe(List.of(room)));
            if(host==null) changes.add(new RoomEdits.Change(null,List.of(room),List.of(),false));
            else edit(edits,host).rooms.add(room);
            added.add(room);
        }
        for(Edit edit:edits.values()) changes.add(edit.change());
        RoomEdits.run(bounds,changes,false,recovery->reloadRequired=true);
        long attached=added.stream().filter(room->!ManualBuildings.isManual(room.building)).count();
        System.out.println("[ForceIndoorArea] Registered "+bounds+" attached-rooms="+attached+" standalone-rooms="+(added.size()-attached));
        return new Entry(bounds,List.copyOf(parts),List.copyOf(added));
    }
    private static void attachExistingRooms() throws Exception {
        Map<BuildingDef,Edit> edits=new LinkedHashMap<>(); List<RoomEdits.Change> standalone=new ArrayList<>();
        Area bounds=null;
        for(Entry entry:entries) for(RoomDef room:entry.rooms) if(live(room)) {
            BuildingDef owner=room.building;
            BuildingDef host=ManualBuildings.host(probe(List.of(room)));
            if(host==owner) continue;
            if(host==null && ManualBuildings.isManual(owner)) { owner.setUserDefined(false); continue; }
            edit(edits,owner).rooms.remove(room);
            if(host==null) standalone.add(new RoomEdits.Change(null,List.of(room),List.of(),false));
            else edit(edits,host).rooms.add(room);
            if(bounds==null) bounds=entry.bounds;
        }
        if(bounds==null) return;
        List<RoomEdits.Change> changes=new ArrayList<>(standalone);
        for(Edit edit:edits.values()) changes.add(edit.change());
        RoomEdits.run(bounds,changes,false,recovery->reloadRequired=true);
        System.out.println("[ForceIndoorArea] Updated manual room building ownership");
    }
    public static boolean remove(int index) {
        try {
            ready();
            if(index<1 || index>entries.size()) throw new IllegalArgumentException("missing");
            Entry entry=entries.get(index-1); Map<BuildingDef,Edit> edits=new LinkedHashMap<>();
            for(RoomDef room:entry.rooms) if(live(room)) edit(edits,room.building).rooms.remove(room);
            if(!edits.isEmpty()) {
                List<RoomEdits.Change> changes=new ArrayList<>();
                for(Edit edit:edits.values()) changes.add(edit.change());
                RoomEdits.run(entry.bounds,changes,false,recovery->reloadRequired=true);
            }
            entries.remove(index-1); error=""; return true;
        } catch(Exception failure) { return fail(failure); }
    }
    static void refresh(Area a) {
        for (int y = a.y(); y < a.y() + a.h(); y++) for (int x = a.x(); x < a.x() + a.w(); x++) {
            IsoGridSquare square = IsoWorld.instance.getCell().getGridSquare(x, y, a.z());
            if (square == null) continue;
            RoomDef def = grid().getRoomAt(x, y, a.z());
            square.setRoomID(def == null ? -1L : def.id);
            square.setRoom(def == null ? null : def.getIsoRoom());
            if (def != null && ROOM.equals(def.name)) square.getChunk().addSpawnedRoom(def.id);
            square.RecalcProperties(); square.invalidateRenderChunkLevel(2112L);
        }
    }
    private static KahluaTable table() { return LuaManager.platform.newTable(); }
    private static KahluaTable encode(Area a) {
        KahluaTable t = table();
        t.rawset("x", (double) a.x()); t.rawset("y", (double) a.y()); t.rawset("z", (double) a.z());
        t.rawset("w", (double) a.w()); t.rawset("h", (double) a.h()); return t;
    }
    private static int number(KahluaTable t, String key) {
        Object value = t.rawget(key);
        if (!(value instanceof Number n) || !Double.isFinite(n.doubleValue()) || n.doubleValue() != n.intValue())
            throw new IllegalArgumentException("data");
        return n.intValue();
    }
    private static Area decode(Object obj) {
        if (!(obj instanceof KahluaTable t)) throw new IllegalArgumentException("data");
        return new Area(number(t, "x"), number(t, "y"), number(t, "w"), number(t, "h"), number(t, "z"));
    }
    public static KahluaTable exportRecords() {
        KahluaTable records = table();
        for (int i = 0; i < entries.size(); i++) {
            Entry e = entries.get(i); KahluaTable r = encode(e.bounds), parts = table();
            for (int j = 0; j < e.parts.size(); j++) parts.rawset((double) j + 1, encode(e.parts.get(j)));
            r.rawset("parts", parts); records.rawset((double) i + 1, r);
        }
        return records;
    }
    public static boolean loadRecords(KahluaTable records) {
        if (!entries.isEmpty()) return fail(new IllegalStateException("loaded"));
        try {
            ready();
            if (records.len() > 64) throw new IllegalArgumentException("limit");
            List<Area> bounds = new ArrayList<>(); List<List<Area>> plans = new ArrayList<>(); int total = 0;
            Set<String> allTiles = new HashSet<>();
            for (int i = 1; i <= records.len(); i++) {
                KahluaTable record = (KahluaTable) records.rawget((double) i);
                Area a = decode(record); total += a.w() * a.h();
                if (total > 65536) throw new IllegalArgumentException("limit");
                bounds.add(a);
                if (!(record.rawget("parts") instanceof KahluaTable p) || p.len() < 1 || p.len() > a.w() * a.h())
                    throw new IllegalArgumentException("data");
                List<Area> parts = new ArrayList<>(); Set<String> occupied = new HashSet<>();
                for (int j = 1; j <= p.len(); j++) {
                    Area part = decode(p.rawget((double) j));
                    if (part.z() != a.z() || !a.contains(part.x(), part.y(), part.z())
                            || !a.contains(part.x() + part.w() - 1, part.y() + part.h() - 1, part.z()))
                        throw new IllegalArgumentException("data");
                    for (int y = part.y(); y < part.y() + part.h(); y++) for (int x = part.x(); x < part.x() + part.w(); x++)
                        if (!occupied.add(x + ":" + y) || !allTiles.add(part.z() + ":" + x + ":" + y))
                            throw new IllegalArgumentException("data");
                    parts.add(part);
                }
                plans.add(parts);
            }
            for (int i = 0; i < bounds.size(); i++) entries.add(register(bounds.get(i), plans.get(i)));
            error = ""; return true;
        } catch (Exception e) {
            // Roll back a partially restored list without overwriting the saved records.
            while (!entries.isEmpty()) if (!remove(entries.size())) break;
            return fail(e);
        }
    }
}
