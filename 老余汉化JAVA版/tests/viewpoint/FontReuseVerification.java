package laoyu.viewpoint;

import imgui.*;
import imgui.internal.ImGuiContext;
import imgui.type.ImInt;
import java.util.*;

/** Native context lifetime and warm atlas reuse, without the Java agent. */
public final class FontReuseVerification {
    public static void main(String[] args) {
        ImGuiContext unrelated=new ImGuiContext(ImGui.createContext().ptr);
        long start=System.nanoTime();CnFont.prepare();
        double preparation=(System.nanoTime()-start)/1e6;
        if(ImGui.getCurrentContext().ptr!=unrelated.ptr)throw new AssertionError("prepare changed current context");
        ImGui.destroyContext(unrelated);
        long atlasPointer=0;int width=0,height=0;
        double[] times=new double[9];
        for(int i=0;i<times.length;i++) {
            start=System.nanoTime();
            ImGuiContext context=CnFont.createContext();
            try {
                ImFontAtlas atlas=ImGui.getIO().getFonts();
                if(!atlas.isBuilt())throw new AssertionError("warm atlas was not built");
                if(atlasPointer==0)atlasPointer=atlas.ptr;
                else if(atlasPointer!=atlas.ptr)throw new AssertionError("context recreated atlas");
                ImInt w=new ImInt(),h=new ImInt();atlas.getTexDataAsRGBA32(w,h);
                width=w.get();height=h.get();
                times[i]=(System.nanoTime()-start)/1e6;
                ImGui.getIO().setDisplaySize(640,480);ImGui.getIO().setDeltaTime(1f/60f);
                ImGui.newFrame();
                for(int cp:"汉化光影设置物品僵尸".codePoints().toArray())
                    if(ImGui.getFont().findGlyphNoFallback(cp).ptr==0)throw new AssertionError("missing Chinese glyph");
                ImGui.endFrame();
            } finally {ImGui.destroyContext(context);}
            // The binding returns reused wrappers. Accessing a foreign atlas must
            // not overwrite the retained shared atlas or its owning context.
            ImGui.createContext();ImGui.getIO().getFonts().addFontDefault();ImGui.destroyContext();
        }
        Arrays.sort(times);
        System.out.printf(Locale.ROOT,"PREPARE_MS=%.3f WARM_CONTEXT_MEDIAN_MS=%.3f ATLAS=%dx%d RGBA_MiB=%.3f%n",
            preparation,times[times.length/2],width,height,width*(double)height*4/(1024*1024));
        System.out.println("PASS_NATIVE_FONT_PREPARE_CONTEXT_PRESERVATION_AND_REUSE");
    }
}
