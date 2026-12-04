package verification.bootstrap;

import java.lang.instrument.Instrumentation;
import java.lang.reflect.*;
import java.nio.file.*;
import java.security.MessageDigest;
import java.util.*;

public final class FrameworkLoadVerification {
    private static Instrumentation instrumentation;
    public static void premain(String args,Instrumentation value) { instrumentation=value; }

    public static void main(String[] args)throws Exception {
        String version=args[0];Path jar=Path.of(args[1]);Path root=Path.of(args[2]);
        if(instrumentation==null)throw new AssertionError("verification agent unavailable");
        Class<?> loader=Class.forName("me.zed_0xff.zombie_buddy.Loader");
        Field field=loader.getDeclaredField("g_instrumentation");field.setAccessible(true);field.set(null,instrumentation);
        Class<?> phaseClass=Class.forName("me.zed_0xff.zombie_buddy.Loader$Phase");
        Object phase=Arrays.stream(phaseClass.getEnumConstants()).filter(v->v.toString().equals("MAIN")).findFirst().orElseThrow();
        long start=System.nanoTime();
        if(version.equals("2.3.4")) {
            Method append=loader.getDeclaredMethod("addJarToClasspath",Path.class,String.class,String.class);append.setAccessible(true);
            String hash=HexFormat.of().formatHex(MessageDigest.getInstance("SHA-256").digest(Files.readAllBytes(jar)));
            if(!Boolean.TRUE.equals(append.invoke(null,jar,"laoyu.javacn",hash)))throw new AssertionError("stable loader rejected package");
            Class<?> entry=Class.forName("laoyu.javacn.Main");
            Method call=loader.getDeclaredMethod("try_call_main",Class.class,phaseClass);call.setAccessible(true);call.invoke(null,entry,phase);
        } else {
            Method transform=loader.getDeclaredMethod("transformAndLoadJar",Path.class,String.class,phaseClass);transform.setAccessible(true);
            if(!Boolean.TRUE.equals(transform.invoke(null,jar,"laoyu.javacn",phase)))throw new AssertionError("beta loader rejected package");
        }
        long elapsed=System.nanoTime()-start;
        if(args.length>3 && args[3].equals("tampered")) {
            try { Class.forName("laoyu.javacn.RuntimeHooks");throw new AssertionError("corrupt runtime executed"); }
            catch(ClassNotFoundException expected) {
                System.out.println("PASS_CORRUPT_EMBEDDED_RUNTIME_BLOCKED_BEFORE_LOADING="+version);
                return;
            }
        }
        Class<?> hooks=Class.forName("laoyu.javacn.RuntimeHooks");
        if(hooks.getClassLoader()!=ClassLoader.getSystemClassLoader())throw new AssertionError("runtime classloader visibility");
        for(String path:List.of("/fonts/ViewpointCN.ttf","/shader-i18n/minecraft-BSL_v10_1_8.properties"))
            try(var in=hooks.getResourceAsStream(path)){if(in==null)throw new AssertionError("missing runtime resource "+path);}
        Class<?> entry=Class.forName("laoyu.javacn.Main");
        Field archive=entry.getDeclaredField("runtimeJar");archive.setAccessible(true);Object first=archive.get(null);
        if(first==null)throw new AssertionError("runtime was not installed");
        entry.getMethod("main",String[].class).invoke(null,(Object)new String[0]);
        if(first!=archive.get(null))throw new AssertionError("duplicate bootstrap initialization");
        System.out.printf(Locale.ROOT,"PASS_ZB_REAL_LOAD=%s RESOURCE_VISIBILITY_AND_SINGLE_INITIALIZATION STARTUP_MS=%.3f%n",version,elapsed/1e6);
        Class.forName("laoyu.viewpoint.FontGraphicsFixtureAgent").getMethod("premain",String.class,Instrumentation.class)
            .invoke(null,null,instrumentation);
        org.json.JSONObject metadata=new org.json.JSONObject(Files.readString(root.resolve("mod_manifest.json")));
        String game=root.resolve(metadata.getJSONObject("upstreamAudit").getString("snapshot")).toString().replace('\\','/')+"/";
        boolean legacy=Arrays.asList(args).contains("legacy-third");
        if(legacy) {
            invoke("laoyu.viewpoint.MovementAddonsVerification",root.toString(),game);
            System.out.println("PASS_ZB_THIRD_PERSON_COMPATIBLE_VP015_DISPLAY_REGRESSIONS="+version);
            return;
        }
        // the preview run puts another Viewpoint build on the class path; check the classes of that build
        String viewpoint=System.getProperty("laoyu.viewpointJar",game+"3809306528/mods/Viewpoint/42/media/java/client/Viewpoint.jar");
        invoke("laoyu.viewpoint.ViewpointVerification",viewpoint);
        invoke("laoyu.viewpoint.HeadingVerification",viewpoint);
        invoke("laoyu.viewpoint.ShaderLanguageVerification",root.getParent().resolve(".planning/2026-10-06-vp-shader-qol-cn/packs").toString(),
            root.resolve("translation_reviews/shader-bundle-20261006.json").toString(),root.resolve("translation_sources/ShaderPacks/charset.txt").toString());
        invoke("laoyu.pzopt.PzoptLuaVerification",root.toString(),game+"3805285544/mods/PZ_Optimization/42");
        invoke("laoyu.viewpoint.ViewpointAddonsVerification",root.toString(),game);
        invoke("laoyu.viewpoint.Viewpoint016Verification",root.toString(),game);
        if(Files.isRegularFile(root.resolve("translation_reviews/viewpoint-movement-20261007/records-reviewed.json")))
            invoke("laoyu.viewpoint.MovementAddonsVerification",root.toString(),game,"vp016");
        if(Files.isRegularFile(root.resolve("translation_reviews/viewpoint-ads-20261007/records-reviewed.json")))
            invoke("laoyu.viewpoint.AdsVerification",root.toString(),game);
        if(metadata.getJSONObject("targets").has("ViewpointUI"))
            invoke("laoyu.viewpoint.InterfaceVerification",root.toString(),game);
        System.out.println("PASS_ZB_UNIVERSAL_PACKAGE_FULL_DISPLAY_REGRESSIONS="+version);
    }

    private static void invoke(String type,String...args)throws Exception {
        try { Class.forName(type).getMethod("main",String[].class).invoke(null,(Object)args); }
        catch(InvocationTargetException error) { throw new AssertionError("regression failed: "+type,error.getCause()); }
    }
}
