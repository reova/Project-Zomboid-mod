package cn.zbcn.tests;

import java.util.LinkedHashMap;
import java.util.Map;

/** Plain-JVM test runner aggregating every suite; exit code 1 on any failure. */
public final class TestRunner {

    private TestRunner() {}

    public static void main(String[] args) throws Exception {
        if (args.length != 4) {
            throw new IllegalArgumentException("usage: TestRunner <projectRoot> <zbJar> <pzJar> <workshopRoot>");
        }
        Map<String, Class<?>> suites = new LinkedHashMap<>();
        suites.put("StringsTableTest", StringsTableTest.class);
        suites.put("ModInfoPreloadTest", ModInfoPreloadTest.class);
        suites.put("ZbsVerificationTest", ZbsVerificationTest.class);
        suites.put("ChildAgentProcessTest", ChildAgentProcessTest.class);
        suites.put("ClassPatcherTest", ClassPatcherTest.class);
        suites.put("CnFontsNativeTest", CnFontsNativeTest.class);
        suites.put("PipelineFontTest", PipelineFontTest.class);
        suites.put("InstrumentationEndToEndTest", InstrumentationEndToEndTest.class);

        int failed = 0;
        for (Map.Entry<String, Class<?>> e : suites.entrySet()) {
            try {
                int before = Tests.assertions;
                e.getValue().getMethod("main", String[].class).invoke(null, (Object) args);
                System.out.println("SUITE PASS: " + e.getKey() + " (+" + (Tests.assertions - before) + " assertions)");
            } catch (Throwable t) {
                failed++;
                Throwable cause = t instanceof java.lang.reflect.InvocationTargetException && t.getCause() != null
                        ? t.getCause()
                        : t;
                System.err.println("SUITE FAIL: " + e.getKey());
                cause.printStackTrace(System.err);
            }
        }
        System.out.println("TOTAL assertions: " + Tests.assertions);
        if (failed > 0) {
            throw new AssertionError(failed + " test suite(s) failed");
        }
        System.out.println("ALL SUITES PASSED");
    }
}
