import java.nio.file.*;
import java.util.*;
import org.json.*;
import se.krka.kahlua.j2se.J2SEPlatform;
import se.krka.kahlua.luaj.compiler.LuaCompiler;
import se.krka.kahlua.vm.*;

public class NativeUpstreamProbe {
    public static void main(String[] args) throws Exception {
        Path root=Path.of(args[0]), client=root.resolve("Contents/mods/老余自用汉化/common/media/lua/client");
        JSONObject ui=new JSONObject(Files.readString(root.resolve("Contents/mods/老余自用汉化/common/media/lua/shared/Translate/CN/UI.json")));
        JSONObject mappings=new JSONObject(Files.readString(root.resolve("reports/upstream-20261009/runtime-mapping.json")));
        var platform=new J2SEPlatform(); var env=platform.newEnvironment(); LuaCompiler.rewriteEvents=false;
        env.rawset("getText",(JavaFunction)(frame,n)->frame.push(ui.optString((String)frame.get(0),(String)frame.get(0))));
        var thread=new KahluaThread(platform,env); thread.debugOwnerThread=Thread.currentThread();
        String boot="require=function()end; ACTIVE=true; LANG='CN'; Translator={getLanguage=function()return {name=function()return LANG end}end}; getActivatedMods=function()return {contains=function()return ACTIVE end}end; ISUIElement={};ISRichTextPanel={};LaoYuFullMenuData={};";
        thread.call(LuaCompiler.loadstring(boot,"boot",env),null);
        for(String name:List.of("LaoYu_FullMenuData.lua","LaoYu_FullMenuRuntime.lua","LaoYu_ReviewData.lua","LaoYu_ReviewRuntime.lua","LaoYu_UpstreamData.lua","LaoYu_UpstreamRuntime.lua"))
            thread.call(LuaCompiler.loadstring(Files.readString(client.resolve(name)),name,env),null);
        Object fn=((KahluaTable)env.rawget("LaoYuFullMenuRuntime")).rawget("translate"); int count=0;
        for(String source:mappings.keySet()) {
            String key=mappings.getJSONObject(source).getString("key"), target=ui.getString(key);
            String english=source.replace("%s","原始参数\n123"), expected=target.replace("%s","原始参数\n123");
            Object result=thread.call(fn,english,null,null);
            if(!expected.equals(result))throw new AssertionError(source+" -> "+result+" expected "+expected);
            env.rawset("ACTIVE",false);
            if(!english.equals(thread.call(fn,english,null,null)))throw new AssertionError("inactive modified");
            env.rawset("ACTIVE",true); env.rawset("LANG","EN");
            if(!english.equals(thread.call(fn,english,null,null)))throw new AssertionError("English modified");
            env.rawset("LANG","CN"); count++;
        }
        int syntax=0;
        try(var files=Files.list(client)) {
            for(Path p:files.filter(p->p.toString().endsWith(".lua")).toList()) {
                LuaCompiler.loadstring(Files.readString(p),p.toString(),env);syntax++;
            }
        }
        var behaviorEnv=platform.newEnvironment();var behaviorThread=new KahluaThread(platform,behaviorEnv);
        behaviorThread.debugOwnerThread=Thread.currentThread();
        String code="function runFullMenu()\n"+Files.readString(root.resolve("tools/full_menu_runtime.lua"))+"\nend\n"+
            Files.readString(root.resolve("tests/full_menu_runtime_test.lua")).replace("dofile(\"tools/full_menu_runtime.lua\")","runFullMenu()");
        behaviorThread.call(LuaCompiler.loadstring(code,"full-menu-regression",behaviorEnv),null);
        System.out.println("PASS_UPSTREAM_RUNTIME="+count+" PASS_PRODUCTION_LUA_SYNTAX="+syntax);
    }
}
