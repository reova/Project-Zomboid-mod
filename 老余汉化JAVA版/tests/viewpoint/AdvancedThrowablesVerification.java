package laoyu.viewpoint;

import java.nio.file.*;
import org.json.*;
import se.krka.kahlua.j2se.J2SEPlatform;
import se.krka.kahlua.luaj.compiler.LuaCompiler;
import se.krka.kahlua.vm.*;

public final class AdvancedThrowablesVerification {
    public static void main(String[] args) throws Exception {
        Path root=Path.of(args[0]),upstream=Path.of(args[1]);
        JSONObject ui=new JSONObject(Files.readString(root.resolve("Contents/mods/LaoYuTranslationJava/common/media/lua/shared/Translate/CN/UI.json")));
        J2SEPlatform platform=new J2SEPlatform();KahluaTable env=platform.newEnvironment();
        KahluaThread thread=new KahluaThread(platform,env);thread.debugOwnerThread=Thread.currentThread();LuaCompiler.rewriteEvents=false;
        env.rawset("getText",(JavaFunction)(f,n)->f.push(ui.optString((String)f.get(0),(String)f.get(0))));
        env.rawset("print",(JavaFunction)(f,n)->{for(int i=0;i<n;i++)System.out.print(f.get(i)+(i+1==n?"\n":" "));return 0;});
        Path client=root.resolve("Contents/mods/LaoYuTranslationJava/common/media/lua/client");
        for(Path p:new Path[]{root.resolve("tests/advanced_throwables_boot.lua"),client.resolve("LaoYu_JavaModOptionsTitles.lua"),
                upstream.resolve("media/lua/client/VAT/VAT_Options.lua"),client.resolve("LaoYu_AdvancedThrowablesLocalization.lua"),
                root.resolve("tests/advanced_throwables_behavior.lua")})
            thread.call(LuaCompiler.loadstring(Files.readString(p),p.getFileName().toString(),env),null);
    }
}
