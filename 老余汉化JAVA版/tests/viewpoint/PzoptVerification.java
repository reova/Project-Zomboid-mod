package laoyu.pzopt;

import java.nio.file.*;
import java.lang.invoke.*;
import java.util.*;
import laoyu.viewpoint.asm.*;
import zombie.core.*;
import zombie.ui.UIFont;

public final class PzoptVerification {
    private static void eq(Object expected,Object actual){if(!Objects.equals(expected,actual))throw new AssertionError(expected+" != "+actual);}
    public static void main(String[] args)throws Throwable {
        zombie.ZomboidFileSystem.instance.init();Languages.instance.init();
        Translator.setLanguage(Languages.instance.getByName("CN"));
        eq("在“选项 > PZ优化”的首页勾选“启用性能分析（总开关）”，",
            UiText.text("Tick \"Profiler enabled (master switch)\" on the home page of Options > PZ Optimization,"));
        eq("性能浮层：等待帧数据",UiText.text("performance overlay: waiting for frames"));
        eq("GPU 关闭   游戏线程 42 %   渲染线程 51 %   进程 25 %（8核心）   整机 15 %   堆内存 1.5/4.0 GB",
            UiText.text("GPU off   game thread 42 %   render thread 51 %   process 25 % of 8 cores   machine 15 %   heap 1.5/4.0 GB"));
        eq("zombie.render.Default.update",UiText.text("zombie.render.Default.update"));
        eq(UIFont.Small,UiText.font(UIFont.CodeSmall));
        MethodHandle handle=Concat.makeConcatWithConstants(MethodHandles.lookup(),"makeConcatWithConstants",
            MethodType.methodType(String.class,String.class,String.class),"\u0001\u0001 bound").getTarget();
        String result=(String)handle.invokeExact("below cap, ","GPU");
        eq("below cap, 受GPU限制",result);
        eq("未达帧率上限，受GPU限制",UiText.text(result));
        Translator.setLanguage(Languages.instance.getByName("EN"));
        eq("below cap, GPU bound",(String)handle.invokeExact("below cap, ","GPU"));
        eq("game thread",UiText.text("game thread"));eq(UIFont.CodeSmall,UiText.font(UIFont.CodeSmall));
        Translator.setLanguage(Languages.instance.getByName("CN"));
        byte[] original=Files.readAllBytes(Path.of(args[0]));
        DisplayTransformer transformer=new DisplayTransformer();
        byte[] patched=transformer.transform(null,"pzopt/Overlay",null,null,original);
        if(patched==null)throw new AssertionError("overlay not transformed");
        int[] count={0,0};
        new ClassReader(patched).accept(new ClassVisitor(Opcodes.ASM9){
            public MethodVisitor visitMethod(int access,String name,String desc,String signature,String[] exceptions){
                return new MethodVisitor(Opcodes.ASM9){
                    public void visitMethodInsn(int opcode,String owner,String name,String desc,boolean itf){if(owner.equals("laoyu/pzopt/DisplayCalls"))count[0]++;}
                    public void visitInvokeDynamicInsn(String name,String desc,Handle boot,Object... values){if(boot.getOwner().equals("laoyu/pzopt/Concat"))count[1]++;}
                };
            }
        },0);
        if(count[0]==0 || count[1]==0)throw new AssertionError("missing display hooks");
        if(transformer.transform(null,"pzopt/Config",null,null,original)!=null)throw new AssertionError("configuration scope");
        Class.forName("pzopt.Overlay",false,PzoptVerification.class.getClassLoader()).getDeclaredMethods();
        System.out.println("PASS_PZOPT_REAL_OVERLAY_JVM_VERIFY DISPLAY_CALLS="+count[0]+" CONCAT_RECIPES="+count[1]);
        System.out.println("PASS_PZOPT_DYNAMIC_TEXT_LANGUAGE_FONTS_AND_RAW_VALUES");
        byte[] manager;
        try(var in=PzoptVerification.class.getClassLoader().getResourceAsStream("zombie/Lua/LuaManager.class")) {
            manager=in.readAllBytes();
        }
        byte[] bridge=new LuaBridgeTransformer().transform(null,"zombie/Lua/LuaManager",null,null,manager);
        if(bridge==null)throw new AssertionError("Lua environment bridge not installed");
        Class.forName("zombie.Lua.LuaManager",false,PzoptVerification.class.getClassLoader()).getDeclaredMethods();
        System.out.println("PASS_PZOPT_LUA_ENVIRONMENT_BRIDGE_JVM_VERIFY");
    }
}
