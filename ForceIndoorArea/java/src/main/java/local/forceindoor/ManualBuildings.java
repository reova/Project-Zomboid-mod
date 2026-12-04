package local.forceindoor;

import java.util.*;
import zombie.iso.*;

public final class ManualBuildings {
    private static final class Query { int removal; }
    private static final ThreadLocal<Query> queries = ThreadLocal.withInitial(Query::new);
    private ManualBuildings() {}
    public static void beginRemoval() { queries.get().removal++; }
    public static void endRemoval() { Query q=queries.get(); if(q.removal>0) q.removal--; }
    public static boolean userDefined(BuildingDef building, boolean original) {
        if (!isManual(building)) return original;
        Query q=queries.get();
        if (q.removal>0) return false;
        return original;
    }
    public static boolean isManual(BuildingDef building) {
        if(building==null || building.getRooms().isEmpty() || !building.getEmptyOutside().isEmpty()) return false;
        for(RoomDef room:building.getRooms()) if(!Native.ROOM.equals(room.name)) return false;
        return true;
    }
    static boolean playerBuilt(BuildingDef building, List<BuildingDef> neighbors) {
        boolean playerBuilt=false;
        for (BuildingDef neighbor : neighbors) {
            if (neighbor==building || isManual(neighbor) || building.isBasement()!=neighbor.isBasement()) continue;
            // The original dynamic-room mapper compares footprints across all floors.
            if (!building.isAdjacent(neighbor,true) && !building.overlaps(neighbor,true)) continue;
            if (!neighbor.isUserDefined()) return false;
            playerBuilt=true;
        }
        return playerBuilt;
    }
    private static ArrayList<BuildingDef> neighbors(BuildingDef building) {
        ArrayList<BuildingDef> neighbors=new ArrayList<>();
        IsoMetaGrid grid=IsoWorld.instance.getMetaGrid();
        int x=building.x-1,y=building.y-1,w=building.getW()+2,h=building.getH()+2;
        for(int cy=Math.floorDiv(y,256);cy<=Math.floorDiv(y+h-1,256);cy++)
            for(int cx=Math.floorDiv(x,256);cx<=Math.floorDiv(x+w-1,256);cx++) {
                IsoMetaCell cell=grid.getCellData(cx,cy);
                if(cell!=null) cell.getBuildingsIntersecting(x,y,w,h,neighbors);
            }
        return neighbors;
    }
    static boolean playerBuilt(BuildingDef building) {
        return playerBuilt(building,neighbors(building));
    }
    static BuildingDef host(BuildingDef building) {
        BuildingDef selected=null;
        for(BuildingDef neighbor:neighbors(building)) {
            if(neighbor==building || isManual(neighbor) || building.isBasement()!=neighbor.isBasement()) continue;
            boolean touches=false;
            for(RoomDef room:neighbor.rooms) if(!Native.ROOM.equals(room.name))
                for(RoomDef candidate:building.rooms) if(candidate.isAdjacent(room) || candidate.overlaps(room)) touches=true;
            if(!touches) continue;
            if(selected==null || selected.isUserDefined() && !neighbor.isUserDefined()) selected=neighbor;
        }
        return selected;
    }
    public static void registerPendingNeighbor(Object source) {
        BuildingDef pending=(BuildingDef)source;
        if(pending==null || isManual(pending) || !pending.isUserDefined()) return;
        for(BuildingDef building:neighbors(pending)) if(isManual(building)) {
            ArrayList<BuildingDef> candidates=neighbors(building);
            candidates.add(pending);
            building.setUserDefined(playerBuilt(building,candidates));
        }
    }
}
