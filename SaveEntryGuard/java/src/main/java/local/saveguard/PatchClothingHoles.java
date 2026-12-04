package local.saveguard;

import me.zed_0xff.zombie_buddy.Patch;
import zombie.core.skinnedmodel.visual.HumanVisual;

@Patch(className="zombie.characterTextures.BloodClothingType", methodName="addHole", warmUp=true)
public final class PatchClothingHoles {
    @Patch.OnEnter(skipOn=true)
    public static boolean enter(@Patch.Argument(1) HumanVisual visual) {
        return Guards.skipHole(visual);
    }
}
