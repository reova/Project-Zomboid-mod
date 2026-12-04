package local.basementrooms;

import me.zed_0xff.zombie_buddy.Exposer;

public final class Main {
    private Main() {}
    public static void main(String[] args) {
        Exposer.exposeClass(PartitionRuntime.class);
        System.out.println("[BasementRoomPartitions] 1.0.2 (ZombieBuddy " + BuildInfo.TARGET_API + ") loaded");
    }
}
