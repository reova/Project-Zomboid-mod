import java.nio.file.*;
import java.util.jar.*;
import java.lang.reflect.*;
import org.json.*;
public class DumpDebugStories {
 public static void main(String[] args) throws Exception {
  JSONArray rows=new JSONArray();JSONArray errors=new JSONArray();
  try(JarFile jar=new JarFile(args[0])) {
   for(var entry:java.util.Collections.list(jar.entries())) {
    String name=entry.getName();
    if(!name.startsWith("zombie/randomizedWorld/")||!name.endsWith(".class")||name.contains("$"))continue;
    try {
     Class<?> cls=Class.forName(name.replace('/','.').replace(".class",""));
     if(Modifier.isAbstract(cls.getModifiers()))continue;
     Object instance=cls.getConstructor().newInstance();
     String label=(String)cls.getMethod("getName").invoke(instance);
     if(label!=null&&!label.isBlank())rows.put(new JSONObject().put("class",cls.getName()).put("name",label));
    } catch(Throwable t) {errors.put(name+": "+t.getClass().getSimpleName());}
   }
  }
  Files.writeString(Path.of(args[1]),new JSONObject().put("rows",rows).put("unavailable",errors).toString(2));
  System.out.println("STORIES="+rows.length()+" UNAVAILABLE="+errors.length());
 }
}
