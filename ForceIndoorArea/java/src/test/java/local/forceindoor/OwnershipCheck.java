package local.forceindoor;

import java.lang.reflect.*;
import java.util.*;
import net.bytebuddy.ByteBuddy;
import net.bytebuddy.asm.Advice;
import net.bytebuddy.dynamic.loading.ClassReloadingStrategy;
import static net.bytebuddy.matcher.ElementMatchers.named;
import zombie.buildingRooms.BuildingRoomsEditor;
import zombie.iso.*;
import zombie.iso.fboRenderChunk.FBORenderCutaways;

final class OwnershipCheck {
    public static final class Failure {
        public static boolean armed;
        public static boolean forceLoading;
        @Advice.OnMethodEnter
        public static void enter(@Advice.Argument(value=0,readOnly=false) boolean loading) { if(forceLoading) loading=true; }
        @Advice.OnMethodExit
        public static void exit() { if(armed) { armed=false; throw new IllegalStateException("injected metadata edit failure"); } }
    }
    private static int checks;
    private static void check(boolean value,String label) { if(!value) throw new AssertionError(label); checks++; }
    private static void set(Object object,String name,Object value) throws Exception {
        Field field=object.getClass().getDeclaredField(name); field.setAccessible(true); field.set(object,value);
    }
    private static Object allocate(Class<?> type) throws Exception {
        Field field=Class.forName("sun.misc.Unsafe").getDeclaredField("theUnsafe"); field.setAccessible(true);
        Object unsafe=field.get(null); return unsafe.getClass().getMethod("allocateInstance",Class.class).invoke(unsafe,type);
    }
    private static RoomDef room(String name,int x,int y,int w,int h,int z) {
        RoomDef room=Native.seed(z); room.name=name; room.rects.add(new RoomDef.RoomRect(x,y,w,h)); room.CalculateBounds(); return room;
    }
    static int run() throws Exception {
        IsoMetaGrid grid=new IsoMetaGrid(); IsoMetaCell cell=new IsoMetaCell(0,0);
        grid.minX=grid.minY=grid.maxX=grid.maxY=0;
        set(grid,"width",1); set(grid,"height",1); set(grid,"grid",new IsoMetaCell[][]{{cell}}); set(IsoWorld.instance,"metaGrid",grid);
        IsoWorld.instance.currentCell=(IsoCell)allocate(IsoCell.class);
        IsoChunkMap ignored=(IsoChunkMap)allocate(IsoChunkMap.class); ignored.ignore=true;
        set(IsoWorld.instance.currentCell,"chunkMap",new IsoChunkMap[]{ignored,ignored,ignored,ignored});
        zombie.characters.IsoPlayer.numPlayers=0;
        Area bounds=new Area(32,32,8,2,0);
        RoomDef real=room("kitchen",32,34,8,8,0); real.explored=false; real.doneSpawn=false; real.spawnCount=7;
        RoomDef upstairs=room("bedroom",32,34,8,8,1);
        BuildingDef host=RoomEdits.run(bounds,List.of(new RoomEdits.Change(null,List.of(real,upstairs),List.of(),false)),true,e->{throw new AssertionError(e);}).get(0);
        host.setKeyId(7654321); host.alarmed=true; host.hasBeenVisited=false;
        host.collapseRectX=32; host.collapseRectY=34; host.collapseRectX2=40; host.collapseRectY2=42;
        RoomDef manual=room(Native.ROOM,32,32,8,2,0);
        BuildingDef probe=new BuildingDef(); probe.rooms.add(manual); probe.CalculateBounds(new ArrayList<>());
        check(ManualBuildings.host(probe)==host,"registration chooses the adjacent actual building");
        IsoGridSquare upper=new IsoGridSquare(null,null,34,32,1);
        IsoChunk chunk=(IsoChunk)allocate(IsoChunk.class); chunk.wx=4; chunk.wy=4;
        set(chunk,"minLevel",0); set(chunk,"maxLevel",1);
        set(chunk,"cutawayData",new FBORenderCutaways.ChunkLevelsData(chunk));
        set(chunk,"squares",new IsoGridSquare[][]{new IsoGridSquare[64],new IsoGridSquare[64]}); upper.chunk=chunk;
        upper.associatedBuilding=probe;
        Object cutaways=FBORenderCutaways.getInstance();
        Field players=cutaways.getClass().getDeclaredField("perPlayerData"); players.setAccessible(true);
        Object player=((Object[])players.get(cutaways))[0];
        Field collapse=player.getClass().getDeclaredField("buildingsToCollapse"); collapse.setAccessible(true);
        Object collapseData=collapse.get(player); Field list=collapseData.getClass().getDeclaredField("buildingsToCollapse"); list.setAccessible(true);
        @SuppressWarnings("unchecked") List<BuildingDef> collapsed=(List<BuildingDef>)list.get(collapseData);
        collapsed.add(host);
        check(FBORenderCutaways.getInstance().shouldRenderBuildingSquare(0,upper),"an independent manual building is not collapsed with its neighbor");
        BuildingDef joined=RoomEdits.run(bounds,List.of(new RoomEdits.Change(host,List.of(real,upstairs,manual),List.of(),false)),true,e->{throw new AssertionError(e);}).get(0);
        check(real.building==joined && manual.building==joined && upstairs.building==joined,"real, manual and upper rooms share one building definition");
        check(joined.rooms.contains(real) && !real.explored && !real.doneSpawn && real.spawnCount==7,"existing room objects and spawning state are preserved");
        check(joined.getKeyId()==7654321 && joined.alarmed && !joined.hasBeenVisited,"original building lock and visit state are preserved");
        check(joined.collapseRectX==-1 && joined.collapseRectY==-1,"derived building bounds are recalculated after room attachment");
        check(grid.getRoomAt(34,32,0)==manual,"native room lookup retains manual bounds");
        upper.associatedBuilding=grid.getAssociatedBuildingAt(34,32);
        check(upper.associatedBuilding==joined,"upper floor associates with the same real building");
        collapsed.clear(); collapsed.add(joined);
        check(!FBORenderCutaways.getInstance().shouldRenderBuildingSquare(0,upper),"native rendering hides the upper area when its adjacent real building is collapsed");
        check(cell.rooms.get(real.id)==real && cell.rooms.get(manual.id)==manual,"room ID maps retain exact object ownership");
        check(grid.getRemovedBuildings().isEmpty(),"editing does not permanently remove predefined map buildings");

        new ByteBuddy().redefine(BuildingRoomsEditor.class).visit(Advice.to(Failure.class).on(named("applyChanges")))
            .make().load(BuildingRoomsEditor.class.getClassLoader(),ClassReloadingStrategy.fromInstalledAgent());
        RoomDef extra=room(Native.ROOM,40,32,2,2,0); Failure.armed=true;
        boolean[] rollbackFailed={false};
        try { RoomEdits.run(bounds,List.of(new RoomEdits.Change(joined,List.of(real,upstairs,manual,extra),List.of(),false)),true,e->rollbackFailed[0]=true); throw new AssertionError("Expected failure"); }
        catch(IllegalStateException expected) { check(expected.getMessage().contains("injected"),"failure is injected after the native metadata edit"); }
        check(!rollbackFailed[0] && grid.getRoomAt(40,32,0)==null,"rollback removes only the failed addition");
        check(grid.getRoomAt(34,32,0)==manual && real.building==manual.building,"rollback restores original room ownership");
        joined=manual.building;
        BuildingDef restored=RoomEdits.run(bounds,List.of(new RoomEdits.Change(joined,List.of(real,upstairs),List.of(),false)),true,e->{throw new AssertionError(e);}).get(0);
        check(grid.getRoomAt(34,32,0)==null && grid.getRoomAt(34,34,0)==real,"deleting a manual room preserves the actual room");
        check(restored.rooms.size()==2 && real.building==restored && upstairs.building==restored,"the original two-floor room layout is restored");
        check(restored.getKeyId()==7654321 && restored.alarmed && grid.getRemovedBuildings().isEmpty(),"deletion retains predefined building state");
        RoomDef legacy=room(Native.ROOM,32,32,8,2,0);
        RoomEdits.run(bounds,List.of(new RoomEdits.Change(null,List.of(legacy),List.of(),true)),true,e->{throw new AssertionError(e);});
        Class<?> entryType=Class.forName("local.forceindoor.Native$Entry");
        Constructor<?> constructor=entryType.getDeclaredConstructors()[0]; constructor.setAccessible(true);
        Field entries=Native.class.getDeclaredField("entries"); entries.setAccessible(true);
        @SuppressWarnings("unchecked") List<Object> records=(List<Object>)entries.get(null);
        records.add(constructor.newInstance(bounds,List.of(bounds),List.of(legacy)));
        Failure.forceLoading=true;
        new zombie.iso.areas.isoregion.metagrid.WorldRegionToMetaGrid().clientProcessBuildings(new ArrayList<>());
        check(legacy.building==real.building && Native.getCount()==1,"existing standalone saved area attaches to the adjacent real building after automatic rebuilding");
        RoomEdits.run(bounds,List.of(new RoomEdits.Change(real.building,List.of(real,upstairs),List.of(),false)),true,e->{throw new AssertionError(e);});
        new zombie.iso.areas.isoregion.metagrid.WorldRegionToMetaGrid().clientProcessBuildings(new ArrayList<>());
        RoomDef regenerated=grid.getRoomAt(34,32,0);
        check(regenerated!=null && regenerated.name.equals(Native.ROOM) && regenerated.building==real.building && Native.getCount()==1,
            "automatic rebuilding restores the manual room with the correct real building owner");
        check(Native.remove(1) && grid.getRoomAt(34,32,0)==null && grid.getRoomAt(34,34,0)==real,"whole-area deletion removes only tracked manual rooms");
        List<Area> erased=bounds.without(List.of(bounds),34,32,0);
        Method register=Native.class.getDeclaredMethod("register",Area.class,List.class); register.setAccessible(true);
        records.add(register.invoke(null,bounds,erased));
        check(grid.getRoomAt(34,32,0)==null && grid.getRoomAt(33,32,0).building==real.building,"erased holes stay outside while the remaining manual tiles retain real building ownership");
        check(Native.remove(1) && real.building.rooms.size()==2,"deleting an erased shape preserves both original floors");
        Native.reset(); Failure.forceLoading=false;
        IsoMetaCell left=new IsoMetaCell(0,0),right=new IsoMetaCell(1,0);
        grid.maxX=1; set(grid,"width",2); set(grid,"grid",new IsoMetaCell[][]{{left},{right}}); grid.buildings.clear();
        Area boundary=new Area(248,32,8,8,0);
        RoomDef boundaryReal=room("kitchen",256,32,8,8,0);
        BuildingDef boundaryHost=RoomEdits.run(boundary,List.of(new RoomEdits.Change(null,List.of(boundaryReal),List.of(),false)),true,e->{throw new AssertionError(e);}).get(0);
        long oldRoomID=boundaryReal.id;
        RoomDef boundaryManual=room(Native.ROOM,248,32,8,8,0);
        BuildingDef boundaryProbe=new BuildingDef(); boundaryProbe.rooms.add(boundaryManual); boundaryProbe.CalculateBounds(new ArrayList<>());
        check(ManualBuildings.host(boundaryProbe)==boundaryHost,"ownership selection crosses the meta-cell boundary");
        BuildingDef boundaryJoined=RoomEdits.run(boundary,List.of(new RoomEdits.Change(boundaryHost,List.of(boundaryReal,boundaryManual),List.of(),false)),true,e->{throw new AssertionError(e);}).get(0);
        check(boundaryReal.building==boundaryManual.building && boundaryJoined.getCellX()==0,"cross-cell room attachment relocates the native owner consistently");
        check(grid.getRoomDefByID(boundaryReal.id)==boundaryReal && grid.getRoomDefByID(boundaryManual.id)==boundaryManual,"cross-cell room IDs resolve through their new owner header");
        Set<RoomDef> surviving=new HashSet<>(left.roomList);
        check(RoomLedger.remap(new long[]{oldRoomID},Map.of(oldRoomID,boundaryReal),surviving)[0]==boundaryReal.id,"spawn records retain their exact room identity after owner-header migration");
        RoomEdits.run(boundary,List.of(new RoomEdits.Change(boundaryJoined,List.of(boundaryReal),List.of(),false)),true,e->{throw new AssertionError(e);});
        check(boundaryReal.building.getCellX()==1 && grid.getRoomAt(256,32,0)==boundaryReal && grid.getRoomAt(248,32,0)==null,"cross-cell deletion restores the original real room header and shape");
        collapsed.clear();
        return checks;
    }
}
