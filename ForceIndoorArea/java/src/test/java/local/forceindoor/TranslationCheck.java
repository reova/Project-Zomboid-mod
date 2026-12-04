package local.forceindoor;

import java.lang.reflect.Method;
import java.nio.file.Path;
import java.util.*;
import java.util.function.Function;
import zombie.core.*;

final class TranslationCheck {
    static void run(Path root) throws Exception {
        zombie.ZomboidFileSystem.instance.init();
        Languages.instance.init();
        Method load = Translator.class.getDeclaredMethod("tryFillMapFromFile", String.class, String.class,
            Map.class, Language.class, Function.class);
        load.setAccessible(true);
        String base = root.resolve("Contents/mods/ForceIndoorArea/42").toString();
        Map<String, String> cn = new HashMap<>(), en = new HashMap<>();
        load.invoke(null, base, "IG_UI", cn, Languages.instance.getByName("CN"), Function.identity());
        load.invoke(null, base, "IG_UI", en, Languages.instance.getByName("EN"), Function.identity());
        TestMain.check("强制室内区域".equals(cn.get("IGUI_FIA_Title")), "native translator reads Chinese JSON");
        TestMain.check("Force Indoor Area".equals(en.get("IGUI_FIA_Title")), "native translator reads English JSON");
        TestMain.check(cn.keySet().equals(en.keySet()), "Chinese and English translations cover the same keys");
        TestMain.check("删除整区".equals(cn.get("IGUI_FIA_DeleteArea")), "manager button has Chinese text");
        TestMain.check(en.get("IGUI_FIA_EraseTiles").equals("Erase single tiles"), "manager button has English text");
    }
}
