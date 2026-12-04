import java.nio.file.*;
import java.util.*;
import zombie.debug.DebugOptions;
import org.json.*;
public class DumpDebugFlags {
 public static void main(String[] args) throws Exception {
  JSONArray list=new JSONArray();
  var options=DebugOptions.instance;
  for(int i=0;i<options.getOptionCount();i++) {
   var o=options.getOptionByIndex(i);
   list.put(new JSONObject().put("name",o.getName()).put("tooltip",o.getTooltip()));
  }
  Files.writeString(Path.of(args[0]),list.toString(2));
  System.out.println("DEBUG_FLAGS="+list.length());
 }
}
