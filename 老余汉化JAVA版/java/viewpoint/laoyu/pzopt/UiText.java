package laoyu.pzopt;

import java.util.*;
import java.util.regex.Matcher;
import zombie.core.Translator;
import zombie.ui.UIFont;

public final class UiText {
    private static final Map<Character,List<String>> FRAGMENTS=new HashMap<>();
    private static final Map<String,String> CACHE=new LinkedHashMap<>(512,.75f,true) {
        @Override protected boolean removeEldestEntry(Map.Entry<String,String> entry){return size()>512;}
    };
    static {
        for(String source:Strings.TEXT.keySet()) {
            if(source.isEmpty() || source.indexOf('\u0001')>=0 || source.indexOf('%')>=0)continue;
            FRAGMENTS.computeIfAbsent(source.charAt(0),ignored->new ArrayList<>()).add(source);
        }
        for(List<String> entries:FRAGMENTS.values())entries.sort(Comparator.comparingInt(String::length).reversed());
    }
    public static boolean chinese() {
        try{return Translator.getLanguage().name().equals("CN");}catch(Throwable ignored){return false;}
    }
    public static UIFont font(UIFont value) {
        if(value==null || !chinese())return value;
        return switch(value){case CodeSmall->UIFont.Small;case CodeMedium->UIFont.Medium;
            case CodeLarge->UIFont.Large;default->value;};
    }
    private static boolean identifier(char c){return c<128 && (Character.isLetterOrDigit(c) || "_.$/\\:@-".indexOf(c)>=0);}
    private static boolean hasLetters(String source) {
        for(int i=0;i<source.length();i++){char c=source.charAt(i);if(c>='A' && c<='Z' || c>='a' && c<='z')return true;}
        return false;
    }
    public static String text(String source) {
        if(source==null || source.isEmpty() || !chinese())return source;
        synchronized(CACHE){String cached=CACHE.get(source);if(cached!=null)return cached;}
        String exact=Strings.TEXT.get(source);
        if(exact!=null){synchronized(CACHE){CACHE.put(source,exact);}return exact;}
        if(!hasLetters(source))return source;
        for(Strings.Template template:Strings.TEMPLATES) {
            if(!source.startsWith(template.prefix()))continue;
            boolean candidate=true;
            for(String part:template.required())if(!source.contains(part)){candidate=false;break;}
            if(!candidate)continue;
            Matcher match=template.pattern().matcher(source);
            if(!match.matches())continue;
            String[] parts=template.parts();
            StringBuilder out=new StringBuilder(parts[0]);
            for(int i=1;i<parts.length;i++)out.append(text(match.group(i))).append(parts[i]);
            String value=out.toString();synchronized(CACHE){CACHE.put(source,value);}return value;
        }
        StringBuilder out=null;int copied=0;
        for(int pos=0;pos<source.length();) {
            String found=null;
            for(String fragment:FRAGMENTS.getOrDefault(source.charAt(pos),List.of())) {
                if(!source.startsWith(fragment,pos))continue;
                int end=pos+fragment.length();
                if(pos>0 && identifier(fragment.charAt(0)) && identifier(source.charAt(pos-1)))continue;
                if(end<source.length() && identifier(fragment.charAt(fragment.length()-1)) && identifier(source.charAt(end)))continue;
                found=fragment;break;
            }
            if(found==null)pos++;
            else {
                if(out==null)out=new StringBuilder(source.length()+16);
                out.append(source,copied,pos).append(Strings.TEXT.get(found));
                pos+=found.length();copied=pos;
            }
        }
        String value=out==null?source:out.append(source,copied,source.length()).toString();
        synchronized(CACHE){CACHE.put(source,value);}return value;
    }
}
