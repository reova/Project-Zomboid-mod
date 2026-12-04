package local.forceindoor;
import me.zed_0xff.zombie_buddy.annotations.Patch;
@Patch(className="zombie.iso.fboRenderChunk.FBORenderCutaways$ChunkLevelsData", methodName="getDataForLevel", warmUp=true, strictMatch=false)
public final class PatchVisibilityLevelLookup {
    @Patch.OnEnter
    public static void enter() { VisualRooms.begin(); }
    @Patch.OnExit(onThrowable=Throwable.class)
    public static void exit() { VisualRooms.end(); }
}
