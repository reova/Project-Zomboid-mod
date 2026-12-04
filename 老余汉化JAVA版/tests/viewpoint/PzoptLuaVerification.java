package laoyu.pzopt;

import java.nio.file.*;
import java.util.*;
import org.json.*;
import se.krka.kahlua.j2se.J2SEPlatform;
import se.krka.kahlua.luaj.compiler.LuaCompiler;
import se.krka.kahlua.vm.*;

public final class PzoptLuaVerification {
    public static void main(String[] args)throws Exception {
        Path root=Path.of(args[0]);
        JSONObject ui=new JSONObject(Files.readString(root.resolve("Contents/mods/LaoYuTranslationJava/common/media/lua/shared/Translate/CN/UI.json")));
        J2SEPlatform platform=new J2SEPlatform();KahluaTable env=platform.newEnvironment();
        LayoutText.register(env);
        LuaCompiler.rewriteEvents=false;
        env.rawset("getText",(JavaFunction)(frame,n)->{
            Object old=env.rawget("TEXT_CALLS");env.rawset("TEXT_CALLS",old instanceof Double value?value+1:1d);
            return frame.push(ui.optString((String)frame.get(0),(String)frame.get(0)));
        });
        env.rawset("print",(JavaFunction)(frame,n)->{for(int i=0;i<n;i++)System.out.print(String.valueOf(frame.get(i))+(i+1==n?"\n":" "));return 0;});
        KahluaThread thread=new KahluaThread(platform,env);thread.debugOwnerThread=Thread.currentThread();
        Path client=root.resolve("Contents/mods/LaoYuTranslationJava/common/media/lua/client");
        for(Path file:List.of(root.resolve("tests/pzopt_boot.lua"),client.resolve("LaoYu_PzoptData.lua"),client.resolve("LaoYu_PzoptLocalization.lua")))
            thread.call(LuaCompiler.loadstring(Files.readString(file),file.getFileName().toString(),env),null);
        Object translate=((KahluaTable)env.rawget("LaoYuPzoptLocalization")).rawget("translate");
        env.rawset("CN_QUERY","光照");
        JSONObject manifest=new JSONObject(Files.readString(root.resolve("mod_manifest.json")));
        JSONObject review=new JSONObject(Files.readString(root.resolve(manifest.getJSONObject("targets").getJSONObject("PZ_Optimization").getString("reviewFile"))));
        int count=0;
        for(Object item:review.getJSONArray("records")) {
            JSONObject row=(JSONObject)item;if(row.isNull("translation"))continue;
            String source=row.getString("source"),expected=row.getString("translation");
            Object result=thread.call(translate,source,null,null);
            if(!expected.equals(result))throw new AssertionError(row.getInt("id")+" "+source+" -> "+result);
            count++;
        }
        System.out.println("PASS_PZOPT_LUA_DISPLAY_TEXTS="+count);
        Path upstream=Path.of(args[1]);
        String options=Files.readString(upstream.resolve("pzopt-classes/media/lua/client/pzopt/pzopt_optimizations_options.lua"));
        String fixture="PZOPT_UPDATE_FIXTURE={memory="+tableAt(options,"title = \"Java memory and garbage collector\"")+
            ",floor="+tableAt(options,"key = \"floorDecalsPerFrame\"")+
            ",mirror="+tableAt(options,"key = \"mirrorsCutawayHoldMs\"")+",added={";
        ArrayList<String> added=new ArrayList<>();
        for(String key:List.of("entityShadows","entityShadowFormPct","entityShadowCasters","entityShadowSelf",
                "entityShadowImpostors","entityShadowTorches","entityShadowAoPct","entityShadowClouds","mirrorsProps","mirrorsPropGlassPct",
                "shaderWarmup","ripples","ripplesStrengthPct","ripplesVehicles","ripplesPerSec","ripplesMode","mirrorsWallMirrors"))
            added.add(tableAt(options,"key = \""+key+"\""));
        fixture+=String.join(",",added)+"}}";
        thread.call(LuaCompiler.loadstring(fixture,"real-upstream-settings",env),null);
        thread.call(LuaCompiler.loadstring(Files.readString(root.resolve("tests/pzopt_update_boot.lua")),"update-boot",env),null);
        thread.call(LuaCompiler.loadstring(Files.readString(upstream.resolve("pzopt-classes/media/lua/shared/pzopt/pzopt_keybinding.lua")),"real-upstream-keybinding",env),null);
        thread.call(LuaCompiler.loadstring(Files.readString(root.resolve("tests/pzopt_update_behavior.lua")),"update-behavior",env),null);
        thread.call(LuaCompiler.loadstring(Files.readString(root.resolve("tests/pzopt_behavior.lua")),"behavior",env),null);
        env.rawset("ACTIVE",true);
        thread.call(LuaCompiler.loadstring(Files.readString(root.resolve("tests/pzopt_probe_behavior.lua")),"probe",env),null);
    }

    private static String tableAt(String source,String marker) {
        int at=source.indexOf(marker);
        if(at<0)throw new AssertionError("upstream setting changed: "+marker);
        int start=source.lastIndexOf('{',at),depth=0;
        char quote=0;
        for(int i=start;i<source.length();i++) {
            char c=source.charAt(i);
            if(quote!=0) {
                if(c=='\\')i++;
                else if(c==quote)quote=0;
            } else if(c=='\'' || c=='"')quote=c;
            else if(c=='{')depth++;
            else if(c=='}' && --depth==0)return source.substring(start,i+1);
        }
        throw new AssertionError("unclosed upstream table: "+marker);
    }
}
