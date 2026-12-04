import java.nio.file.*;
import java.nio.charset.StandardCharsets;
import java.util.*;
import zombie.ZomboidFileSystem;
import zombie.gameStates.ChooseGameInfo;
import zombie.core.Core;

public final class Inventory {
    static String q(Object value) {
        if (value == null) return "null";
        StringBuilder out = new StringBuilder("\"");
        for (char c : value.toString().toCharArray()) {
            switch (c) {
                case '"': out.append("\\\""); break;
                case '\\': out.append("\\\\"); break;
                case '\n': out.append("\\n"); break;
                case '\r': out.append("\\r"); break;
                case '\t': out.append("\\t"); break;
                default: if (c < 32) out.append(String.format("\\u%04x", (int)c)); else out.append(c);
            }
        }
        return out.append('"').toString();
    }
    static String list(List<String> value) {
        if (value == null) return "[]";
        return "[" + String.join(",", value.stream().map(Inventory::q).toList()) + "]";
    }
    public static void main(String[] args) throws Exception {
        ZomboidFileSystem.instance.init();
        ArrayList<String> folders = new ArrayList<>();
        ZomboidFileSystem.instance.getAllModFolders(folders);
        int nativeCount = folders.size();
        var scan = ZomboidFileSystem.class.getDeclaredMethod("getAllModFoldersAux", String.class, List.class);
        scan.setAccessible(true);
        Path workshop = Path.of(args[1]);
        try (var items = Files.list(workshop)) {
            for (Path item : items.sorted().toList()) {
                Path mods = item.resolve("mods");
                if (Files.isDirectory(mods)) scan.invoke(ZomboidFileSystem.instance, mods.toString(), folders);
            }
        }
        List<String> records = new ArrayList<>();
        Set<String> seen = new HashSet<>();
        for (String folder : folders) {
            if (!seen.add(Path.of(folder).toAbsolutePath().normalize().toString())) continue;
            var m = ChooseGameInfo.readModInfo(folder);
            if (m == null || m.getId() == null) continue;
            records.add("{\"id\":" + q(m.getId()) + ",\"name\":" + q(m.getName())
                + ",\"description\":" + q(m.getDescription()) + ",\"author\":" + q(m.getAuthor())
                + ",\"version\":" + q(m.getModVersion()) + ",\"version_min\":" + q(m.getVersionMin())
                + ",\"version_max\":" + q(m.getVersionMax()) + ",\"category\":" + q(m.getCategory())
                + ",\"require\":" + list(m.getRequire()) + ",\"incompatible\":" + list(m.getIncompatible())
                + ",\"load_after\":" + list(m.getLoadAfter()) + ",\"url\":" + q(m.getUrl())
                + ",\"workshop_id\":" + q(m.getWorkshopID()) + ",\"source\":" + q(m.getSource())
                + ",\"directory\":" + q(m.getDir()) + ",\"version_directory\":" + q(m.getVersionDir())
                + ",\"common_directory\":" + q(m.getCommonDir()) + "}");
        }
        Files.writeString(Path.of(args[0]), "{\"game_version\":" + q(Core.getInstance().getGameVersion())
            + ",\"native_folders\":" + nativeCount + ",\"mods\":[" + String.join(",\n", records) + "]}\n", StandardCharsets.UTF_8);
        System.out.println("Game=" + Core.getInstance().getGameVersion() + " nativeFolders=" + nativeCount + " parsed=" + records.size());
    }
}
