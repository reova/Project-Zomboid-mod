package local.forceindoor;
import me.zed_0xff.zombie_buddy.annotations.Patch;
import zombie.iso.BuildingDef;
@Patch(className="zombie.iso.BuildingDef",methodName="isUserDefined",warmUp=true)
public final class PatchManualBuildingType {
    @Patch.OnExit
    public static void exit(@Patch.This Object building,@Patch.Return(readOnly=false) boolean value) {
        value=ManualBuildings.userDefined((BuildingDef)building,value);
    }
}
