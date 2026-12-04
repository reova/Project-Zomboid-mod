package laoyu.viewpoint;

import java.lang.reflect.*;
import java.nio.file.*;
import java.util.*;
import imgui.*;
import imgui.gl3.ImGuiImplGl3;
import imgui.internal.ImGuiContext;
import org.json.*;
import se.krka.kahlua.j2se.J2SEPlatform;
import se.krka.kahlua.luaj.compiler.LuaCompiler;
import se.krka.kahlua.vm.*;
import zombie.core.*;

public final class Viewpoint016Verification {
    private static void run(KahluaThread thread,KahluaTable env,String text,String file)throws Exception {
        thread.call(LuaCompiler.loadstring(text,file,env),null);
    }
    public static void main(String[] args)throws Exception {
        Path root=Path.of(args[0]),workshop=Path.of(args[1]);
        zombie.ZomboidFileSystem.instance.init();Languages.instance.init();
        Translator.setLanguage(Languages.instance.getByName("CN"));
        Path scripts=workshop.resolve("3809306528/mods/Viewpoint/42/media/lua/client");
        // Preserve the existing key capture regression against the current upstream file.
        J2SEPlatform platform=new J2SEPlatform();KahluaTable env=platform.newEnvironment();
        KahluaThread thread=new KahluaThread(platform,env);thread.debugOwnerThread=Thread.currentThread();
        LuaCompiler.rewriteEvents=false;AddonText.register(env);
        KahluaTable firstEnvironment=env;
        env.rawset("dofile",(JavaFunction)(frame,count)->{
            try {
                String name=Path.of((String)frame.get(0)).getFileName().toString();
                Path file=name.equals("Viewpoint_Options.lua")?scripts.resolve(name):root.resolve("Contents/mods/LaoYuTranslationJava/common/media/lua/client/"+name);
                run(frame.getThread(),firstEnvironment,Files.readString(file),name);return 0;
            }
            catch(Exception error){throw new RuntimeException(error);}
        });
        env.rawset("print",(JavaFunction)(frame,count)->{for(int i=0;i<count;i++)System.out.print(frame.get(i)+(i+1==count?"\n":" "));return 0;});
        String keyTest=Files.readString(root.resolve("tests/keybind_behavior.lua"));
        keyTest=keyTest.replace("dofile(\"build/tests/Viewpoint_Options.lua\")",
            "Viewpoint.Keys.waits=function()return false end\nViewpoint.Keys.capturedMouse=function(b)return 'MOUSE'..b end\ndofile(\"build/tests/Viewpoint_Options.lua\")");
        run(thread,env,keyTest,"keybind-behavior");
        // A fresh environment exercises the real 0.1.6 frame caps and native Lua adapters.
        env=platform.newEnvironment();thread=new KahluaThread(platform,env);thread.debugOwnerThread=Thread.currentThread();
        zombie.Lua.LuaManager.env=env;AddonText.register(env);
        JSONObject ui=new JSONObject(Files.readString(root.resolve("Contents/mods/LaoYuTranslationJava/common/media/lua/shared/Translate/CN/UI.json")));
        KahluaTable environment=env;
        env.rawset("getText",(JavaFunction)(frame,count)->frame.push(ui.optString((String)frame.get(0),(String)frame.get(0))));
        env.rawset("TEST_LANG",(JavaFunction)(frame,count)->{Translator.setLanguage(Languages.instance.getByName((String)frame.get(0)));environment.rawset("LANG",frame.get(0));return 0;});
        env.rawset("TEST_LOAD",(JavaFunction)(frame,count)->{
            try {
                String name=(String)frame.get(0);
                Path file=name.startsWith("Viewpoint_")?scripts.resolve(name):root.resolve("Contents/mods/LaoYuTranslationJava/common/media/lua/client/"+name);
                run(frame.getThread(),environment,Files.readString(file),name);return 0;
            } catch(Exception error){throw new RuntimeException(error);}
        });
        env.rawset("print",(JavaFunction)(frame,count)->{for(int i=0;i<count;i++)System.out.print(frame.get(i)+(i+1==count?"\n":" "));return 0;});
        env.rawset("assert",(JavaFunction)(frame,count)->{
            if(count==0 || frame.get(0)==null || Boolean.FALSE.equals(frame.get(0)))
                throw new AssertionError((count>1?frame.get(1):"assertion failed")+"\n"+frame.coroutine.getCurrentStackTrace(0,20,0));
            for(int i=0;i<count;i++)frame.push(frame.get(i));return count;
        });
        run(thread,env,Files.readString(root.resolve("tests/viewpoint016_behavior.lua")),"viewpoint016_behavior.lua");
        verifyTheme();
    }

    private static void verifyTheme()throws Exception {
        ImGuiContext context=CnFont.createContext();ImGui.setCurrentContext(context);
        try {
            Class<?> theme=Class.forName("viewpoint.platform.Theme");
            Method fit=theme.getDeclaredMethod("fit",float.class,ImGuiImplGl3.class);fit.setAccessible(true);
            Field fonts=theme.getDeclaredField("fonts");fonts.setAccessible(true);
            ImGuiImplGl3 backend=new ImGuiImplGl3();
            for(float height:new float[]{1080,2160,1080}) {
                fit.invoke(null,height,backend);
                ImFont[] values=(ImFont[])fonts.get(null);
                if(values.length!=5)throw new AssertionError("Theme font sizes changed");
                for(ImFont font:values)for(int cp:"设置手柄相机图形世界光影汉化".codePoints().toArray())
                    if(font.findGlyphNoFallback(cp).ptr==0)throw new AssertionError("Theme lost Chinese glyph at "+height);
            }
            int uploads=FontCompatibilityVerification.Graphics.uploads;
            for(int i=0;i<600;i++)fit.invoke(null,1080f,backend);
            if(uploads!=FontCompatibilityVerification.Graphics.uploads)throw new AssertionError("Theme rebuilt warm fonts");
            System.out.println("PASS_VP016_REAL_THEME_5_FONT_SIZES_3_REBUILDS_600_WARM_FRAMES");
        } finally {ImGui.destroyContext(context);}
    }
}
