package laoyu.viewpoint;

import java.nio.file.*;
import java.util.*;
import java.util.jar.*;
import java.lang.reflect.*;
import imgui.*;
import zombie.core.*;

/** Real game translator, JVM verifier, and native ImGui font-atlas checks. */
public final class ViewpointVerification {
    private static void eq(Object expected, Object actual) {
        if (!Objects.equals(expected, actual)) throw new AssertionError(expected + " != " + actual);
    }
    public static void main(String[] args) throws Exception {
        zombie.ZomboidFileSystem.instance.init();
        Languages.instance.init();
        Translator.setLanguage(Languages.instance.getByName("CN"));
        eq("图形", UiText.text("Graphics"));
        verifyMemoryCaps();
        String fov="Field of view##view.verticalFov";
        if(!UiText.label(fov).endsWith("###"+fov))throw new AssertionError("control ID changed");
        eq("图形###constant", UiText.label("Graphics###constant"));
        for(var entry:Strings.TEXT.entrySet())eq(entry.getValue(),UiText.text(entry.getKey()));
        // 0.1.7-rc4: concatenated item counts, junk colour, and the pad-binding tooltip (description, hint, key) drawn as three lines
        eq("3 件物品", UiText.text("3 items"));
        eq("1 件物品", UiText.text("1 item"));
        eq("黑色", UiText.text("Black"));
        String padHint="Click its button, then press a button of the pad you play with, with any others it needs held (LB + Y). The game still sees the buttons.";
        String padDescription="While the loot menu shows an item: uses or equips it, as a double-click in the game's inventory does. None by default: every button is the game's otherwise. The game does not see the press then.";
        String padTooltip=UiText.text(padDescription+"\n"+padHint+"\npad.lootUse (viewpoint-live.properties)");
        if(!padTooltip.startsWith(Strings.TEXT.get(padDescription)+"\n点击对应按钮") || !padTooltip.endsWith("\npad.lootUse (viewpoint-live.properties)") || padTooltip.contains("Click its button"))
            throw new AssertionError("pad binding tooltip: "+padTooltip);
        if(UiText.text(padHint+"\npad.lootUse (viewpoint-live.properties)").contains("Click its button"))throw new AssertionError("pad binding hint");
        for(String source:new String[]{"Shader Options","Controller","Zoom in indoors"})
            if(UiText.text(source).equals(source))throw new AssertionError("new UI untranslated: "+source);
        String originalTooltip = "Smooths jagged edges and shimmer.";
        String tooltip = UiText.text(originalTooltip + "\npack.default.cloudResolution (viewpoint-live.properties)");
        if (tooltip.contains("How finely") || !tooltip.endsWith("pack.default.cloudResolution (viewpoint-live.properties)"))
            throw new AssertionError("multiline tooltip");
        String[] original = {"Vanilla","Modern"};
        eq("现代", UiText.values(original)[1]);
        eq("Modern", original[1]);
        String[] cached=UiText.values(original);
        if(UiText.values(original)!=cached)throw new AssertionError("generic values are not reused");
        original[1]="Vanilla";
        String[] changed=UiText.values(original);
        if(changed==cached || !changed[1].equals(UiText.text("Vanilla")) || !cached[1].equals("现代"))
            throw new AssertionError("mutated value array reused stale cache");
        original[1]="Modern";
        eq(zombie.ui.UIFont.Small, UiText.font(zombie.ui.UIFont.CodeSmall));
        Translator.setLanguage(Languages.instance.getByName("EN"));
        eq("Graphics", UiText.text("Graphics"));
        eq("Graphics###Graphics##graphics", UiText.label("Graphics##graphics"));
        if (UiText.values(original) != original) throw new AssertionError("EN option array");
        eq(zombie.ui.UIFont.CodeSmall, UiText.font(zombie.ui.UIFont.CodeSmall));
        Translator.setLanguage(Languages.instance.getByName("CN"));
        eq("图形", UiText.text("Graphics"));
        System.out.println("PASS_LANGUAGE_IDS_VALUES_DYNAMIC_TOOLTIPS");

        DisplayTransformer transformer = new DisplayTransformer();
        int modified = 0;
        try (JarFile jar = new JarFile(args[0])) {
            for (var entry : Collections.list(jar.entries())) {
                if (!entry.getName().startsWith("viewpoint/") || !entry.getName().endsWith(".class")) continue;
                byte[] bytes = jar.getInputStream(entry).readAllBytes();
                String name = entry.getName().substring(0,entry.getName().length()-6);
                byte[] patched = transformer.transform(null,name,null,null,bytes);
                if (patched != null) {
                    // The agent installs the same transformer on these real classes.
                    Class.forName(name.replace('/','.'),false,ViewpointVerification.class.getClassLoader()).getDeclaredMethods();
                    modified++;
                }
            }
        }
        if (modified < 11) throw new AssertionError("too few display classes: " + modified);
        if (transformer.transform(null,"unrelated/Test",null,null,new byte[10]) != null)
            throw new AssertionError("mod scope");
        System.out.println("PASS_REAL_VIEWPOINT_JVM_VERIFY=" + modified);

        ImGui.createContext();
        try {
            CnFont.install();
            ImFontAtlas atlas=ImGui.getIO().getFonts();
            if (!atlas.build()) throw new AssertionError("font atlas build");
            ImGui.getIO().setDisplaySize(640f,480f);
            ImGui.getIO().setDeltaTime(1f/60f);
            ImGui.newFrame();
            for (String originalLabel : new String[]{"Graphics", "Field of view##view.verticalFov", "Graphics###constant", "High (recommended)", "Views##Keys/Views", "Project Viewpoint###viewpoint-setup"}) {
                String cnLabel=UiText.label(originalLabel);
                Translator.setLanguage(Languages.instance.getByName("EN"));
                String enLabel=UiText.label(originalLabel);
                Translator.setLanguage(Languages.instance.getByName("CN"));
                if (ImGui.getID(cnLabel)!=ImGui.getID(enLabel))
                    throw new AssertionError("language changes native control ID: " + originalLabel);
            }
            ImFont font=ImGui.getFont();
            for (var text : Strings.TEXT.values()) {
                for (int cp : text.codePoints().toArray()) {
                    if (cp > 127 && font.findGlyphNoFallback(cp).ptr==0)
                        throw new AssertionError("missing glyph " + Integer.toHexString(cp));
                }
            }
            ImGui.endFrame();
            System.out.println("PASS_NATIVE_IMGUI_CN_GLYPHS");
        } finally { ImGui.destroyContext(); }
    }

