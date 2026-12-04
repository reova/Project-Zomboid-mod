package laoyu.viewpoint;
import java.util.*;
import java.util.regex.*;
import zombie.core.Translator;
import zombie.ui.UIFont;

/** Rendering-only translation; configuration values and option arrays stay original. */
public final class UiText {
    record Template(Pattern regex,String prefix,String[] required,String[] parts) {
        boolean spansLines() {for(String literal:required)if(literal.indexOf((char)10)>=0)return true;return false;}
        int literalLength() {int n=0;for(String literal:required)n+=literal.length();return n;}
        boolean candidate(String source) {
            if(!prefix.isEmpty() && !source.startsWith(prefix))return false;
            // a template without a line break of its own (a generic "%s: %s") must not swallow several lines: they are translated one by one
            if(source.indexOf((char)10)>=0 && !spansLines())return false;
            for(String literal:required)if(!source.contains(literal))return false;
            return true;
        }
    }
    private static final Pattern FORMAT=Pattern.compile("%(?:[0-9]+\\$)?[-#+ 0,(]*[0-9]*(?:\\.[0-9]+)?[sdfg%]");
    private static final List<Template> TEMPLATES=new ArrayList<>();
    private static final TranslationCache BASE=new TranslationCache();
    static {
        for(var entry:Strings.TEXT.entrySet())if(entry.getKey().contains("%"))TEMPLATES.add(template(entry.getKey(),entry.getValue()));
        // Equal-length patterns (a generic "%s: %s" and "Cap: %s (MiB)") must not depend on the map's iteration order: the one with more literal text wins.
        TEMPLATES.sort(Comparator.comparingInt((Template t)->t.regex.pattern().length()).reversed()
            .thenComparing(Comparator.comparingInt((Template t)->t.literalLength()).reversed())
            .thenComparing((Template t)->t.regex.pattern()));
    }
    public static boolean chinese() {
        try{return Translator.getLanguage().name().equals("CN");}
        catch(Throwable ignored){return false;}
    }
    public static UIFont font(UIFont original){return chinese()?UIFont.Small:original;}

