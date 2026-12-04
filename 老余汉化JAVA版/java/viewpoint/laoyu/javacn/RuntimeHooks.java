package laoyu.javacn;

import java.lang.instrument.Instrumentation;

/** Runtime classes are loaded together with their font and language resources. */
public final class RuntimeHooks {
    public static void install(Instrumentation instrumentation,boolean luaReady) {
        laoyu.viewpoint.Main.premain(null,instrumentation);
        laoyu.pzopt.Main.premain(null,instrumentation);
        if(luaReady)laoyu.pzopt.LayoutText.install();
    }
}
