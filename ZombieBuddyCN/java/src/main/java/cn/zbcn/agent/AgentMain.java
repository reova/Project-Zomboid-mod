package cn.zbcn.agent;

import java.lang.instrument.Instrumentation;

/**
 * {@code Premain-Class} entry point used when our signed JAR is attached as a
 * Java agent to the Swing approval subprocess spawned by
 * {@code SwingModApprovalFrontend}. In that child JVM, ZombieBuddy's own agent
 * is not running; we only install the display-string transformer, then the
 * child loads {@code SwingApprovalMain} (translated at class-load time).
 */
public final class AgentMain {

    private AgentMain() {}

    public static void premain(String agentArgs, Instrumentation inst) {
        try {
            EarlyLocalizer.install(inst, EarlyLocalizer.ownJarPathFromClass(AgentMain.class));
        } catch (Throwable t) {
            // The child must keep working even if localization fails.
            System.err.println("[ZombieBuddyCN] child agent init error (non-fatal): " + t);
        }
    }
}
