package local.forceindoor;
import me.zed_0xff.zombie_buddy.annotations.Patch;
@Patch(className="zombie.iso.areas.isoregion.metagrid.WorldRegionToMetaGrid",methodName="isAdjacentToOrOverlappingAPredefinedBuilding",warmUp=true)
public final class PatchVisibilityAutomaticAdjacency {
    @Patch.OnEnter
    public static void enter() { ManualBuildings.beginAdjacency(); }
    @Patch.OnExit(onThrowable=Throwable.class)
    public static void exit() { ManualBuildings.endAdjacency(); }
}
