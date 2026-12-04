package local.forceindoor;
import me.zed_0xff.zombie_buddy.annotations.Patch;
@Patch(className="zombie.iso.areas.isoregion.metagrid.WorldRegionToMetaGrid",methodName="clientProcessBuildings",warmUp=true)
public final class PatchVisibilityAutomaticRebuild {
    @Patch.OnExit(onThrowable=Throwable.class)
    public static void exit(@Patch.Thrown Throwable failure) {
        if(failure==null) Native.synchronizeAutomaticNeighbors();
    }
}
