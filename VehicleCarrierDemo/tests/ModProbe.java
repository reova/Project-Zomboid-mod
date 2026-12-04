import zombie.ZomboidFileSystem;
import zombie.gameStates.ChooseGameInfo;
import java.nio.file.Path;
import java.util.ArrayList;
public class ModProbe {
 public static void main(String[] args) throws Exception {
  ZomboidFileSystem.instance.init();
  var mod=ChooseGameInfo.readModInfo(args[0]);
  if(mod==null || !"Flatbed Recovery Truck".equals(mod.getId())) throw new AssertionError("Mod discovery failed");
  if(!"42".equals(ZomboidFileSystem.instance.getModVersionDirName(Path.of(args[0])))) throw new AssertionError("Version directory");
  System.out.println("PASS: game mod parser ID="+mod.getId()+" versionDir=42");
 }
}
