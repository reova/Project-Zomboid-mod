import java.nio.file.*;
import java.util.*;
import java.lang.reflect.*;
import java.util.function.Function;
import org.json.JSONObject;
import zombie.core.*;
public class NativeTranslationProbe {
 public static void main(String[] args) throws Exception {
  zombie.ZomboidFileSystem.instance.init();
  Languages.instance.init();
  Language cn=Languages.instance.getByName("CN");
  if(cn==null) throw new AssertionError("CN missing");
  var method=Translator.class.getDeclaredMethod("tryFillMapFromFile",String.class,String.class,Map.class,Language.class,Function.class);
  method.setAccessible(true);
  Path common=Path.of(args[0]);int count=0;
  try(var files=Files.list(common.resolve("media/lua/shared/Translate/CN"))) {
   for(Path p:files.filter(p->p.toString().endsWith(".json")).toList()) {
    String cat=p.getFileName().toString().replace(".json","");
    Map<String,String> parsed=new HashMap<>();
    method.invoke(null,common.toString(),cat,parsed,cn,Function.identity());
    var expected=new JSONObject(Files.readString(p)).toMap();
    if(!parsed.equals(expected))throw new AssertionError(cat+" mismatch");
    count+=parsed.size();
    if(cat.equals("Recipes")) {
     var field=Translator.class.getDeclaredField("recipe");field.setAccessible(true);
     @SuppressWarnings("unchecked") Map<String,String> target=(Map<String,String>)field.get(null);
     target.putAll(parsed);
     for(var entry:parsed.entrySet())if(!Translator.getRecipeName(entry.getKey()).equals(entry.getValue()))throw new AssertionError(entry.getKey());
     System.out.println("NATIVE_RECIPE_KEYS="+parsed.size());
    }
   }
  }
  System.out.println("PASS_NATIVE_TRANSLATIONS="+count);
 }
}
