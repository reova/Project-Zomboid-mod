package local.forceindoor;
import me.zed_0xff.zombie_buddy.annotations.Patch;
@Patch(className="zombie.iso.fboRenderChunk.FBORenderCutaways",methodName="shouldRenderBuildingSquare",warmUp=true)
public final class PatchVisibilityBuildingSquare {
    @Patch.OnEnter
    public static void enter() { VisualRooms.begin(); }
    @Patch.OnExit(onThrowable=Throwable.class)
    public static void exit() { VisualRooms.end(); }
}
