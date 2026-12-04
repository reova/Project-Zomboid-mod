package cn.zbcn.tests;

import java.io.FileDescriptor;
import java.io.FileOutputStream;
import java.io.PrintStream;
import java.lang.reflect.Method;
import java.nio.charset.StandardCharsets;

import cn.zbcn.agent.LocalizeTransformer;

/**
 * Runs inside the child Swing-approval JVM (with our agent attached) and
 * reports whether a real ZombieBuddy frontend class was localized at load time.
 */
public final class ChildProbe {

    private ChildProbe() {}

    public static void main(String[] args) throws Exception {
        System.setOut(new PrintStream(new FileOutputStream(FileDescriptor.out), true, StandardCharsets.UTF_8));
        Class<?> console = Class.forName(
                "me.zed_0xff.zombie_buddy.frontend.ConsoleModApprovalFrontend");
        Method formatDate = console.getDeclaredMethod("formatDate", java.util.Date.class);
        formatDate.setAccessible(true);
        String unknown = (String) formatDate.invoke(null, (Object) null);
        System.out.println("PROBE_UNKNOWN=" + unknown);
        System.out.println("PROBE_TRANSFORM_COUNT=" + LocalizeTransformer.getTransformedClassCount());
        System.out.println("AGENT_OK");
    }
}
