package local.forceindoor;

import java.lang.reflect.*;
import java.util.*;
import java.util.function.Consumer;
import zombie.buildingRooms.*;
import zombie.iso.*;
import zombie.iso.areas.isoregion.IsoRegions;
import zombie.iso.areas.isoregion.regions.IsoWorldRegion;

final class RoomEdits {
    record Change(BuildingDef source,List<RoomDef> rooms,List<RoomDef> outside,boolean playerBuilt) {}
    private RoomEdits() {}
    private static BuildingDef prepare(BuildingRoomsEditor editor,Change change) throws IllegalAccessException {
        if(change.rooms.isEmpty() && change.outside.isEmpty()) return null;
        BREBuilding edit=editor.createBuilding();
        BuildingDef result=(BuildingDef)Native.BUILDING.get(edit);
        if(change.source!=null) for(Field field:BuildingDef.class.getDeclaredFields()) {
            if(Modifier.isStatic(field.getModifiers()) || field.getName().startsWith("collapseRect")
                || Set.of("rooms","emptyoutside","overlappedChunks","roofRoomId","minLevel","maxLevel").contains(field.getName())) continue;
            field.setAccessible(true); field.set(result,field.get(change.source));
        }
        for(RoomDef room:change.rooms) edit.createRoom(room.level).copyFrom(room);
        for(RoomDef room:change.outside) edit.createRoom(room.level).copyFrom(room);
        // Validation uses editor copies; metadata retains the existing room objects and their state.
        result.rooms.clear(); result.rooms.addAll(change.rooms);
        result.emptyoutside.clear(); result.emptyoutside.addAll(change.outside);
        result.setUserDefined(change.playerBuilt);
        return result;
    }
    @SuppressWarnings("unchecked")
    static List<BuildingDef> run(Area bounds,List<Change> changes,boolean loading,Consumer<Exception> recoveryFailed) throws Exception {
        BuildingRoomsEditor editor=new BuildingRoomsEditor();
        List<BuildingDef> removals=(List<BuildingDef>)Native.REMOVALS.get(editor);
        List<Change> originals=new ArrayList<>();
        List<BuildingDef> replacements=new ArrayList<>();
        for(Change change:changes) {
            if(change.source!=null) {
                removals.add(change.source);
                originals.add(new Change(change.source,List.copyOf(change.source.rooms),List.copyOf(change.source.emptyoutside),change.source.isUserDefined()));
            }
            replacements.add(prepare(editor,change));
        }
        if(!editor.isValid()) throw new IllegalArgumentException("data");
        List<IsoMetaCell> destinations=new ArrayList<>();
        for(Change change:changes) {
            int x=Integer.MAX_VALUE,y=Integer.MAX_VALUE;
            for(RoomDef room:change.rooms) { x=Math.min(x,room.x); y=Math.min(y,room.y); }
            for(RoomDef room:change.outside) { x=Math.min(x,room.x); y=Math.min(y,room.y); }
            if(x!=Integer.MAX_VALUE) {
                IsoMetaCell cell=IsoWorld.instance.getMetaGrid().getCellData(Math.floorDiv(x,256),Math.floorDiv(y,256));
                if(cell!=null) destinations.add(cell);
            }
        }
        RoomLedger ledger=RoomLedger.capture(bounds,removals,destinations);
        Map<BuildingDef,Boolean> flags=new IdentityHashMap<>();
        for(BuildingDef building:removals) { flags.put(building,building.isUserDefined()); building.setUserDefined(true); }
        try {
            RoomTransaction.run(()->{
                editor.applyChanges(loading);
                if(!loading) { ledger.restore(); Native.refresh(bounds); }
                for(int i=0;i<changes.size();i++) replaceRegions(changes.get(i).source,replacements.get(i));
            },()->{
                BuildingRoomsEditor undo=new BuildingRoomsEditor();
                List<BuildingDef> undoRemovals=(List<BuildingDef>)Native.REMOVALS.get(undo);
                for(BuildingDef building:replacements) if(installed(building)) {
                    building.setUserDefined(true); undoRemovals.add(building);
                }
                for(Change original:originals) prepare(undo,original);
                undo.applyChanges(loading);
                if(!loading) { ledger.restore(); Native.refresh(bounds); }
            },recoveryFailed);
        } finally {
            for(var flag:flags.entrySet()) flag.getKey().setUserDefined(flag.getValue());
        }
        return replacements;
    }
    private static boolean installed(BuildingDef building) {
        if(building==null) return false;
        IsoMetaGrid grid=IsoWorld.instance.getMetaGrid();
        if(grid.buildings.contains(building)) return true;
        IsoMetaCell cell=grid.getCellData(building.getCellX(),building.getCellY());
        if(cell!=null && cell.buildings.contains(building)) return true;
        for(RoomDef room:building.rooms) if(room.building==building && grid.getRoomDefByID(room.id)==room) return true;
        return false;
    }
    private static void replaceRegions(BuildingDef old,BuildingDef replacement) {
        if(old==null || replacement==null) return;
        for(RoomDef room:old.rooms) if(!Native.ROOM.equals(room.name)) for(RoomDef.RoomRect rect:room.rects) {
            try {
                if(IsoRegions.getIsoWorldRegion(rect.x,rect.y,room.level) instanceof IsoWorldRegion region && region.getBuildingDef()==old)
                    region.setBuildingDef(replacement);
            } catch(NullPointerException notInitialized) { return; }
        }
    }
}
