package local.forceindoor;
import me.zed_0xff.zombie_buddy.annotations.Patch;
@Patch(className="zombie.iso.areas.isoregion.metagrid.WorldRegionToMetaGrid",methodName="isAdjacentToOrOverlappingAPredefinedBuilding",warmUp=true)
public final class PatchManualBuildingAdjacency {
    @Patch.OnEnter
    public static void enter(@Patch.Argument(0) Object building) {
        ManualBuildings.registerPendingNeighbor(building);
    }
}
