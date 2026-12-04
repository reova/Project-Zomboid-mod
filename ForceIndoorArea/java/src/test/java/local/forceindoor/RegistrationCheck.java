package local.forceindoor;

import java.lang.instrument.Instrumentation;
import java.lang.reflect.*;
import java.nio.file.Path;
import java.util.*;
import me.zed_0xff.zombie_buddy.annotations.Patch;
import net.bytebuddy.agent.ByteBuddyAgent;
import net.bytebuddy.description.method.MethodDescription;
import net.bytebuddy.matcher.ElementMatcher;
import zombie.iso.*;
import zombie.iso.areas.isoregion.metagrid.WorldRegionToMetaGrid;

public final class RegistrationCheck {
    private static int checks;
    private static void check(boolean value,String label) {
        if(!value) throw new AssertionError(label);
        checks++;
    }
    private static void set(Object object,String name,Object value) throws Exception {
        Field field=object.getClass().getDeclaredField(name); field.setAccessible(true); field.set(object,value);
    }
    private static Object allocate(Class<?> type) throws Exception {
        Field field=Class.forName("sun.misc.Unsafe").getDeclaredField("theUnsafe"); field.setAccessible(true);
        Object unsafe=field.get(null);
        return unsafe.getClass().getMethod("allocateInstance",Class.class).invoke(unsafe,type);
    }
    private static BuildingDef building(String name,int x,int y,int w,int h,int z,boolean playerBuilt) {
        BuildingDef building=new BuildingDef();
        RoomDef room=new RoomDef(123L,name); room.level=z; room.building=building;
        room.rects.add(new RoomDef.RoomRect(x,y,w,h)); room.CalculateBounds();
        building.rooms.add(room); building.CalculateBounds(new ArrayList<>()); building.setUserDefined(playerBuilt);
        return building;
    }
    private static void install(List<String> names,ClassLoader modLoader,Object transformed) throws Exception {
        Class<?> engine=Class.forName("me.zed_0xff.zombie_buddy.PatchEngine");
        engine.getMethod("applyPatches",List.class,ClassLoader.class,transformed.getClass()).invoke(null,names,modLoader,transformed);
    }
    @SuppressWarnings("unchecked")
    public static void main(String[] args) throws Exception {
        Instrumentation instrumentation=ByteBuddyAgent.install();
        Class<?> loader=Class.forName("me.zed_0xff.zombie_buddy.Loader");
        Field inst=loader.getDeclaredField("g_instrumentation"); inst.setAccessible(true); inst.set(null,instrumentation);
        Object transformed=Class.forName("me.zed_0xff.zombie_buddy.transformers.Pipeline")
            .getMethod("transformPatchJar",Path.class,String.class).invoke(null,Path.of(args[0]),"local.forceindoor");
        Field registry=loader.getDeclaredField("g_transformed_jars"); registry.setAccessible(true);
        ((Map<Path,Object>)registry.get(null)).put(Path.of(args[0]),transformed);
        Method inject=Class.forName("me.zed_0xff.zombie_buddy.ModJarInjector").getDeclaredMethod("injectMerged",transformed.getClass());
        inject.setAccessible(true); ClassLoader modLoader=(ClassLoader)inject.invoke(null,transformed);
        List<String> allPatches=(List<String>)transformed.getClass().getMethod("patches").invoke(transformed);
        Set<String> expected=Set.of("local.forceindoor.PatchAreaHighlights","local.forceindoor.PatchManualBuildingType",
            "local.forceindoor.PatchManualBuildingRemoval","local.forceindoor.PatchManualBuildingRebuild","local.forceindoor.PatchManualBuildingAdjacency");
        check(new HashSet<>(allPatches).equals(expected),"only registration lifecycle and area-highlight patches are packaged");
        List<String> registrationPatches=allPatches.stream().filter(n->n.contains(".PatchManualBuilding")).toList();
        boolean firstUse=args.length>1;
        if(firstUse) install(registrationPatches,modLoader,transformed);
        zombie.core.random.RandStandard.INSTANCE.init();
        BuildingDef manual=building(Native.ROOM,32,32,8,2,0,false);
        BuildingDef player=building("playerbuilt",32,34,8,8,0,true);
        BuildingDef preset=building("kitchen",32,34,8,8,0,false);
        check(!ManualBuildings.playerBuilt(manual,List.of()),"isolated area registers as predefined");
        check(ManualBuildings.playerBuilt(manual,List.of(player)),"player-built neighbor gives player-built registration");
        check(!ManualBuildings.playerBuilt(manual,List.of(preset)),"predefined neighbor gives predefined registration");
        check(!ManualBuildings.playerBuilt(manual,List.of(player,preset)),"predefined neighbors take priority");
        check(ManualBuildings.playerBuilt(manual,List.of(building("playerbuilt",32,34,8,8,1,true))),"upper floor adjacency uses native footprint comparison");
        check(ManualBuildings.playerBuilt(manual,List.of(building("playerbuilt",32,32,8,2,2,true))),"vertical overlap includes the third floor");
        check(!ManualBuildings.playerBuilt(manual,List.of(building("playerbuilt",80,80,8,8,0,true))),"distant rooms do not change registration");
        check(ManualBuildings.isManual(manual) && !ManualBuildings.isManual(player),"ownership excludes real rooms");
        BuildingDef mixed=building(Native.ROOM,32,32,8,2,0,true);
        mixed.rooms.add(new RoomDef(124L,"kitchen"));
        check(!ManualBuildings.isManual(mixed),"mixed buildings are not treated as exclusively manual");

        IsoMetaGrid grid=new IsoMetaGrid(); IsoMetaCell cell=new IsoMetaCell(0,0);
        grid.minX=grid.minY=grid.maxX=grid.maxY=0;
        set(grid,"width",1); set(grid,"height",1); set(grid,"grid",new IsoMetaCell[][]{{cell}});
        set(IsoWorld.instance,"metaGrid",grid);
        IsoWorld.instance.currentCell=(IsoCell)allocate(IsoCell.class);
        zombie.characters.IsoPlayer.numPlayers=0;
        cell.buildings.add(manual); cell.addRooms(manual.rooms,0,0);
        WorldRegionToMetaGrid mapper=new WorldRegionToMetaGrid();
        if(!firstUse) install(registrationPatches,modLoader,transformed);
        Method matcherFactory=Class.forName("me.zed_0xff.zombie_buddy.PatchEngine")
            .getDeclaredMethod("buildAdviceMethodMatcher",String.class,boolean.class,Class.class,Method.class);
        matcherFactory.setAccessible(true);
        for(String name:registrationPatches) {
            Class<?> patch=Class.forName(name,false,modLoader); Patch description=patch.getAnnotation(Patch.class);
            var matcher=(ElementMatcher.Junction<MethodDescription>)matcherFactory.invoke(null,description.methodName(),description.strictMatch(),patch,null);
            Class<?> target=Class.forName(description.className());
            check(Arrays.stream(target.getDeclaredMethods()).anyMatch(m->matcher.matches(new MethodDescription.ForLoadedMethod(m))),"runtime matcher selects "+name);
        }
        Method adjacent=WorldRegionToMetaGrid.class.getDeclaredMethod("isAdjacentToOrOverlappingAPredefinedBuilding",BuildingDef.class); adjacent.setAccessible(true);
        check(!(boolean)adjacent.invoke(mapper,player) && manual.isUserDefined(),"pending player-built room sets the actual registration type before native adjacency checks");
        check(manual.isUserDefined(),"native queries expose the stored registration type");
        cell.buildings.add(preset); cell.addRooms(preset.rooms,0,0);
        manual.setUserDefined(false);
        check((boolean)adjacent.invoke(mapper,player) && !manual.isUserDefined(),"predefined priority remains in force when adjacent player-built rooms are pending");
        cell.buildings.remove(preset); cell.removeRooms(preset.rooms);
        manual.setUserDefined(true);
        check(manual.isUserDefined(),"registered player-built type is exposed normally");
        Class<?> regions=Class.forName("zombie.iso.areas.isoregion.IsoRegions");
        Field root=regions.getDeclaredField("dataRoot"); root.setAccessible(true); root.set(null,new zombie.iso.areas.isoregion.data.DataRoot());
        Method remove=WorldRegionToMetaGrid.class.getDeclaredMethod("removeUserDefinedBuildingsFromCell",int.class,int.class); remove.setAccessible(true);
        check((int)remove.invoke(mapper,0,0)==0 && cell.buildings.contains(manual) && manual.isUserDefined(),"automatic rebuilding retains player-built manual areas");
        check(player.isUserDefined(),"real player-built registration remains unchanged");

        IsoMetaCell nextCell=new IsoMetaCell(1,0);
        BuildingDef boundaryNeighbor=building("playerbuilt",256,32,8,8,0,true); nextCell.addRooms(boundaryNeighbor.rooms,256,0);
        grid.maxX=1; set(grid,"width",2); set(grid,"grid",new IsoMetaCell[][]{{cell},{nextCell}});
        check(ManualBuildings.playerBuilt(building(Native.ROOM,248,32,8,8,0,false)),"neighbor registration crosses meta-cell boundaries");
        checks+=OwnershipCheck.run();
        System.out.println("PASS "+(firstUse?"first-use":"loaded")+" registration: "+checks+" checks, neighbor types, native adjacency, rebuilding and record retention");
    }
}
