package laoyu.viewpoint;

import viewpoint.iris.IrisPack;
import java.nio.file.*;
import java.lang.reflect.*;
import java.util.*;
import java.util.jar.*;
import org.json.*;
import zombie.core.*;
import imgui.*;

public final class ShaderLanguageVerification {
    private static void set(Class<?> type,String name,Object value) throws Exception {
        Field field=type.getDeclaredField(name);field.setAccessible(true);field.set(null,value);
    }
    private static void select(Object pack) throws Exception {
        Class<?> live=Class.forName("viewpoint.platform.LiveSettings");
        Method choice=live.getMethod("choice",String.class,String.class,String.class,String[].class,int.class);
        Class<?> graphics=Class.forName("viewpoint.platform.Graphics");
        String id=(String)pack.getClass().getField("id").get(pack);
        set(graphics,"mode",choice.invoke(null,"testMode."+id,"Mode","",new String[]{"Vanilla","Modern"},1));
        set(graphics,"pack",choice.invoke(null,"testPack."+id,"Pack","",new String[]{"pack"},0));
        set(graphics,"modern",List.of());set(graphics,"iris",List.of(pack));
    }
    public static void main(String[] args) throws Exception {
        zombie.ZomboidFileSystem.instance.init();Languages.instance.init();
        Translator.setLanguage(Languages.instance.getByName("CN"));
        JSONObject report=new JSONObject(Files.readString(Path.of(args[1])));
        int packs=0,labels=0,choices=0;
        List<IrisPack> loaded=new ArrayList<>();
        Map<IrisPack,String[]> sampleLabels=new IdentityHashMap<>();
        for(Object item:report.getJSONArray("packs")) {
            JSONObject row=(JSONObject)item;if(!row.getBoolean("supported"))continue;
            IrisPack pack=IrisPack.load(Path.of(args[0],row.getString("file")).toFile(),Map.of());
            Map<String,String> original=Map.copyOf(pack.lang);select(pack);
            Map<String,String> expected=new HashMap<>();
            for(Object record:row.getJSONArray("records")) {
                JSONObject text=(JSONObject)record;expected.put(text.getString("key"),text.getString("translation"));
            }
            int changed=0;
            for(var option:pack.options.all()) {
                String property="minecraft."+pack.id+"."+option.name();
                String source=pack.label("option."+option.name(),option.name());
                String caption=source+"##"+property;
                String chinese=UiText.label(caption);
                sampleLabels.putIfAbsent(pack,new String[]{caption,chinese});
                if(!chinese.startsWith(source+"###") && !chinese.equals(caption)){changed++;labels++;}
                if(expected.containsKey("option."+option.name())) {
                    String value=expected.get("option."+option.name()).replaceAll("\u00a7.?","").strip();
                    if(!value.equals(source) && !chinese.startsWith(value+"###"))throw new AssertionError(row.getString("file")+" label "+option.name());
                }
                List<String> saved=List.copyOf(option.values());
                String[] shown=new String[saved.size()];
                for(int i=0;i<shown.length;i++)shown[i]=pack.text("prefix."+option.name())
                    +pack.label("value."+option.name()+"."+saved.get(i),saved.get(i))+pack.text("suffix."+option.name());
                String[] copy=shown.clone();String[] translated=UiText.values(shown,caption);
                if(UiText.values(shown,caption)!=translated)throw new AssertionError("typed values are not reused");
                if(shown.length>0) {
                    String first=shown[0];shown[0]="__custom_display_value__";
                    if(!UiText.values(shown,caption)[0].equals(shown[0]))throw new AssertionError("typed array mutation cached stale value");
                    shown[0]=first;
                    if(!Arrays.equals(UiText.values(shown,caption),translated))throw new AssertionError("restored typed array "+option.name());
                }
                if(!Arrays.equals(shown,copy) || translated.length!=shown.length || !option.values().equals(saved))throw new AssertionError("saved values changed");
                for(int i=0;i<shown.length;i++)if(!shown[i].equals(translated[i]))choices++;
                for(int i=0;i<shown.length;i++) {
                    String format=UiText.valueFormat(shown[i].replace("%","%%"),caption);
                    if(!format.replace("%%","%").equals(translated[i]))throw new AssertionError("slider value label "+option.name());
                }
                Translator.setLanguage(Languages.instance.getByName("EN"));
                if(UiText.values(shown,caption)!=shown)throw new AssertionError("EN values");
                String english=UiText.label(caption);
                if(!english.equals(caption) && !english.startsWith(source+"###"))throw new AssertionError("EN label");
                Translator.setLanguage(Languages.instance.getByName("CN"));
            }
            if(changed==0)throw new AssertionError("no translated labels: "+row.getString("file"));
            if(!pack.defaults.profiles.isEmpty()) {
                List<String> rawProfiles=List.copyOf(pack.defaults.profiles.keySet());
                String[] shown=new String[rawProfiles.size()+1];
                for(int i=0;i<rawProfiles.size();i++)shown[i]=pack.label("profile."+rawProfiles.get(i),rawProfiles.get(i));
                shown[shown.length-1]="Custom";String[] copy=shown.clone();
                String[] localized=UiText.values(shown,"Profile##minecraftProfile."+pack.id);
                if(localized.length!=shown.length || !Arrays.equals(shown,copy) || !List.copyOf(pack.defaults.profiles.keySet()).equals(rawProfiles))throw new AssertionError("profile IDs changed");
                if(!localized[localized.length-1].equals("自定义"))throw new AssertionError("custom profile label");
            }
            if(!pack.lang.equals(original))throw new AssertionError("original language map changed");
            if(packs==0) {
                ShaderPackText.Context prior=ShaderPackText.current();
                ShaderPackText.register(original,pack.source);
                ShaderPackText.Context refreshed=ShaderPackText.current();
                if(prior==refreshed || prior.cache()==refreshed.cache())throw new AssertionError("reloaded pack kept stale cache");
                String[] sample=sampleLabels.get(pack);
                if(!UiText.label(sample[0]).equals(sample[1]))throw new AssertionError("reload lost translated label");
            }
            loaded.add(pack);
            packs++;
        }
        for(int i=0;i<30;i++) {
            IrisPack pack=loaded.get(i%loaded.size());select(pack);
            String[] sample=sampleLabels.get(pack);
            if(!UiText.label(sample[0]).equals(sample[1]))throw new AssertionError("rapid pack switch reused wrong cache");
        }
        // Pack switch must not reuse a cached translation from a previous pack.
        Class<?> graphics=Class.forName("viewpoint.platform.Graphics");set(graphics,"iris",List.of());
        if(!UiText.text("SSAO_SAMPLES").equals("SSAO_SAMPLES"))throw new AssertionError("inactive shader scope");
        ImGui.createContext();
        try {
            CnFont.install();ImGui.getIO().getFonts().build();ImGui.getIO().setDisplaySize(640,480);ImGui.getIO().setDeltaTime(1f/60f);ImGui.newFrame();
            String chars=Files.readString(Path.of(args[2]));ImFont font=ImGui.getFont();
            for(int cp:chars.codePoints().toArray())if(cp>127 && cp>=0x3400 && cp<=0x9fff && font.findGlyphNoFallback(cp).ptr==0)throw new AssertionError("missing CJK glyph "+cp);
            ImGui.endFrame();
        } finally { ImGui.destroyContext(); }
        System.out.println("PASS_SHADER_PACKS="+packs+" LABELS="+labels+" VALUE_LABELS="+choices);
        System.out.println("PASS_SHADER_ORIGINAL_IDS_VALUES_EN_MAP_AND_LANGUAGE_SWITCH");
        System.out.println("PASS_SHADER_CACHE_RELOAD_ARRAY_MUTATION_AND_PACK_SWITCH");
        System.out.println("PASS_SHADER_CN_FONT");
    }
}
