package laoyu.viewpoint;

import imgui.*;
import imgui.gl3.ImGuiImplGl3;
import imgui.internal.ImGuiContext;
import java.io.InputStream;
import java.lang.reflect.Field;
import java.util.*;

public final class CnFont {
    private static final short[] RANGES = {0x20, 0xff, 0x370, 0x3ff, 0x2000, 0x2bff,
        0x3000, 0x303f, 0x3400, 0x4dbf, 0x4e00, (short)0x9fff, (short)0xff00, (short)0xffef, 0};
    private static final int[] CHECK_GLYPHS = "设置控制相机移动调试拾取汉化".codePoints().toArray();
    private static final Map<Long, AtlasState> ATLASES = new HashMap<>();
    private static final ThreadLocal<Boolean> MERGING = ThreadLocal.withInitial(() -> false);
    private static final ThreadLocal<ImGuiContext> PREVIOUS =
        ThreadLocal.withInitial(() -> new ImGuiContext(0));
    private static volatile ImFontAtlas prepared;
    private static ImGuiContext fontOwner;
    private static boolean attempted, warned;
    private static long managedContext, activeAtlas;
    private static ImGuiContext managedHandle, retiredHandle;
    private static AtlasState activeState;
    private static Field contextField, backendField;
    private static boolean fieldsChecked;
    private static byte[] fontBytes;

    private static final class AtlasState {
        final Set<Long> fonts = new HashSet<>();
        boolean wasBuilt;
        long revision, checkedRevision = -1, checkedFont;
    }

    private static AtlasState state(long pointer) {
        if (pointer != activeAtlas) {
            activeAtlas = pointer;
            activeState = ATLASES.get(pointer);
        }
        return activeState;
    }

    public static ImGuiContext snapshotContext() {
        // The binding's shared return wrapper is overwritten by later font checks.
        ImGuiContext snapshot = PREVIOUS.get();
        snapshot.ptr = ImGui.getCurrentContext().ptr;
        return snapshot;
    }

    public static void contextCreated(ImGuiContext context) {
        // Native addresses can be reused after destroyContext() without arguments.
        if (context.ptr == managedContext) {
            retiredHandle = managedHandle;
            managedHandle = null;
            managedContext = 0;
        }
    }

    public static void contextDestroyed(ImGuiContext context) {
        if (context.ptr == managedContext) {
            retiredHandle = managedHandle;
            managedHandle = null;
            managedContext = 0;
        }
    }

    // Prebuild once on the JavaMod loading thread and reuse this atlas.
    public static synchronized void prepare() {
        if (attempted) return;
        attempted = true;
        ImGuiContext previous = new ImGuiContext(ImGui.getCurrentContext().ptr);
        ImGuiContext owner = null;
        try {
            owner = new ImGuiContext(ImGui.createContext().ptr);
            ImGui.setCurrentContext(owner);
            ImFontAtlas atlas = new ImFontAtlas(ImGui.getIO().getFonts().ptr);
            install(atlas);
            build(atlas);
            fontOwner = owner;
            prepared = atlas;
        } catch (Throwable error) {
            if (owner != null) ImGui.destroyContext(owner);
            warn("font prepare failed", error);
        } finally { ImGui.setCurrentContext(previous); }
    }

    public static ImGuiContext createContext() {
        prepare();
        ImFontAtlas atlas = prepared;
        if (atlas != null) {
            ImGuiContext context = new ImGuiContext(ImGui.createContext(atlas).ptr);
            managedContext = context.ptr;
            managedHandle = context;
            return context;
        }
        ImGuiContext previous = new ImGuiContext(ImGui.getCurrentContext().ptr);
        ImGuiContext context = new ImGuiContext(ImGui.createContext().ptr);
        ImGui.setCurrentContext(context);
        managedContext = context.ptr;
        managedHandle = context;
        install();
        if (previous.ptr != 0) ImGui.setCurrentContext(previous);
        return context;
    }

    public static void install() {
        try {
            managedContext = ImGui.getCurrentContext().ptr;
            managedHandle = new ImGuiContext(managedContext);
            install(new ImFontAtlas(ImGui.getIO().getFonts().ptr));
        } catch (Throwable error) { warn("font failed", error); }
    }

    private static ImFont install(ImFontAtlas atlas) throws Exception {
        boolean previous = MERGING.get();
        MERGING.set(true);
        try {
            ImFont font = atlas.addFontDefault();
            merge(atlas, 13f);
            AtlasState state = new AtlasState();
            state.fonts.add(font.ptr);
            state.revision++;
            ATLASES.put(atlas.ptr, state);
            activeAtlas = atlas.ptr;
            activeState = state;
            return font;
        } finally { MERGING.set(previous); }
    }

    private static void merge(ImFontAtlas atlas, float size) throws Exception {
        if (fontBytes == null) {
            try (InputStream in = CnFont.class.getResourceAsStream("/fonts/ViewpointCN.ttf")) {
                if (in == null) throw new IllegalStateException("missing bundled font");
                fontBytes = in.readAllBytes();
            }
        }
        ImFontConfig config = new ImFontConfig();
        boolean previous = MERGING.get();
        MERGING.set(true);
        try {
            config.setMergeMode(true);
            // Java reachability alone does not keep the JNI array address stable.
            NativeGlyphRanges.stabilize(config, RANGES);
            atlas.addFontFromMemoryTTF(fontBytes, size > 0 ? size : 13f, config);
        } finally { config.destroy(); MERGING.set(previous); }
    }

