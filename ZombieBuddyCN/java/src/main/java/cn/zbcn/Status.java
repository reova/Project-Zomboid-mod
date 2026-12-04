package cn.zbcn;

import cn.zbcn.agent.EarlyLocalizer;
import cn.zbcn.agent.LocalizeTransformer;

/**
 * Lua-facing status API, exposed as {@code ZombieBuddyCN} by
 * {@link PreMain}/{@link Main}. Purely informational; used by the bundled Lua
 * bootstrap and by players to verify the localization state.
 */
public final class Status {

    private static final String VERSION = "1.1.2";

    private Status() {}

    public static String getVersion() {
        return VERSION;
    }

    public static boolean isEarlyLocalizationActive() {
        return EarlyLocalizer.isInstalled();
    }

    public static int getTransformedClassCount() {
        return LocalizeTransformer.getTransformedClassCount();
    }

    public static String getStatus() {
        if (EarlyLocalizer.isInstalled()) {
            return "active";
        }
        return "first-run";
    }
}