    private static void verifyMemoryCaps() throws Exception {
        Class<?> pool=Class.forName("viewpoint.platform.Pool");
        Field all=pool.getDeclaredField("ALL");all.setAccessible(true);
        Field name=pool.getDeclaredField("name");name.setAccessible(true);
        Field chosen=pool.getDeclaredField("chosen");chosen.setAccessible(true);
        Field settingKey=pool.getDeclaredField("setting");settingKey.setAccessible(true);
        Object[] pools=(Object[])all.get(null);
        // 12 pools in Viewpoint 0.1.6.1, 28 in the 0.1.7-rc2 preview
        if(pools.length!=12 && pools.length!=28)throw new AssertionError("pools: "+pools.length);
        for(Object value:pools) {
            String rawName=(String)name.get(value);
            String key=(String)settingKey.get(value);
            Object number=chosen.get(value);
            if(number==null)continue; // a pool without a user setting (the addon draw objects) has no cap label
            Field caption=number.getClass().getSuperclass().getDeclaredField("label");caption.setAccessible(true);
            String label=(String)caption.get(number);
            eq("Cap: "+rawName+" (MiB)",label);
            float before=((Number)number.getClass().getMethod("get").invoke(number)).floatValue();
            String expected=UiText.text(rawName)+"内存上限（MiB）";
            eq(expected,UiText.text(label));
            String source=label+"##"+key;
            String translated=UiText.label(source);
            eq(expected+"###"+source,translated);
            for(int frame=0;frame<600;frame++)
                if(translated!=UiText.label(source))throw new AssertionError("memory label cache not reused");
            Translator.setLanguage(Languages.instance.getByName("EN"));
            eq(label,UiText.text(label));
            eq(label+"###"+source,UiText.label(source));
            Translator.setLanguage(Languages.instance.getByName("CN"));
            eq(expected,UiText.text(label));
            eq(label,caption.get(number));
            eq(before,((Number)number.getClass().getMethod("get").invoke(number)).floatValue());
            eq(key,settingKey.get(value));
        }
        System.out.println("PASS_REAL_MEMORY_CAP_LABELS="+pools.length+" IDS_VALUES_ENGLISH_AND_600_CACHED_FRAMES");
    }
}
