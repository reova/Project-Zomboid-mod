package local.forceindoor;
import me.zed_0xff.zombie_buddy.annotations.Patch;
import zombie.iso.IsoGridSquare;
@Patch(className="zombie.iso.fboRenderChunk.FBORenderCutaways$OrphanStructures",methodName="calculateOrphanStructureSquare",warmUp=true)
public final class PatchVisibilityOrphanSquare {
    @Patch.OnEnter
    public static void enter(@Patch.Argument(0) Object square) {
        VisualRooms.begin();
        try { if(square!=null) VisualRooms.repairRoofHints((IsoGridSquare)square); }
        catch(RuntimeException | Error failure) { VisualRooms.end(); throw failure; }
    }
    @Patch.OnExit(onThrowable=Throwable.class)
    public static void exit() { VisualRooms.end(); }
}
