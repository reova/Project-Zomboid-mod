package cn.zbcn.agent;

import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;

/**
 * Hook invoked right after {@code SwingModApprovalFrontend} constructs its
 * {@link ProcessBuilder}. Adds {@code -javaagent:<our signed jar>} to the
 * Swing approval subprocess command so the child JVM runs our agent, which
 * localizes {@code SwingApprovalMain}. The subprocess protocol, row
 * validation and deny-on-failure semantics of ZombieBuddy are untouched.
 * If our JAR is unavailable, the command is left alone (English dialog, safe).
 */
public final class ChildProcess {

    private ChildProcess() {}

    public static void attachLocalizer(ProcessBuilder pb) {
        try {
            if (pb == null) {
                return;
            }
            String jar = System.getProperty(EarlyLocalizer.JAR_PROP);
            if (jar == null || jar.isBlank()) {
                return;
            }
            if (!Files.isRegularFile(Path.of(jar))) {
                return;
            }
            List<String> cmd = pb.command();
            if (cmd == null || cmd.isEmpty()) {
                return;
            }
            for (String arg : cmd) {
                if (arg != null && arg.startsWith("-javaagent:") && arg.contains("ZombieBuddyCN")) {
                    return; // already attached
                }
            }
            int at = Math.min(1, cmd.size());
            cmd.add(at, "-javaagent:" + jar);
            EarlyLocalizer.logInfo("Swing approval subprocess will run localized (agent injected)");
        } catch (Throwable t) {
            // Never break approval: keep the original subprocess command.
            EarlyLocalizer.logWarn("child agent injection skipped (non-fatal): " + t);
        }
    }
}
