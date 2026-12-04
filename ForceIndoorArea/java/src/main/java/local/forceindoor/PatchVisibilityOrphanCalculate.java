package local.forceindoor;
import me.zed_0xff.zombie_buddy.annotations.Patch;
@Patch(className="zombie.iso.fboRenderChunk.FBORenderCutaways$OrphanStructures",methodName="calculate",warmUp=true)
public final class PatchVisibilityOrphanCalculate {
    @Patch.OnEnter
    public static void enter() { VisualRooms.begin(); }
    @Patch.OnExit(onThrowable=Throwable.class)
    public static void exit(@Patch.This Object orphan,@Patch.Argument(0) Object chunk,@Patch.Thrown Throwable failure) {
        try { if(failure==null) OrphanVisibility.synchronize(orphan,chunk); }
        finally { VisualRooms.end(); }
    }
}
