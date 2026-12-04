package laoyu.viewpoint;
import java.io.*;
import java.lang.invoke.*;
import java.lang.reflect.*;
import java.nio.charset.StandardCharsets;
import java.util.*;
import java.util.concurrent.atomic.AtomicLong;
import java.util.regex.Pattern;

/** Catalog data is prepared once; drawing reads cached display values only. */
public final class ShaderPackText {
    private static final Map<Object,Catalog> CATALOGS=Collections.synchronizedMap(new WeakHashMap<>());
    private static final Pattern COLOURS=Pattern.compile("\u00a7.?");
    private static final Pattern NUMERIC=Pattern.compile("[-+0-9.eE% ]+");
    private static final Pattern CHINESE=Pattern.compile("[\u3400-\u9fff]");
    private static final AtomicLong GENERATION=new AtomicLong();
    private static volatile boolean hasCatalogs, getterUnavailable, warned;
    private static volatile MethodHandle activeGetter;
    private static volatile Context lastContext;
    private static volatile Object failedPack;
    private static volatile long failedGeneration=-1;
    static final class Context {
        final Object pack;
        final Catalog catalog;
        final String id,prefix;
        final long generation;
        Context(Object pack,Catalog catalog,String id,long generation) {
            this.pack=pack;this.catalog=catalog;this.id=id;this.prefix="minecraft."+id+".";this.generation=generation;
        }
        TranslationCache cache(){return catalog.cache;}
    }
    private record PackAccess(Field source,Field id,Field lang) {}
    private static final ClassValue<PackAccess> ACCESS=new ClassValue<>() {
        protected PackAccess computeValue(Class<?> type) {
            try{return new PackAccess(type.getField("source"),type.getField("id"),type.getField("lang"));}
            catch(ReflectiveOperationException error){throw new IllegalStateException(error);}
        }
    };
    private static final class PreparedValues {
        final String[] english,chinese;
        final Map<String,String> formats;
        final Map<String[],TranslationCache.ArrayResult> variants=Collections.synchronizedMap(new WeakHashMap<>());
        PreparedValues(String[] english,String[] chinese) {
            this.english=english;this.chinese=chinese;
            Map<String,String> map=new HashMap<>();Set<String> ambiguous=new HashSet<>();
            for(int i=0;i<english.length;i++) {
                String en=english[i].replace("%","%%"),cn=chinese[i].replace("%","%%");
                String old=map.putIfAbsent(en,cn);
                if(old!=null && !old.equals(cn))ambiguous.add(en);
            }
            for(String source:ambiguous)map.remove(source);
            formats=Map.copyOf(map);
        }
        String[] show(String[] source) {
            if(source.length!=english.length)return null;
            if(Arrays.equals(source,english))return chinese;
            TranslationCache.ArrayResult prior=variants.get(source);
            if(prior!=null && Arrays.equals(prior.original(),source))return prior.translated();
            String[] result=source.clone();
            for(int i=0;i<source.length;i++)if(source[i].equals(english[i]))result[i]=chinese[i];
            variants.put(source,new TranslationCache.ArrayResult(source.clone(),result));return result;
        }
    }
    private static final class Catalog {
        final Map<String,String> en,cn;
        final Map<String,String> displays=new HashMap<>(),sections=new HashMap<>();
        final Map<String,PreparedValues> captionValues=new HashMap<>();
        final TranslationCache cache=new TranslationCache();
        private boolean bound;
        Catalog(Map<String,String> english,Map<String,String> chinese) {
            en=normalize(english);cn=normalize(chinese);Set<String> ambiguous=new HashSet<>();
            for(var entry:cn.entrySet()) {
                String key=entry.getKey();
                if(!key.startsWith("option.") && !key.startsWith("screen.") && !key.startsWith("profile.") && !key.startsWith("value."))continue;
                String original=en.getOrDefault(key,alias(key)),translated=entry.getValue();
                if(original.isEmpty() || translated.isEmpty() || NUMERIC.matcher(original).matches() || original.equals("true") || original.equals("false"))continue;
                String old=displays.putIfAbsent(original,translated);
                if(old!=null && !old.equals(translated))ambiguous.add(original);
            }
            for(String key:ambiguous)displays.remove(key);
        }
        synchronized void bind(Object pack,String id) throws ReflectiveOperationException {
            if(bound)return;
            Object options=pack.getClass().getField("options").get(pack);
            for(Object option:(Iterable<?>)options.getClass().getMethod("all").invoke(options)) {
                String name=(String)option.getClass().getMethod("name").invoke(option);
                @SuppressWarnings("unchecked") List<String> raw=(List<String>)option.getClass().getMethod("values").invoke(option);
                String[] original=new String[raw.size()],translated=new String[raw.size()];
                for(int i=0;i<raw.size();i++){original[i]=value(name,raw.get(i),false);translated[i]=value(name,raw.get(i),true);}
                String caption=english("option."+name,name)+"##minecraft."+id+"."+name;
                captionValues.put(caption,new PreparedValues(original,translated));
            }
            Object defaults=pack.getClass().getField("defaults").get(pack);
            @SuppressWarnings("unchecked") Map<String,?> profiles=(Map<String,?>)defaults.getClass().getField("profiles").get(defaults);
            String[] original=new String[profiles.size()+1],translated=new String[original.length];int index=0;
            for(String profile:profiles.keySet()) {
                original[index]=english("profile."+profile,profile);
                translated[index]=chinese("profile."+profile,original[index]);index++;
            }
            original[index]="Custom";translated[index]=Strings.TEXT.getOrDefault("Custom","Custom");
            captionValues.put("Profile##minecraftProfile."+id,new PreparedValues(original,translated));
            @SuppressWarnings("unchecked") Map<String,List<String>> screens=(Map<String,List<String>>)defaults.getClass().getField("screens").get(defaults);
            section(screens,"","Graphics/Shader options",new HashSet<>());bound=true;
        }
        private void section(Map<String,List<String>> screens,String name,String parent,Set<String> visited) {
            if(!visited.add(name))return;
            for(String token:screens.getOrDefault(name,List.of())) {
                if(!token.startsWith("[") || !token.endsWith("]"))continue;
                String child=token.substring(1,token.length()-1),key="screen."+child;
                String english=english(key,child),path=parent+" > "+english;
                sections.put(path,chinese(key,english));section(screens,child,path,visited);
            }
        }
        String english(String key,String fallback){return en.getOrDefault(key,fallback);}
        String chinese(String key,String fallback){String value=cn.get(key);return value==null || value.isBlank()?fallback:value;}
        String value(String option,String raw,boolean chinese) {
            String key="value."+option+"."+raw,label=english(key,raw);
            return (chinese?chinese("prefix."+option,english("prefix."+option,"")):english("prefix."+option,""))
                +(chinese?chinese(key,label):label)
                +(chinese?chinese("suffix."+option,english("suffix."+option,"")):english("suffix."+option,""));
        }
    }
    private static Map<String,String> normalize(Map<String,String> input) {
        Map<String,String> output=new HashMap<>();
        input.forEach((key,value)->output.put(key,clean(value)));return Map.copyOf(output);
    }
    private static String alias(String key) {
        for(String prefix:new String[]{"option.","screen.","profile."})if(key.startsWith(prefix) && !key.endsWith(".comment"))return key.substring(prefix.length());
        return "";
    }
    private static String clean(String text) {
        if(text==null)return "";
        return (text.indexOf('\u00a7')<0?text:COLOURS.matcher(text).replaceAll("")).strip();
    }
    public static void register(Map<String,String> english,Object source) {
        try {
            Map<String,String> chinese=new LinkedHashMap<>();
            Method read=source.getClass().getMethod("read",String.class);
            for(Object item:(Iterable<?>)source.getClass().getMethod("paths").invoke(source)) {
                String path=(String)item;if(!path.equalsIgnoreCase("lang/zh_cn.lang"))continue;
                for(String line:((String)read.invoke(source,path)).split("\n")) {
                    String raw=line.strip();int split=raw.indexOf('=');
                    if(split>0 && !raw.startsWith("#"))chinese.put(raw.substring(0,split).strip(),raw.substring(split+1).strip());
                }
            }
            String name=(String)source.getClass().getMethod("name").invoke(source);
            String id="minecraft-"+name.replaceAll("[^A-Za-z0-9_-]+","_");
            try(InputStream in=ShaderPackText.class.getResourceAsStream("/shader-i18n/"+id+".properties")) {
                if(in!=null) {
                    Properties extra=new Properties();extra.load(new InputStreamReader(in,StandardCharsets.UTF_8));
                    for(String key:extra.stringPropertyNames()) {
                        String prior=chinese.get(key);
                        String supplement=extra.getProperty(key);
                        if(prior==null || prior.isBlank() || prior.equals(english.get(key))
                                || !CHINESE.matcher(prior).find() && CHINESE.matcher(supplement).find())chinese.put(key,supplement);
                    }
                }
            }
            CATALOGS.put(source,new Catalog(english,chinese));hasCatalogs=true;GENERATION.incrementAndGet();
        } catch(Throwable error){warn(error);}
    }
    public static void registerLoaded() {
        try {
            Field field=Class.forName("viewpoint.platform.Graphics").getDeclaredField("iris");field.setAccessible(true);
            Object list=field.get(null);if(!(list instanceof Iterable<?> packs))return;
            for(Object pack:packs) {
                PackAccess fields=ACCESS.get(pack.getClass());
                @SuppressWarnings("unchecked") Map<String,String> en=(Map<String,String>)fields.lang.get(pack);
                register(en,fields.source.get(pack));
            }
        } catch(Throwable ignored){}
    }
    private static MethodHandle getter() {
        if(activeGetter!=null || getterUnavailable)return activeGetter;
        synchronized(ShaderPackText.class) {
            if(activeGetter==null && !getterUnavailable)try {
                Method method=Class.forName("viewpoint.platform.Graphics").getDeclaredMethod("irisInUse");method.setAccessible(true);
                activeGetter=MethodHandles.lookup().unreflect(method).asType(MethodType.methodType(Object.class));
            } catch(Throwable error){getterUnavailable=true;warn(error);}
            return activeGetter;
        }
    }
    static Context current() {
        if(!hasCatalogs)return null;
        try {
            MethodHandle method=getter();if(method==null)return null;
            Object pack=(Object)method.invokeExact();
            if(pack==null){lastContext=null;return null;}
            long generation=GENERATION.get();Context last=lastContext;
            if(last!=null && last.pack==pack && last.generation==generation)return last;
            if(failedPack==pack && failedGeneration==generation)return null;
            synchronized(ShaderPackText.class) {
                last=lastContext;
                if(last!=null && last.pack==pack && last.generation==generation)return last;
                try {
                    PackAccess fields=ACCESS.get(pack.getClass());Object source=fields.source.get(pack);Catalog catalog=CATALOGS.get(source);
                    if(catalog==null) {
                        @SuppressWarnings("unchecked") Map<String,String> en=(Map<String,String>)fields.lang.get(pack);
                        register(en,source);catalog=CATALOGS.get(source);
                    }
                    if(catalog==null)return null;
                    String id=(String)fields.id.get(pack);catalog.bind(pack,id);
                    last=new Context(pack,catalog,id,GENERATION.get());lastContext=last;return last;
                } catch(Throwable error){failedPack=pack;failedGeneration=GENERATION.get();warn(error);return null;}
            }
        } catch(Throwable ignored){return null;}
    }
    private static String option(Context context,String caption) {
        int marker=caption.indexOf("##");String key=marker<0?caption:caption.substring(marker+2);
        return key.startsWith(context.prefix)?key.substring(context.prefix.length()):null;
    }
    public static String label(String source){return label(source,current());}
    static String label(String caption,Context context) {
        if(context==null)return null;
        String option=option(context,caption);
        if(option!=null)return context.catalog.cn.get("option."+option);
        int marker=caption.indexOf("##");String visible=marker<0?caption:caption.substring(0,marker);
        if(marker>=0){String section=context.catalog.sections.get(caption.substring(marker+2));if(section!=null)return section;}
        return context.catalog.displays.get(visible);
    }
    public static String text(String source){return text(source,current());}
    static String text(String source,Context context) {
        if(context==null)return null;
        int line=source.lastIndexOf('\n');
        if(line>=0 && source.endsWith(" (viewpoint-live.properties)")) {
            String key=source.substring(line+1,source.length()-" (viewpoint-live.properties)".length());
            String option=option(context,key),translated=option==null?null:context.catalog.cn.get("option."+option+".comment");
            if(translated!=null && !translated.isBlank())return translated+source.substring(line);
        }
        return context.catalog.displays.get(source);
    }
    public static String[] values(String[] original,String caption){return values(original,caption,current());}
    static String[] values(String[] original,String caption,Context context) {
        if(context==null)return null;
        PreparedValues values=context.catalog.captionValues.get(caption);return values==null?null:values.show(original);
    }
    public static String format(String source,String caption){return format(source,caption,current());}
    static String format(String source,String caption,Context context) {
        if(context==null)return null;
        PreparedValues values=context.catalog.captionValues.get(caption);return values==null?null:values.formats.get(source);
    }
    private static void warn(Throwable error) {
        if(!warned){warned=true;System.err.println("[LaoYu shader text] language unavailable: "+error);}
    }
}
