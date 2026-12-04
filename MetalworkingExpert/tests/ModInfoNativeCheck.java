import java.nio.file.Path;
import java.nio.file.Paths;
import zombie.ZomboidFileSystem;
import zombie.gameStates.ChooseGameInfo;

public final class ModInfoNativeCheck {
    public static void main(String[] args) throws Exception {
        if (args.length != 1) {
            throw new IllegalArgumentException("Provide the Mod root directory");
        }

        Path modRoot = Paths.get(args[0]).toAbsolutePath().normalize();
        String selectedLayer = ZomboidFileSystem.instance.getModVersionDirName(modRoot);
        if (!"42.20".equals(selectedLayer)) {
            throw new IllegalStateException("Expected 42.20 layer, got " + selectedLayer);
        }

        ZomboidFileSystem.instance.init();
        ChooseGameInfo.Mod mod = ChooseGameInfo.readModInfo(modRoot.toString());
        if (mod == null) {
            throw new IllegalStateException("Game metadata parser returned null");
        }
        if (!"MetalworkingExpert".equals(mod.getId())) {
            throw new IllegalStateException("Wrong Mod id: " + mod.getId());
        }
        if (!"42.20".equals(mod.getVersionMin().toString())) {
            throw new IllegalStateException("Wrong minimum version: " + mod.getVersionMin());
        }
        if (mod.getPacks().size() != 0 || mod.getTileDefs().size() != 0) {
            throw new IllegalStateException("Unexpected packs or tile definitions");
        }

        System.out.println("OK native mod metadata: id=MetalworkingExpert, layer=42.20, versionMin=42.20");
    }
}

