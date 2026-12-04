package local.forceindoor;
import me.zed_0xff.zombie_buddy.annotations.Patch;
@Patch(className="zombie.iso.areas.isoregion.metagrid.WorldRegionToMetaGrid",methodName="removeUserDefinedBuildingsFromCell",warmUp=true)
public final class PatchVisibilityAutomaticRemoval {
    @Patch.OnEnter
    public static void enter() { ManualBuildings.beginRemoval(); }
    @Patch.OnExit(onThrowable=Throwable.class)
    public static void exit() { ManualBuildings.endRemoval(); }
}