    static Template template(String source,String translated) {
        Matcher matcher=FORMAT.matcher(source);StringBuilder regex=new StringBuilder("^");
        List<String> required=new ArrayList<>();String prefix="";int last=0,groups=0;
        boolean first=true;
        while(matcher.find()) {
            String literal=source.substring(last,matcher.start());regex.append(Pattern.quote(literal));
            if(first){prefix=literal;first=false;}
            if(!literal.isBlank())required.add(literal);
            if(matcher.group().equals("%%"))regex.append('%');else{regex.append("(.*?)");groups++;}
            last=matcher.end();
        }
        String tail=source.substring(last);regex.append(Pattern.quote(tail)).append('$');
        if(!tail.isBlank())required.add(tail);
        matcher=FORMAT.matcher(translated);List<String> parts=new ArrayList<>();StringBuilder literal=new StringBuilder();last=0;
        while(matcher.find()) {
            literal.append(translated,last,matcher.start());
            if(matcher.group().equals("%%"))literal.append('%');
            else{parts.add(literal.toString());literal.setLength(0);}
            last=matcher.end();
        }
        parts.add(literal.append(translated.substring(last)).toString());
        if(parts.size()!=groups+1)throw new IllegalArgumentException("placeholder mismatch: "+source);
        return new Template(Pattern.compile(regex.toString(),Pattern.DOTALL),prefix,required.toArray(String[]::new),parts.toArray(String[]::new));
    }
    private static boolean hasLatin(String source) {
        for(int i=0;i<source.length();i++){char c=source.charAt(i);if(c>='A' && c<='Z' || c>='a' && c<='z')return true;}
        return false;
    }
    public static String text(String source) {
        if(source==null || !chinese())return source;
        return text(source,ShaderPackText.current());
    }
    private static TranslationCache cache(ShaderPackText.Context context){return context==null?BASE:context.cache();}
    private static String text(String source,ShaderPackText.Context context) {
        TranslationCache bank=cache(context);
        String cached=bank.text.get(source);if(cached!=null)return cached;
        String shader=ShaderPackText.text(source,context);
        if(shader!=null){bank.text.put(source,shader);return shader;}
        String exact=Strings.TEXT.get(source);
        if(exact!=null){bank.text.put(source,exact);return exact;}
        // Numeric HUD fragments and already-Chinese names need no template search.
        if(!hasLatin(source))return source;
        String answer=translate(source,context);bank.text.put(source,answer);return answer;
    }
    private static String translate(String source,ShaderPackText.Context context) {
        String exact=Strings.TEXT.get(source);if(exact!=null)return exact;
        if(!hasLatin(source))return source;
        // a multi-line text is translated line by line below; its first ": " must not split the whole text into caption and description
        int separator=source.contains("\n")?-1:source.indexOf(": ");
        if(separator>0) {
            String caption=Strings.TEXT.get(source.substring(0,separator));
            String description=Strings.TEXT.get(source.substring(separator+2));
            if(caption!=null)return caption+"："+(description!=null?description:text(source.substring(separator+2),context));
        }
        int line=source.lastIndexOf('\n');
        if(line>=0 && source.substring(line+1).endsWith(" (viewpoint-live.properties)"))return text(source.substring(0,line),context)+source.substring(line);
        for(Template template:TEMPLATES) {
            if(!template.candidate(source))continue;
            Matcher matcher=template.regex.matcher(source);if(!matcher.matches())continue;
            StringBuilder result=new StringBuilder(source.length()+24).append(template.parts[0]);
            for(int i=1;i<template.parts.length;i++) {
                String captured=matcher.group(i);
                result.append(captured.equals(source)?captured:text(captured,context)).append(template.parts[i]);
            }
            return result.toString();
        }
        if(source.contains("\n")) {
            String[] lines=source.split("\n",-1);
            for(int i=0;i<lines.length;i++)lines[i]=text(lines[i],context);
            return String.join("\n",lines);
        }
        return source;
    }
    public static String label(String source) {
        if(source==null)return null;
        boolean chinese=chinese();ShaderPackText.Context context=ShaderPackText.current();
        TranslationCache.Strings labels=chinese?cache(context).chineseLabels:cache(context).englishLabels;
        String cached=labels.get(source);if(cached!=null)return cached;
        int hidden=source.indexOf("##");String visible=hidden<0?source:source.substring(0,hidden);
        String shader=ShaderPackText.label(source,context);String contextual=Strings.TEXT.get(source);
        boolean known=shader!=null || contextual!=null || Strings.TEXT.containsKey(visible);
        String translated=chinese?text(visible,context):visible;
        if(shader!=null && chinese)translated=shader;
        if(contextual!=null && chinese)translated=contextual;
        if(!known && hasLatin(visible))for(Template template:TEMPLATES) {
            if(template.candidate(visible) && template.regex.matcher(visible).matches()){known=true;break;}
        }
        String answer=source;
        if(known) {
            int identity=source.indexOf("###");
            answer=translated+"###"+(identity<0?source:source.substring(identity+3));
        }
        labels.put(source,answer);return answer;
    }
    public static String[] values(String[] source) {
        if(source==null || !chinese())return source;
        return values(source,ShaderPackText.current());
    }
    private static String[] values(String[] source,ShaderPackText.Context context) {
        TranslationCache bank=cache(context);TranslationCache.ArrayResult stored=bank.arrays.get(source);
        if(stored!=null && Arrays.equals(stored.original(),source))return stored.translated();
        String[] translated=source.clone();
        for(int i=0;i<translated.length;i++)translated[i]=text(source[i],context);
        bank.arrays.put(source,new TranslationCache.ArrayResult(source.clone(),translated));return translated;
    }
    public static String[] values(String[] source,String caption) {
        if(source==null || !chinese())return source;
        ShaderPackText.Context context=ShaderPackText.current();
        String[] translated=ShaderPackText.values(source,caption,context);
        return translated==null?values(source,context):translated;
    }
    public static String valueFormat(String source,String caption) {
        if(source==null || !chinese())return source;
        ShaderPackText.Context context=ShaderPackText.current();String translated=ShaderPackText.format(source,caption,context);
        return translated==null?text(source,context):translated;
    }
}
