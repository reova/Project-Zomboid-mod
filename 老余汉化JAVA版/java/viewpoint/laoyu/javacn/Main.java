package laoyu.javacn;

import java.lang.instrument.Instrumentation;
import java.lang.reflect.InvocationTargetException;
import java.nio.file.*;
import java.security.MessageDigest;
import java.util.HexFormat;
import java.util.jar.JarFile;

/** Entry point for the standalone Java localization collection. */
public final class Main {
    private static boolean installed;
    private static JarFile runtimeJar;

    public static void main(String[] args) {
        try {
            Class<?> loader=Class.forName("me.zed_0xff.zombie_buddy.Loader");
            Instrumentation instrumentation;
            try {
                instrumentation=(Instrumentation)loader.getMethod("getInstrumentation").invoke(null);
            } catch(NoSuchMethodException missingPublicApi) {
                var field=loader.getDeclaredField("g_instrumentation");
                field.setAccessible(true);
                instrumentation=(Instrumentation)field.get(null);
            }
            install(instrumentation,true);
        } catch(Throwable error) {
            Throwable cause=error instanceof InvocationTargetException invocation?invocation.getCause():error;
            System.err.println("[LaoYu Java CN] startup failed: "+cause);
        }
    }
    public static void premain(String args, Instrumentation instrumentation) {
        try { install(instrumentation,false); }
        catch(Throwable error) { throw new IllegalStateException("LaoYu Java CN agent startup failed",error); }
    }

    private static synchronized void install(Instrumentation instrumentation,boolean luaReady)throws Exception {
        if(installed)return;
        if(instrumentation==null)throw new IllegalStateException("ZombieBuddy instrumentation is unavailable");
        // The approved JAR contains every runtime byte; no external mod code is fetched.
        byte[] bytes=Payload.runtime();
        String digest=HexFormat.of().formatHex(MessageDigest.getInstance("SHA-256").digest(bytes));
        if(!Payload.HASH.equals(digest))throw new IllegalStateException("Embedded runtime checksum mismatch");
        Path directory=Files.createTempDirectory("laoyu-javacn-");
        Path file=directory.resolve("runtime.jar");
        directory.toFile().deleteOnExit();file.toFile().deleteOnExit();
        Files.write(file,bytes,StandardOpenOption.CREATE_NEW);
        runtimeJar=new JarFile(file.toFile(),true);
        instrumentation.appendToSystemClassLoaderSearch(runtimeJar);
        Class<?> hooks=Class.forName("laoyu.javacn.RuntimeHooks",true,ClassLoader.getSystemClassLoader());
        hooks.getMethod("install",Instrumentation.class,boolean.class).invoke(null,instrumentation,luaReady);
        installed=true;
    }
}
