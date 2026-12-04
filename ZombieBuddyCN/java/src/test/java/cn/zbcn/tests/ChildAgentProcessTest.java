package cn.zbcn.tests;

import java.io.File;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;

import static cn.zbcn.tests.Tests.check;

/**
 * Spawns a real child JVM exactly like {@code SwingModApprovalFrontend} does,
 * but with our signed JAR attached via -javaagent, and verifies that a real
 * ZombieBuddy frontend class is localized there. No GUI is opened.
 */
public final class ChildAgentProcessTest {

    private ChildAgentProcessTest() {}

    public static void main(String[] args) throws Exception {
        String projectRoot = args[0];
        String zbJar = args[1];
        Path agentJar = Path.of(projectRoot, "Contents/mods/ZombieBuddyCN/libs/ZombieBuddyCN.jar");
        check(Files.isRegularFile(agentJar), "agent JAR exists for child test");

        Path testClasses = Path.of(ChildProbe.class.getProtectionDomain()
                .getCodeSource().getLocation().toURI());
        String javaExe = Path.of(
                System.getProperty("java.home"),
                "bin",
                System.getProperty("os.name", "").toLowerCase(Locale.ROOT).contains("win")
                        ? "java.exe"
                        : "java").toString();
        List<String> cmd = new ArrayList<>();
        cmd.add(javaExe);
        cmd.add("-javaagent:" + agentJar.toAbsolutePath());
        cmd.add("-Dfile.encoding=UTF-8");
        cmd.add("-cp");
        cmd.add(zbJar + File.pathSeparator + testClasses);
        cmd.add("cn.zbcn.tests.ChildProbe");

        Process p = new ProcessBuilder(cmd).redirectErrorStream(true).start();
        String out = new String(p.getInputStream().readAllBytes(), StandardCharsets.UTF_8);
        int exit = p.waitFor();
        check(exit == 0, "child JVM exited 0, got " + exit + "; output:\n" + out);
        check(out.contains("PROBE_UNKNOWN=（未知）"), "child localized formatDate(null)");
        check(out.contains("AGENT_OK"), "child probe completed");
        check(out.contains("PROBE_TRANSFORM_COUNT=1"), "child transformer applied to the frontend class");
        System.out.println("ChildAgentProcessTest: " + Tests.assertions + " assertions");
    }
}
