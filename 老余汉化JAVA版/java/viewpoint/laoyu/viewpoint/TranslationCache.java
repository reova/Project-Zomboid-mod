package laoyu.viewpoint;
import java.util.*;
/** A bank per immutable shader catalog; cached misses are intentional. */
final class TranslationCache {
    final Strings text=new Strings(), chineseLabels=new Strings(), englishLabels=new Strings();
    final Map<String[],ArrayResult> arrays=Collections.synchronizedMap(new WeakHashMap<>());
    record ArrayResult(String[] original,String[] translated) {}
    static final class Strings {
        private final LinkedHashMap<String,String> values=new LinkedHashMap<>(256,.75f,true) {
            protected boolean removeEldestEntry(Map.Entry<String,String> entry){return size()>1024;}
        };
        synchronized String get(String key){return values.get(key);}
        synchronized void put(String key,String value){values.put(key,value);}
    }
}
