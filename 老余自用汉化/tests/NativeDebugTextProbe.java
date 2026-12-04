import java.nio.file.*;
import java.util.*;
import java.lang.reflect.*;
import java.util.function.Function;
import org.json.*;
import zombie.core.*;
public class NativeDebugTextProbe {
 public static void main(String[] args) throws Exception {
  zombie.ZomboidFileSystem.instance.init();Languages.instance.init();
  Language cn=Languages.instance.getByName("CN");Translator.setLanguage(cn);
  var method=Translator.class.getDeclaredMethod("tryFillMapFromFile",String.class,String.class,Map.class,Language.class,Function.class);method.setAccessible(true);
  String[][] cats={{"UI","ui"},{"IG_UI","igui"},{"ContextMenu","contextMenu"},{"Sandbox","sandbox"},{"Tooltip","tooltip"},{"SurvivalGuide","survivalGuide"}};
  for(String[] pair:cats) {
   var field=Translator.class.getDeclaredField(pair[1]);field.setAccessible(true);
   @SuppressWarnings("unchecked") Map<String,String> map=(Map<String,String>)field.get(null);
   for(String root:List.of(args[0],args[1])) method.invoke(null,root,pair[0],map,cn,Function.identity());
  }
  JSONObject mappings=new JSONObject(Files.readString(Path.of(args[2])));int count=0;
  for(String source:mappings.keySet()) {
   String key=mappings.getJSONObject(source).getString("key");
   String text=Translator.getText(key);
   if(text.equals(key)||!text.matches("(?s).*[\\x{3400}-\\x{9FFF}].*"))throw new AssertionError(source+" -> "+key+" -> "+text);
   count++;
  }
  System.out.println("PASS_NATIVE_DEBUG_LOOKUPS="+count);
 }
}
