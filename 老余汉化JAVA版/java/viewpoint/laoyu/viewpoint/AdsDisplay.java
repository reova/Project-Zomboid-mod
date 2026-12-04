package laoyu.viewpoint;

import java.util.*;
import java.util.regex.*;
import se.krka.kahlua.vm.*;

/** ADS-only display bank; profile values, snippets and API state remain original. */
public final class AdsDisplay {
    private static final TranslationCache CACHE=new TranslationCache();
    private static final List<UiText.Template> TEMPLATES=new ArrayList<>();
    private static final Pattern PROBE=Pattern.compile("\\b(viewpoint|firstPerson|weaponModel|parentBone|attachSelf|attachments|parts|optic|state|t|misalign|issue|error)=");
    static {
        for(var entry:AdsStrings.TEXT.entrySet())if(entry.getKey().contains("%"))TEMPLATES.add(UiText.template(entry.getKey(),entry.getValue()));
        TEMPLATES.sort(Comparator.comparingInt((UiText.Template t)->t.regex().pattern().length()).reversed());
    }
    public static void register(KahluaTable env) {
        if(env==null)return;
        env.rawset("LaoYuAdsDisplayText",(JavaFunction)(frame,count)->frame.push(count>0 && frame.get(0) instanceof String value?text(value):null));
        env.rawset("LaoYuAdsHookHudManager",(JavaFunction)AdsDisplay::hookHud);
    }
    private static String format(String source,Object...args) {
        return String.format(Locale.ROOT,AdsStrings.TEXT.getOrDefault(source,source),args);
    }
    public static String text(String source) {
        if(source==null || !UiText.chinese())return source;
        String cached=CACHE.text.get(source);if(cached!=null)return cached;
        String answer=translate(source);CACHE.text.put(source,answer);return answer;
    }
    private static String translate(String source) {
        String exact=AdsStrings.TEXT.get(source);if(exact!=null)return exact;
        int zero=source.indexOf("   Zero ");
        if(zero>=0)return source.substring(0,zero)+"   "+text(source.substring(zero+3));
        if(source.startsWith("Copied: "))return format("Copied: %s",source.substring(8));
        if(source.startsWith("Not a number for ") && source.endsWith("'")) {
            int separator=source.indexOf(": '",17);
            if(separator>=0)return format("Not a number for %s: '%s'",text(source.substring(17,separator)),source.substring(separator+3,source.length()-1));
        }
        int equals=source.indexOf(" = ");
        if(equals>0 && AdsStrings.TEXT.containsKey(source.substring(0,equals)))
            return text(source.substring(0,equals))+source.substring(equals);
        if(source.startsWith("viewpoint=")) {
            Matcher matcher=PROBE.matcher(source);StringBuffer result=new StringBuffer();
            while(matcher.find())matcher.appendReplacement(result,Matcher.quoteReplacement(AdsStrings.TEXT.getOrDefault(matcher.group(1),matcher.group(1))+"="));
            String translated=matcher.appendTail(result).toString();
            int issue=source.lastIndexOf(" issue=");
            if(issue>=0) {
                String original=source.substring(issue+7);
                if(translated.endsWith(original))translated=translated.substring(0,translated.length()-original.length())+text(original);
            }
            return translated;
        }
        boolean latin=false;
        for(int i=0;i<source.length();i++){char c=source.charAt(i);if(c>='A' && c<='Z' || c>='a' && c<='z'){latin=true;break;}}
        if(!latin)return source;
        for(UiText.Template template:TEMPLATES) {
            if(!template.candidate(source))continue;
            Matcher matcher=template.regex().matcher(source);if(!matcher.matches())continue;
            StringBuilder output=new StringBuilder(template.parts()[0]);
            for(int i=1;i<template.parts().length;i++) {
                String captured=matcher.group(i);output.append(captured.equals(source)?captured:text(captured)).append(template.parts()[i]);
            }
            return output.toString();
        }
        return source;
    }
    private static int hookHud(LuaCallFrame frame,int count) {
        if(count<1 || !(frame.get(0) instanceof LuaClosure closure))return frame.push(0d);
        Prototype p=closure.prototype;
        if(!"drawScopeHud".equals(p.name) || p.constants==null)return frame.push(0d);
        List<Object> constants=Arrays.asList(p.constants);
        if(!constants.contains("Zero ") || !constants.contains("MeasureStringX"))return frame.push(0d);
        int changed=0;
        for(int i=0;i<p.constants.length;i++)if("getTextManager".equals(p.constants[i])) {
            p.constants[i]="LaoYuADSHudTextManager";changed++;
        }
        return frame.push((double)changed);
    }
}
