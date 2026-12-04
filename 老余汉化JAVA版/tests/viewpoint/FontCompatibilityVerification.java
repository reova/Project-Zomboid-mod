package laoyu.viewpoint;

import imgui.*;
import imgui.gl3.ImGuiImplGl3;
import imgui.internal.ImGuiContext;
import java.lang.management.ManagementFactory;
import java.lang.reflect.*;
import java.nio.file.*;
import java.util.*;
import laoyu.viewpoint.asm.*;

/** Real native font composition; the renderer omits OpenGL upload in this fixture. */
public final class FontCompatibilityVerification {
    private static final String SYSTEM_FONT = "C:/Windows/Fonts/msyh.ttc";
    private static final Set<Integer> GLYPHS = new TreeSet<>();
    private static final com.sun.management.ThreadMXBean ALLOCATIONS =
        (com.sun.management.ThreadMXBean)ManagementFactory.getThreadMXBean();
    private static volatile Object pressure;
    private static final Field CONTEXT, BACKEND;
    static {
        try {
            Class<?> frame = Class.forName("viewpoint.platform.ImGuiFrame");
            CONTEXT = frame.getDeclaredField("context"); BACKEND = frame.getDeclaredField("backend");
            CONTEXT.setAccessible(true); BACKEND.setAccessible(true);
            for (String value : Strings.TEXT.values()) value.codePoints().filter(cp -> cp > 127).forEach(GLYPHS::add);
        } catch (ReflectiveOperationException error) { throw new ExceptionInInitializerError(error); }
    }

    public static final class Graphics {
        static int uploads;
        public static void glDeleteTextures(int texture) {}
        public static int glGenTextures() { uploads++; return 1; }
        public static void glBindTexture(int target,int texture) {}
        public static void glTexParameteri(int target,int parameter,int value) {}
        public static void glTexImage2D(int target,int level,int format,int width,int height,int border,
                                       int pixelFormat,int type,java.nio.ByteBuffer data) {}
    }

    private static void bind(ImGuiContext context, ImGuiImplGl3 renderer) throws Exception {
        ImGui.setCurrentContext(context); CONTEXT.set(null, context); BACKEND.set(null, renderer);
        ImGui.getIO().setDisplaySize(640,480); ImGui.getIO().setDeltaTime(1f/60f);
    }

    private static void glyphs(ImFont font) {
        for (int cp : GLYPHS) if (font.findGlyphNoFallback(cp).ptr == 0)
            throw new AssertionError("missing native glyph U+" + Integer.toHexString(cp));
    }

    private static void frame() {
        CnFont.newFrame(); glyphs(ImGui.getFont()); ImGui.endFrame();
    }

    private static void churn() {
        for (int n = 0; n < 4; n++) {
            Object[] arrays = new Object[40000];
            for (int i = 0; i < arrays.length; i++) {
                short[] values = new short[17]; Arrays.fill(values, (short)(i+1)); arrays[i] = values;
            }
            pressure = arrays; System.gc();
        }
        pressure = null; System.gc();
    }

    private static void transformedBinding() throws Exception {
        FontTransformer transformer = new FontTransformer();
        int[] stable = {0}, upload = {0};
        for (String name : List.of("imgui/ImGui", "imgui/ImFontConfig", "imgui/ImFontAtlas", "imgui/gl3/ImGuiImplGl3")) {
            byte[] original;
            try (var input = ImGui.class.getClassLoader().getResourceAsStream(name + ".class")) { original = input.readAllBytes(); }
            byte[] patched = transformer.transform(null,name,null,null,original);
            if (patched == null) throw new AssertionError("missing binding patch " + name);
            new ClassReader(patched).accept(new ClassVisitor(Opcodes.ASM9) {
                @Override public MethodVisitor visitMethod(int access,String method,String desc,String sig,String[] errors) {
                    return new MethodVisitor(Opcodes.ASM9) {
                        @Override public void visitMethodInsn(int op,String owner,String method,String desc,boolean itf) {
                            if (owner.equals("laoyu/viewpoint/NativeGlyphRanges") && method.equals("begin")) stable[0]++;
                            if (owner.equals("laoyu/viewpoint/CnFont") && method.equals("beforeFontUpload")) upload[0]++;
                        }
                    };
                }
            }, 0);
            Class.forName(name.replace('/','.'),false,FontCompatibilityVerification.class.getClassLoader()).getDeclaredMethods();
        }
        if (stable[0] != 8 || upload[0] != 1) throw new AssertionError("font binding hook coverage");
        System.out.println("PASS_FONT_BINDING_JVM_VERIFY_AND_8_RANGE_OVERLOADS");
    }

