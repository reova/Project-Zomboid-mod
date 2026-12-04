package local.forceindoor;
import me.zed_0xff.zombie_buddy.annotations.Patch;
@Patch(className="zombie.iso.fboRenderChunk.FBORenderCutaways$CutawayWall", methodName="calculateOccludedSquaresMask", warmUp=true, strictMatch=false)
public final class PatchVisibilityWallMask {
    @Patch.OnEnter
    public static void enter() { VisualRooms.begin(); }
    @Patch.OnExit(onThrowable=Throwable.class)
    public static void exit() { VisualRooms.end(); }
}
