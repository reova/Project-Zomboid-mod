package local.saveguard;

import me.zed_0xff.zombie_buddy.Patch;

@Patch(className="zombie.iso.objects.IsoMannequin", methodName="syncModel", warmUp=true)
public final class PatchMannequinSync {
    @Patch.OnEnter(skipOn=true)
    public static boolean enter(@Patch.This Object mannequin) {
        return Guards.deferSync(mannequin);
    }
}
