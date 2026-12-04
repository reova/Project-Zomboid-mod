package laoyu.viewpoint;

import viewpoint.iris.IrisPack;
import java.nio.file.*;
import java.util.*;
import org.json.*;

public final class ShaderInventory {
    public static void main(String[] args) throws Exception {
        JSONArray packs = new JSONArray();
        try (var files=Files.list(Path.of(args[0]))) {
            for (Path path:files.sorted().toList()) {
                if (!path.toString().endsWith(".zip")) continue;
                JSONObject row=new JSONObject().put("file",path.getFileName().toString());
                try {
                    IrisPack pack=IrisPack.load(path.toFile(),Map.of());
                    JSONArray options=new JSONArray();
                    for (var option:pack.options.all()) options.put(new JSONObject()
                        .put("name",option.name()).put("kind",option.kind().name())
                        .put("default",option.fallback()).put("values",option.values()));
                    row.put("id",pack.id).put("options",options)
                        .put("screens",pack.defaults.screens).put("profiles",pack.defaults.profiles.keySet());
                    pack.source.close();
                } catch (Throwable error) { row.put("error",error.toString()); }
                packs.put(row);
            }
        }
        Files.writeString(Path.of(args[1]),packs.toString(2));
    }
}
