package cn.zbcn.tests;

import java.lang.instrument.Instrumentation;
import java.lang.reflect.Method;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Date;
import java.util.jar.JarEntry;
import java.util.jar.JarOutputStream;

import com.sun.tools.attach.VirtualMachine;

import cn.zbcn.agent.LocalizeTransformer;

import static cn.zbcn.tests.Tests.check;

/**
 * Real instrumentation end-to-end: self-attach, register our transformer,
 * verify both load-time transformation and retransformation of real
 * ZombieBuddy classes.
 */
public final class InstrumentationEndToEndTest {

    private InstrumentationEndToEndTest() {}

    public static void main(String[] args) throws Exception {
        Instrumentation inst = attachSelf();
        check(inst != null, "self-attach instrumentation available");
        check(inst.isRetransformClassesSupported(), "retransform supported");

        // Part 1: class loaded before the transformer keeps English...
        Class<?> tinyfd = Class.forName("me.zed_0xff.zombie_buddy.frontend.TinyfdModApprovalFrontend");
        Method tinyfdDate = tinyfd.getDeclaredMethod("formatDate", Date.class);
        tinyfdDate.setAccessible(true);
        check("<unknown>".equals(tinyfdDate.invoke(null, (Object) null)),
                "TinyFD initially untranslated");

        // ...and retransformation localizes it in place.
        inst.addTransformer(new LocalizeTransformer(), true);
        inst.retransformClasses(tinyfd);
        check("未知".equals(tinyfdDate.invoke(null, (Object) null)),
                "TinyFD retransformed to Chinese");

        // Part 2: class loaded after the transformer is localized at load time.
        Class<?> console = Class.forName("me.zed_0xff.zombie_buddy.frontend.ConsoleModApprovalFrontend");
        Method consoleDate = console.getDeclaredMethod("formatDate", Date.class);
        consoleDate.setAccessible(true);
        check("（未知）".equals(consoleDate.invoke(null, (Object) null)),
                "Console frontend localized at load");

        check(LocalizeTransformer.getTransformedClassCount() >= 2,
                "transformer reports at least two transforms");
        System.out.println("InstrumentationEndToEndTest: " + Tests.assertions + " assertions");
    }

    private static Instrumentation attachSelf() throws Exception {
        Path classesDir = Path.of(AttachHolder.class.getProtectionDomain()
                .getCodeSource().getLocation().toURI());
        Path holder = classesDir.resolve("cn/zbcn/tests/AttachHolder.class");
        Path tmp = Files.createTempDirectory("zbcn-attach-");
        Path agentJar = tmp.resolve("zbcn-attach-agent.jar");
        try (JarOutputStream jos = new JarOutputStream(Files.newOutputStream(agentJar))) {
            jos.putNextEntry(new JarEntry("cn/zbcn/tests/AttachHolder.class"));
            jos.write(Files.readAllBytes(holder));
            jos.closeEntry();
            jos.putNextEntry(new JarEntry("META-INF/MANIFEST.MF"));
            String manifest = "Manifest-Version: 1.0\r\n"
                    + "Premain-Class: cn.zbcn.tests.AttachHolder\r\n"
                    + "Agent-Class: cn.zbcn.tests.AttachHolder\r\n"
                    + "Can-Retransform-Classes: true\r\n\r\n";
            jos.write(manifest.getBytes(StandardCharsets.ISO_8859_1));
            jos.closeEntry();
        }
        VirtualMachine vm = VirtualMachine.attach(Long.toString(ProcessHandle.current().pid()));
        try {
            vm.loadAgent(agentJar.toAbsolutePath().toString());
        } finally {
            vm.detach();
        }
        return AttachHolder.INST;
    }
}
