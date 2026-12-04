import java.nio.file.*;
import javax.imageio.ImageIO;
import zombie.core.znet.SteamWorkshopItem;

public final class ValidateWorkshop {
    public static void main(String[] args) throws Exception {
        zombie.ZomboidFileSystem.instance.init();
        Path root = Path.of(args[0]);
        SteamWorkshopItem item = new SteamWorkshopItem(root.toString());
        if (!item.readWorkshopTxt()) throw new AssertionError("Cannot read workshop.txt");
        if (!item.getTitle().contains("强制室内区域") || !item.getTitle().contains("Force Indoor Area"))
            throw new AssertionError("Bilingual title missing");
        for (String tag : item.getTags()) if (!SteamWorkshopItem.getAllowedTags().contains(tag))
            throw new AssertionError("Unknown tag: " + tag);
        String error = item.validatePreviewImage(root.resolve("preview.png"));
        if (error != null) throw new AssertionError("Preview rejected: " + error);
        error = item.validateContents();
        if (error != null) throw new AssertionError("Contents rejected: " + error);
        var image = ImageIO.read(root.resolve("preview.png").toFile());
        if (image.getWidth() != 256 || image.getHeight() != 256) throw new AssertionError("Preview must be 256x256");
        Path mod = root.resolve("Contents/mods/ForceIndoorArea/42");
        for (String file : new String[]{"mod.info", "poster.png", "icon.png", "media/java/shared/ForceIndoorArea.jar",
                "media/lua/shared/FIA/State.lua", "media/lua/client/FIA/Menu.lua", "media/lua/client/FIA/Selection.lua",
                "media/lua/client/FIA/Manager.lua", "media/lua/client/FIA/Regions.lua",
                "media/lua/client/FIA/Layout.lua",
                "media/lua/shared/Translate/CN/IG_UI.json", "media/lua/shared/Translate/EN/IG_UI.json"})
            if (!Files.isRegularFile(mod.resolve(file))) throw new AssertionError("Missing: " + file);
        if (Files.size(root.resolve("preview.png")) >= 1024 * 1024) throw new AssertionError("Preview exceeds 1 MiB");
        System.out.println("PASS native Workshop validation: " + item.getTitle() + ", preview=256x256, tags=" + item.getTags());
    }
}
