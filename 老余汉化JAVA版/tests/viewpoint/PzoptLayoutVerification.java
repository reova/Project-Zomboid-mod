package laoyu.pzopt;

import java.nio.file.*;
import java.util.*;
import org.json.*;
import se.krka.kahlua.j2se.J2SEPlatform;
import se.krka.kahlua.luaj.compiler.LuaCompiler;
import se.krka.kahlua.vm.*;

public final class PzoptLayoutVerification {
    public static void main(String[] args) throws Exception {
        Path root=Path.of(args[0]);
        Path upstream=Path.of(args[1]);
        JSONObject ui=new JSONObject(Files.readString(root.resolve("Contents/mods/LaoYuTranslationJava/common/media/lua/shared/Translate/CN/UI.json")));
        J2SEPlatform platform=new J2SEPlatform();KahluaTable env=platform.newEnvironment();
        KahluaThread thread=new KahluaThread(platform,env);thread.debugOwnerThread=Thread.currentThread();
        LuaCompiler.rewriteEvents=false;LayoutText.register(env);
        env.rawset("getText",(JavaFunction)(f,n)->f.push(ui.optString((String)f.get(0),(String)f.get(0))));
        env.rawset("print",(JavaFunction)(f,n)->{for(int i=0;i<n;i++)System.out.print(f.get(i)+(i+1==n?"\n":" "));return 0;});
        env.rawset("measure",(JavaFunction)(f,n)->{
            Object old=env.rawget("MEASURE_CALLS");env.rawset("MEASURE_CALLS",old instanceof Double d?d+1:1d);
            String text=(String)f.get(0);double width=text.codePoints().mapToDouble(cp->cp>127?12:6).sum();return f.push(width);
        });
        for(String file:List.of("tests/pzopt_boot.lua","Contents/mods/LaoYuTranslationJava/common/media/lua/client/LaoYu_PzoptData.lua","Contents/mods/LaoYuTranslationJava/common/media/lua/client/LaoYu_PzoptLocalization.lua"))
            thread.call(LuaCompiler.loadstring(Files.readString(root.resolve(file)),file,env),null);
        String source=Files.readString(upstream);
        int wrapFrom=source.indexOf("local function wrap(s, font, maxW)"),wrapTo=source.indexOf("-- ----",wrapFrom);
        int clipFrom=source.indexOf("local function clipText(font, s, w)"),clipTo=source.indexOf("-- the lines of a text at a width",clipFrom);
        if(wrapFrom<0 || wrapTo<0 || clipFrom<0 || clipTo<0)throw new AssertionError("upstream layout helpers changed");
        String helpers="local function textW(font,s)return measure(s)end\n"+source.substring(wrapFrom,wrapTo)+source.substring(clipFrom,clipTo)+
            "\nLayoutFixture={clip=function(...)return clipText(...)end,wrap=function(...)return wrap(...)end}";
        thread.call(LuaCompiler.loadstring(helpers,"pzopt_mainscreen_menu.lua",env),null);
        thread.call(LuaCompiler.loadstring(Files.readString(root.resolve("tests/pzopt_layout_behavior.lua")),"layout-test",env),null);
    }
}