    private static void foreign() throws Exception {
        CONTEXT.set(null,null); BACKEND.set(null,null);
        ImGuiContext context = new ImGuiContext(ImGui.createContext().ptr);
        ImGui.setCurrentContext(context);
        try {
            ImFontAtlas atlas = ImGui.getIO().getFonts();
            ImFont font = atlas.addFontDefault();
            atlas.build(); CnFont.beforeFontUpload();
            if (font.findGlyphNoFallback('设').ptr != 0 || font.getConfigDataCount() != 1)
                throw new AssertionError("foreign context was modified");
        } finally { ImGui.destroyContext(context); }
    }

    private static long allocated() {
        return ALLOCATIONS.getThreadAllocatedBytes(Thread.currentThread().getId());
    }

    private static void performance() {
        int rounds = 5, frames = 20000;
        double[] overhead = new double[rounds];
        for (int i = 0; i < 5000; i++) { CnFont.newFrame(); ImGui.endFrame(); }
        CnFont.newFrame(); ImFont font = new ImFont(ImGui.getFont().ptr); ImGui.endFrame();
        int configs = font.getConfigDataCount(), uploads = Graphics.uploads;
        for (int r = 0; r < rounds; r++) {
            long start = System.nanoTime();
            for (int i = 0; i < frames; i++) { ImGui.newFrame(); ImGui.endFrame(); }
            long baseline = System.nanoTime() - start;
            start = System.nanoTime();
            for (int i = 0; i < frames; i++) { CnFont.newFrame(); ImGui.endFrame(); }
            overhead[r] = (System.nanoTime() - start - baseline) / (double)frames;
        }
        allocated(); long allocationStart = allocated();
        for (int i = 0; i < frames; i++) { CnFont.newFrame(); ImGui.endFrame(); }
        double bytes = (allocated() - allocationStart) / (double)frames;
        if (Graphics.uploads != uploads || configs != font.getConfigDataCount())
            throw new AssertionError("unchanged frames rebuilt fonts");
        Arrays.sort(overhead);
        double ns = overhead[rounds / 2];
        if (ns > 50000 || bytes > 1) throw new AssertionError("warm frame font overhead");
        System.out.printf(Locale.ROOT,"FONT_FRAME_OVERHEAD_NS=%.2f ALLOCATED_BYTES_PER_FRAME=%.4f UNCHANGED_UPLOADS=0%n",ns,bytes);
        System.out.println("PASS_FONT_WARM_FRAMES_NO_REBUILD_OR_ALLOCATION");
    }

