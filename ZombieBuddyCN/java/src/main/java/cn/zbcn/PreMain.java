package cn.zbcn;

import cn.zbcn.agent.EarlyLocalizer;
import me.zed_0xff.zombie_buddy.Exposer;

/**
 * ZombieBuddy {@code javaPreload} entry point. Runs during ZombieBuddy's agent
 * startup, before normal Project Zomboid mod loading and therefore before any
 * Java-mod approval dialog is shown. Installing the transformer here makes the
 * approval UI, loading text and watermark Chinese on every launch after the
 * signed preload has been approved once.
 */
public final class PreMain {

    private PreMain() {}

    public static void premain(String[] args) {
        try {
            EarlyLocalizer.installFromJavaMod();
            Exposer.exposeClass(Status.class, "ZombieBuddyCN");
            System.out.println("[ZombieBuddyCN] PREMAIN active; early localization="
                    + EarlyLocalizer.isInstalled());
        } catch (Throwable t) {
            System.err.println("[ZombieBuddyCN] PREMAIN error (non-fatal): " + t);
        }
    }
}
