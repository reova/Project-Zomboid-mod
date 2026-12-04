import java.nio.file.*;
import java.util.*;
import org.json.*;
import se.krka.kahlua.j2se.J2SEPlatform;
import se.krka.kahlua.luaj.compiler.LuaCompiler;
import se.krka.kahlua.vm.*;
public class DebugScreenshotProbe {
 public static void main(String[] args)throws Exception {
  Path root=Path.of(args[0]);Path common=root.resolve("Contents/mods/老余自用汉化/common");
  JSONObject ui=new JSONObject(Files.readString(common.resolve("media/lua/shared/Translate/CN/UI.json")));
  JSONObject map=new JSONObject(Files.readString(root.resolve("reports/debug-20260916/mapping.json")));
  Map<String,String> expected=new LinkedHashMap<>();
  expected.put("Tile Report: blends_grassoverlays_01_45","地块报告：blends_grassoverlays_01_45");
  expected.put("Coordinates Report x: 8378, y: 10000, z: 0","坐标报告 x: 8378, y: 10000, z: 0");
  expected.put("Seed: txXbUvHQLEgozdox","种子：txXbUvHQLEgozdox");
  expected.put("Brush Tool","笔刷工具");expected.put("Ramps","坡道");expected.put("Vehicle","车辆");
  for(String suffix:List.of("Jump","Landmine!"))expected.put("BaseVehicle - "+suffix,String.format(ui.getString(map.getJSONObject("%s - "+suffix).getString("key")),"BaseVehicle"));
  var platform=new J2SEPlatform();var env=platform.newEnvironment();LuaCompiler.rewriteEvents=false;
  env.rawset("getText",(JavaFunction)(frame,n)->frame.push(ui.optString((String)frame.get(0),(String)frame.get(0))));
  var thread=new KahluaThread(platform,env);thread.debugOwnerThread=Thread.currentThread();
  String boot="require=function()end; getDebug=function()return false end; Translator={getLanguage=function()return {name=function()return 'CN'end}end}; LaoYuFullMenuRuntime={translate=function(x)return x end}; ISTickBox={setWidthToFit=function()end}; ISContextMenu={drawText=function()end,render=function()end}; ISRichTextPanel={}; table.sort=table.sort or function(t,f) for i=2,#t do local v=t[i];local j=i-1;while j>=1 and f(v,t[j]) do t[j+1]=t[j];j=j-1 end;t[j+1]=v end end;";
  thread.call(LuaCompiler.loadstring(boot,"boot",env),null);
  for(String name:List.of("LaoYu_VanillaDebugData.lua","LaoYu_VanillaDebugRuntime.lua","LaoYu_DebugContextData.lua","LaoYu_DebugContextRuntime.lua"))thread.call(LuaCompiler.loadstring(Files.readString(common.resolve("media/lua/client/"+name)),name,env),null);
  Object fn=((KahluaTable)env.rawget("LaoYuDebugContextRuntime")).rawget("translate");
  for(var entry:expected.entrySet()) {
   Object result=thread.call(fn,entry.getKey(),null,null);
   if(!entry.getValue().equals(result))throw new AssertionError(entry.getKey()+" -> "+result+" expected "+entry.getValue());
  }
  System.out.println("PASS_SCREENSHOT_8_LABELS_REAL_DATA_DEBUG_FALSE");
 }
}
