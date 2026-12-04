package cn.zbcn.tests;

import java.lang.instrument.Instrumentation;

/** Premain holder for the self-attach test agent. */
public final class AttachHolder {

    public static volatile Instrumentation INST;

    private AttachHolder() {}

    public static void premain(String agentArgs, Instrumentation inst) {
        INST = inst;
    }

    public static void agentmain(String agentArgs, Instrumentation inst) {
        INST = inst;
    }
}