    private static boolean isViewpointContext() {
        long current = ImGui.getCurrentContext().ptr;
        if (current == 0) return false;
        if (current == managedContext) return true;
        resolveFields();
        if (contextField != null) {
            try {
                Object context = contextField.get(null);
                if (context instanceof ImGuiContext value && value.ptr == current && value != retiredHandle) {
                    managedContext = current;
                    managedHandle = value;
                    return true;
                }
            } catch (IllegalAccessException ignored) {}
        }
        return false;
    }

    public static boolean isViewpointAtlas(ImFontAtlas atlas) {
        return isViewpointContext() && atlas.ptr == ImGui.getIO().getFonts().ptr;
    }

    private static void resolveFields() {
        if (fieldsChecked) return;
        fieldsChecked = true;
        try {
            Class<?> frame = Class.forName("viewpoint.platform.ImGuiFrame", false, CnFont.class.getClassLoader());
            contextField = frame.getDeclaredField("context");
            backendField = frame.getDeclaredField("backend");
            contextField.setAccessible(true);
            backendField.setAccessible(true);
        } catch (ReflectiveOperationException | LinkageError ignored) {
            contextField = null;
            backendField = null;
        }
    }

    public static void glyphRangesChanged(ImFontConfig config, short[] ranges) {
        if (isViewpointContext()) NativeGlyphRanges.stabilize(config, ranges);
    }

    public static void prepareConfig(ImFontConfig config) {
        // Add-ons may prepare a configuration before the Viewpoint window exists.
        if (config != null && config.getGlyphRanges() != null && isViewpointContext())
            NativeGlyphRanges.stabilize(config, config.getGlyphRanges());
    }

    public static void fontAdded(ImFont font, ImFontAtlas atlas, float size) {
        if (MERGING.get() || font.ptr == 0 || !isViewpointAtlas(atlas)) return;
        try {
            AtlasState state = state(atlas.ptr);
            if (state == null) {
                state = new AtlasState();
                ATLASES.put(atlas.ptr, state);
                activeState = state;
            }
            // Cleared atlases can reuse former font addresses. Unloaded output
            // after an earlier build denotes a new font, rather than a merge.
            if (state.wasBuilt && !font.isLoaded()) {
                state.fonts.clear();
                state.wasBuilt = false;
            }
            if (state.fonts.add(font.ptr)) merge(atlas, size);
            state.revision++;
        } catch (Throwable error) { warn("font extension failed", error); }
    }

    public static void atlasCleared(ImFontAtlas atlas) {
        if (!isViewpointAtlas(atlas)) return;
        AtlasState state = state(atlas.ptr);
        if (state == null) return;
        // Rebuilt theme fonts can reuse an old native address before a new frame.
        state.fonts.clear();
        state.wasBuilt = false;
        state.checkedFont = 0;
        state.checkedRevision = -1;
        state.revision++;
    }

    public static void clearAtlas(ImFontAtlas atlas) {
        atlasCleared(atlas);
        atlas.clear();
    }

    public static void beforeFontUpload() {
        if (!isViewpointContext()) return;
        try {
            ImFontAtlas atlas = new ImFontAtlas(ImGui.getIO().getFonts().ptr);
            if (atlas.getLocked()) return;
            if (state(atlas.ptr) == null) {
                // Late attachment / replacement: retain third-party fonts and input.
                ImGui.getIO().setFontDefault(install(atlas));
            }
            state(atlas.ptr).revision++;
        } catch (Throwable error) { warn("font upload preparation failed", error); }
    }

    private static void build(ImFontAtlas atlas) {
        if (!atlas.build()) throw new IllegalStateException("font atlas build failed");
        AtlasState state = state(atlas.ptr);
        if (state != null) state.wasBuilt = true;
    }

    private static void upload(ImFontAtlas atlas) throws IllegalAccessException {
        resolveFields();
        Object backend = backendField == null ? null : backendField.get(null);
        if (backend instanceof ImGuiImplGl3 renderer) renderer.updateFontsTexture();
        else build(atlas);
    }

    public static void newFrame() {
        long context = ImGui.getCurrentContext().ptr;
        if (managedContext != context) managedHandle = new ImGuiContext(context);
        managedContext = context;
        ImFontAtlas atlas = ImGui.getIO().getFonts();
        AtlasState state = state(atlas.ptr);
        try {
            if (state == null) {
                beforeFontUpload();
                state = state(atlas.ptr);
            }
            if (!atlas.isBuilt()) upload(atlas);
        } catch (Throwable error) { warn("font refresh failed", error); }
        ImGui.newFrame();
        if (state == null) return;
        state.wasBuilt = true;
        ImFont font = ImGui.getFont();
        if (state.checkedFont == font.ptr && state.checkedRevision == state.revision) return;
        boolean complete = true;
        for (int codepoint : CHECK_GLYPHS)
            if (font.findGlyphNoFallback(codepoint).ptr == 0) { complete = false; break; }
        if (!complete) {
            // Only the empty frame has started; font mutation must occur unlocked.
            ImGui.endFrame();
            try {
                ImFont fallback = atlas.addFontDefault();
                ImGui.getIO().setFontDefault(fallback);
                upload(atlas);
            } catch (Throwable error) { warn("font recovery failed", error); }
            ImGui.newFrame();
            font = ImGui.getFont();
        }
        state.checkedFont = font.ptr;
        state.checkedRevision = state.revision;
    }

    private static void warn(String message, Throwable error) {
        if (warned) return;
        warned = true;
        System.err.println("[LaoYu Viewpoint CN] " + message + ": " + error);
    }
}
