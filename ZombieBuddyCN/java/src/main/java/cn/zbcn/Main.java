package cn.zbcn;

import cn.zbcn.agent.EarlyLocalizer;
import me.zed_0xff.zombie_buddy.Exposer;

/**
 * Normal ZombieBuddy JavaMod entry point (MAIN phase). On the very first launch
 * the JAR is loaded only after the (English) approval dialog; at that point we
 * still install the transformer so the watermark and loading text become
 * Chinese for the rest of the session. On later launches the preload path
 * already handled this and the install is a no-op.
 */
public final class Main {

    private Main() {}

    public static void main(String[] args) {
        try {
            EarlyLocalizer.installFromJavaMod();
            Exposer.exposeClass(Status.class, "ZombieBuddyCN");
            System.out.println("[ZombieBuddyCN] Java v" + Status.getVersion()
                    + " loaded (MAIN); early localization=" + EarlyLocalizer.isInstalled());
        } catch (Throwable t) {
            System.err.println("[ZombieBuddyCN] MAIN error (non-fatal): " + t);
        }
    }
}