    public static void main(String[] args) throws Exception {
        transformedBinding();
        Class<?> dh = Class.forName("pz.viewpointdh.Localization");
        Field translations = dh.getDeclaredField("ZH"); translations.setAccessible(true);
        for (Object value : ((Map<?,?>)translations.get(null)).values())
            value.toString().codePoints().filter(cp -> cp > 127).forEach(GLYPHS::add);
        GLYPHS.addAll("远景扩展".codePoints().boxed().toList());
        Method dhFont = dh.getMethod("font");
        foreign();
        ImGuiImplGl3 renderer = new ImGuiImplGl3();
        // An add-on contributes to a window that already exists before our atlas
        // is installed. Active-context detection must work without createContext.
        ImGuiContext early = new ImGuiContext(ImGui.createContext().ptr);
        ImGui.setCurrentContext(early); ImGui.getIO().getFonts().addFontDefault();
        bind(early,renderer); dhFont.invoke(null); frame(); churn(); renderer.updateFontsTexture(); frame();
        ImGui.destroyContext(early); CONTEXT.set(null,null);
        System.out.println("PASS_EXTENSION_BEFORE_CN_CONTEXT_INSTALLATION");
        ImGuiContext context = CnFont.createContext(); bind(context,renderer);
        try {
            ImGuiContext other = new ImGuiContext(ImGui.createContext().ptr);
            ImGui.setCurrentContext(other);
            ImGuiContext snapshot = CnFont.snapshotContext();
            bind(context,renderer); frame();
            if (snapshot.ptr != other.ptr) throw new AssertionError("previous context wrapper overwritten");
            ImGui.setCurrentContext(snapshot);
            if (ImGui.getCurrentContext().ptr != other.ptr) throw new AssertionError("previous context restoration");
            ImGui.destroyContext(other); bind(context,renderer);
            System.out.println("PASS_PREVIOUS_FRAME_CONTEXT_SNAPSHOT_AND_RESTORATION");
            for (int cycle = 0; cycle < 6; cycle++) {
                frame(); churn(); dhFont.invoke(null); churn(); renderer.updateFontsTexture(); frame();
            }
            System.out.println("PASS_REAL_DISTANT_HORIZON_GC_REBUILD_CYCLES=6 GLYPHS=" + GLYPHS.size());

            ImFontAtlas atlas = new ImFontAtlas(ImGui.getIO().getFonts().ptr);
            ImFontConfig config = new ImFontConfig();
            ImFont custom;
            try {
                config.setSizePixels(22f); config.setGlyphOffset(1f,2f);
                config.setGlyphRanges(new short[]{'A','Z',0});
                custom = atlas.addFontFromFileTTF(SYSTEM_FONT,22f,config,new short[]{(short)0x9f98,(short)0x9f98,0});
                if (config.getSizePixels() != 22f || config.getGlyphOffsetX() != 1f
                        || !Arrays.equals(config.getGlyphRanges(),new short[]{'A','Z',0}))
                    throw new AssertionError("borrowed configuration changed");
            } finally { config.destroy(); }
            churn(); renderer.updateFontsTexture(); frame(); glyphs(custom);
            if (custom.findGlyphNoFallback(0x9f98).ptr == 0 || custom.getFontSize() != 22f)
                throw new AssertionError("extension glyph/size lost");
            ImFont another = atlas.addFontFromFileTTF(SYSTEM_FONT,18f,new short[]{'A','Z',0});
            config = new ImFontConfig();
            try {
                config.setGlyphRanges(new short[]{'A','Z',0});
                atlas.addFontFromFileTTF(SYSTEM_FONT,19f,config);
            } finally { config.destroy(); }
            byte[] bytes;
            try (var in = CnFont.class.getResourceAsStream("/fonts/ViewpointCN.ttf")) { bytes = in.readAllBytes(); }
            atlas.addFontFromMemoryTTF(bytes,17f,new short[]{'A','Z',0});
            config = new ImFontConfig();
            try { atlas.addFontFromMemoryTTF(bytes,16f,config,new short[]{'A','Z',0}); }
            finally { config.destroy(); }
            churn(); renderer.updateFontsTexture(); frame(); glyphs(another);
            System.out.println("PASS_EXTENSION_FONTS_RANGE_CONFIG_SIZE_AND_CUSTOM_GLYPHS");

            ImGuiContext boot = new ImGuiContext(ImGui.createContext().ptr);
            ImGui.setCurrentContext(boot);
            config = new ImFontConfig();
            config.setGlyphRanges(new short[]{(short)0x9f98,(short)0x9f98,0});
            churn(); bind(context,renderer);
            ImFont preconfigured;
            try { preconfigured = atlas.addFontFromFileTTF(SYSTEM_FONT,20f,config); }
            finally { config.destroy(); }
            renderer.updateFontsTexture(); churn(); renderer.updateFontsTexture(); frame(); glyphs(preconfigured);
            if (preconfigured.findGlyphNoFallback(0x9f98).ptr == 0)
                throw new AssertionError("preconfigured extension glyph range lost");
            ImGui.destroyContext(boot); bind(context,renderer);
            System.out.println("PASS_FONT_CONFIG_PREPARED_BEFORE_VIEWPOINT_CONTEXT");

            // Replace the active atlas with an independent, already-built one.
            ImGuiContext holder = new ImGuiContext(ImGui.createContext().ptr);
            ImGui.setCurrentContext(holder);
            ImFontAtlas replacement = new ImFontAtlas(ImGui.getIO().getFonts().ptr);
            replacement.addFontDefault(); replacement.build();
            bind(context,renderer); ImGui.getIO().setFonts(replacement); ImGui.getIO().setFontDefault(new ImFont(0));
            frame();
            replacement.clear(); ImGui.getIO().setFontDefault(new ImFont(0)); replacement.addFontDefault();
            renderer.updateFontsTexture(); churn(); renderer.updateFontsTexture(); frame();
            ImGui.getIO().setFonts(atlas); ImGui.getIO().setFontDefault(new ImFont(0));
            ImGui.destroyContext(holder); bind(context,renderer); frame();
            System.out.println("PASS_FONT_ATLAS_REPLACEMENT_AND_CLEAR_REBUILD");
            performance();
        } finally { ImGui.destroyContext(context); }
        foreign();
        for (int i = 0; i < 3; i++) {
            context = CnFont.createContext(); bind(context,renderer);
            frame(); churn(); renderer.updateFontsTexture(); frame(); ImGui.destroyContext(context);
            foreign();
        }
        System.out.println("PASS_FONT_CONTEXT_RECREATION_AND_FOREIGN_SCOPE");
    }
}
