import java.nio.file.*;
import java.util.*;
import java.util.regex.*;
import org.json.*;
import se.krka.kahlua.j2se.J2SEPlatform;
import se.krka.kahlua.luaj.compiler.LuaCompiler;
import se.krka.kahlua.vm.*;
public class NativeRuntimeMessageProbe {
 public static void main(String[] args)throws Exception {
  Path root=Path.of(args[0]),client=root.resolve("Contents/mods/老余自用汉化/common/media/lua/client");
  JSONObject ui=new JSONObject(Files.readString(root.resolve("Contents/mods/老余自用汉化/common/media/lua/shared/Translate/CN/UI.json")));
  JSONObject mappings=new JSONObject(Files.readString(root.resolve("reports/review-20261002/runtime-mapping.json")));
  var platform=new J2SEPlatform();var env=platform.newEnvironment();LuaCompiler.rewriteEvents=false;
  env.rawset("getText",(JavaFunction)(frame,n)->frame.push(ui.optString((String)frame.get(0),(String)frame.get(0))));
  var thread=new KahluaThread(platform,env);thread.debugOwnerThread=Thread.currentThread();
  String boot="require=function()end; ACTIVE=true; LANG='CN'; Translator={getLanguage=function()return {name=function()return LANG end}end}; getActivatedMods=function()return {contains=function()return ACTIVE end}end; ISUIElement={};ISRichTextPanel={};LaoYuFullMenuData={};";
  thread.call(LuaCompiler.loadstring(boot,"boot",env),null);
  for(String name:List.of("LaoYu_FullMenuRuntime.lua","LaoYu_ReviewData.lua","LaoYu_ReviewRuntime.lua"))thread.call(LuaCompiler.loadstring(Files.readString(client.resolve(name)),name,env),null);
  Object fn=((KahluaTable)env.rawget("LaoYuFullMenuRuntime")).rawget("translate");int count=0;
  Pattern token=Pattern.compile("(?<!%)%(?!%)[-+ #0]*\\d*(?:\\.\\d+)?[sdf]");
  for(String source:mappings.keySet()) {
   String key=mappings.getJSONObject(source).getString("key");String target=ui.getString(key);
   var matcher=token.matcher(source);List<Object> values=new ArrayList<>();
   while(matcher.find()) {char type=matcher.group().charAt(matcher.group().length()-1);if(type=='s')values.add("参数原值\n详情");else if(type=='d')values.add(3);else values.add(3.25);}
   String english=values.isEmpty()?source:String.format(Locale.ROOT,source,values.toArray());
   String expected=values.isEmpty()?target:String.format(Locale.ROOT,target,values.toArray());
   Object result=thread.call(fn,english,null,null);
   if(!expected.equals(result))throw new AssertionError(source+" -> "+result+" expected "+expected);
   env.rawset("ACTIVE",false);if(!english.equals(thread.call(fn,english,null,null)))throw new AssertionError("inactive modified");env.rawset("ACTIVE",true);
   env.rawset("LANG","EN");if(!english.equals(thread.call(fn,english,null,null)))throw new AssertionError("English modified");env.rawset("LANG","CN");count++;
  }
  System.out.println("PASS_RUNTIME_MESSAGES="+count+" including multiline parameters, inactive mods, English language");
 }
}
