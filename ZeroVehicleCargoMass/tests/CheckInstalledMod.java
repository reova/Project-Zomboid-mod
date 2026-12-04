import java.nio.file.Path;
import java.util.ArrayList;
import zombie.ZomboidFileSystem;
import zombie.gameStates.ChooseGameInfo;

/** Run from the game directory with projectzomboid.jar on the classpath. */
public class CheckInstalledMod {
    public static void main(String[] args) throws Exception {
        Path expected = Path.of(args[0]).toAbsolutePath().normalize();
        ZomboidFileSystem.instance.init();
        ArrayList<String> folders = new ArrayList<>();
        ZomboidFileSystem.instance.getAllModFolders(folders);
        if (folders.stream().map(p -> Path.of(p).toAbsolutePath().normalize()).noneMatch(expected::equals)) {
            throw new IllegalStateException("Local mod root was not discovered");
        }
        ChooseGameInfo.Mod mod = ChooseGameInfo.readModInfo(expected.toString());
        if (mod == null || !"ZeroVehicleCargoMass".equals(mod.getId())) {
            throw new IllegalStateException("Game could not parse the expected mod ID");
        }
        System.out.println("PASS: game discovered and parsed " + mod.getId());
        System.out.println("versionDirectory=" + ZomboidFileSystem.instance.getModVersionDirName(expected));
    }
}
