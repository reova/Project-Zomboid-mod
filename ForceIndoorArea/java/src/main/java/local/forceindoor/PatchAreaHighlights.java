package local.forceindoor;

import me.zed_0xff.zombie_buddy.annotations.Patch;

@Patch(className = "zombie.iso.fboRenderChunk.FBORenderAreaHighlights",
    methodName = "render", warmUp = true, strictMatch = true)
public final class PatchAreaHighlights {
    private PatchAreaHighlights() {}
    @Patch.OnEnter
    public static void enter() { Native.renderOverlay(); }
}
