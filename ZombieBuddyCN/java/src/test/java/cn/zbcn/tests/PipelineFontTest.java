package cn.zbcn.tests;

import java.io.File;
import java.nio.charset.StandardCharsets;
import java.nio.file.Path;
import java.util.List;

import static cn.zbcn.tests.Tests.check;

/** Uses ZombieBuddy 3's real injector without test font resources or production classes in the parent. */
public final class PipelineFontTest {
    private PipelineFontTest() {}

    public static void main(String[] args) throws Exception {
        try {
            Class.forName("me.zed_0xff.zombie_buddy.transformers.Pipeline");
        } catch (ClassNotFoundException stableVersion) {
            System.out.println("PipelineFontTest: 2.x uses the original JAR classpath");
            return;
        }
        Path tests = Path.of(PipelineFontProbe.class.getProtectionDomain().getCodeSource().getLocation().toURI());
        Path jar = Path.of(args[0], "Contents/mods/ZombieBuddyCN/libs/ZombieBuddyCN.jar");
        Path pz = Path.of(args[2]);
        Path java = Path.of(System.getProperty("java.home"), "bin",
                System.getProperty("os.name").startsWith("Windows") ? "java.exe" : "java");
        Process process = new ProcessBuilder(List.of(java.toString(),
                "-Djava.library.path=" + pz.getParent(),
                "-Dfile.encoding=UTF-8", "-cp",
                tests + File.pathSeparator + args[1] + File.pathSeparator + pz,
                PipelineFontProbe.class.getName(), jar.toString())).redirectErrorStream(true).start();
        String output = new String(process.getInputStream().readAllBytes(), StandardCharsets.UTF_8);
        check(process.waitFor() == 0, "real 3.0 resource loader probe passed:\n" + output);
        check(output.contains("PIPELINE_RESOURCE_INVISIBLE"), "actual resource invisibility reproduced");
        check(output.contains("PIPELINE_FONT_OK"), "CJK glyphs verified in two actual pipeline contexts");
        System.out.println("PipelineFontTest: 3.0 official pipeline + two native contexts passed");
    }
}
