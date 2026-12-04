package audit;

import java.lang.management.*;
import java.lang.reflect.*;
import java.nio.file.*;
import java.util.*;
import java.util.function.IntFunction;
import java.io.File;
import laoyu.viewpoint.*;
import zombie.core.*;

/** Isolates Java localization work; no renderer, game loop or save data is initialized. */
public final class TranslationBenchmark {
    static volatile long sink;
    static final com.sun.management.ThreadMXBean MEMORY=(com.sun.management.ThreadMXBean)ManagementFactory.getThreadMXBean();
    static final long THREAD=Thread.currentThread().threadId();
    static final List<String> results=new ArrayList<>();
    static int hash(Object value) {
        if(value instanceof String[] array)return Arrays.hashCode(array);
        return value.hashCode();
    }
    static void bench(String phase,String name,int count,IntFunction<Object> work) {
        for(int i=0;i<50000;i++)sink+=hash(work.apply(i));
        double[] times=new double[5],cpus=new double[5],allocs=new double[5];
        for(int r=0;r<5;r++) {
            long bytes=MEMORY.getThreadAllocatedBytes(THREAD),cpu=MEMORY.getCurrentThreadCpuTime(),start=System.nanoTime();
            long checksum=0;
            for(int i=0;i<count;i++)checksum+=hash(work.apply(i));
            long end=System.nanoTime(),cpuEnd=MEMORY.getCurrentThreadCpuTime(),bytesEnd=MEMORY.getThreadAllocatedBytes(THREAD);
            sink=checksum;times[r]=(double)(end-start)/count;cpus[r]=(double)(cpuEnd-cpu)/count;allocs[r]=(double)(bytesEnd-bytes)/count;
        }
        Arrays.sort(times);Arrays.sort(cpus);Arrays.sort(allocs);
        String record=String.format(Locale.ROOT,"{\"phase\":\"%s\",\"case\":\"%s\",\"wall_ns_per_call\":%.3f,\"cpu_ns_per_call\":%.3f,\"bytes_per_call\":%.3f}",phase,name,times[2],cpus[2],allocs[2]);
        results.add(record);System.out.println(record);
    }
    static void suite(String phase,String caption,String[] options) {
        String[] unknown=new String[2048],dynamic=new String[2048];
        for(int i=0;i<unknown.length;i++) {
            unknown[i]="未知物品 "+i;
            dynamic[i]=String.format(Locale.ROOT,"main %.0f%% (game %.1f, ours %.1f)  render %.0f%% (ours %.1f)  GPU %s",(double)(i%100),i*.001,i*.002,40d,i*.003,"62 %");
        }
        bench(phase,"passthrough_baseline",200000,i->"Graphics");
        bench(phase,"text_static_cached",200000,i->UiText.text("Graphics"));
        bench(phase,"text_unknown_cached",200000,i->UiText.text("绷带"));
        bench(phase,"text_unknown_eviction",24000,i->UiText.text(unknown[i%unknown.length]));
        bench(phase,"text_dynamic_eviction",24000,i->UiText.text(dynamic[i%dynamic.length]));
        bench(phase,"label_known",100000,i->UiText.label("Field of view##view.verticalFov"));
        bench(phase,"label_unknown",24000,i->UiText.label("UnknownOpt##other.key"));
        bench(phase,"shader_option_label",100000,i->UiText.label(caption));
        bench(phase,"option_values",24000,i->UiText.values(options,caption));
        bench(phase,"option_slider_format",24000,i->UiText.valueFormat(options[0].replace("%","%%"),caption));
    }
    @SuppressWarnings("unchecked")
    public static void main(String[] args) throws Exception {
        MEMORY.setThreadAllocatedMemoryEnabled(true);
        Class<?> ui=Class.forName("laoyu.viewpoint.UiText");
        Field templates=ui.getDeclaredField("TEMPLATES");templates.setAccessible(true);
        System.out.println("TEMPLATE_COUNT="+((List<?>)templates.get(null)).size());
        String[] defaults={"Off","Low","Default","High","Ultra"};
        suite("CN_no_imported_catalog","Ambient Occlusion##minecraft.none.AO",defaults);
        Object pack=Class.forName("viewpoint.iris.IrisPack").getMethod("load",File.class,Map.class).invoke(null,new File(args[0]),Map.of());
        Object source=pack.getClass().getField("source").get(pack);
        Map<String,String> en=(Map<String,String>)pack.getClass().getField("lang").get(pack);
        long start=System.nanoTime(),bytes=MEMORY.getThreadAllocatedBytes(THREAD);
        ShaderPackText.register(en,source);
        System.out.printf(Locale.ROOT,"REGISTER_MS=%.3f REGISTER_BYTES=%d%n",(System.nanoTime()-start)/1e6,MEMORY.getThreadAllocatedBytes(THREAD)-bytes);
        viewpoint.platform.Graphics.active=null;
        suite("CN_catalog_registered_builtin_active","Ambient Occlusion##minecraft.none.AO",defaults);
        viewpoint.platform.Graphics.active=pack;
        String id=(String)pack.getClass().getField("id").get(pack);
        Object all=pack.getClass().getField("options").get(pack);
        Object selected=null;
        for(Object option:(Iterable<?>)all.getClass().getMethod("all").invoke(all)) {
            List<String> values=(List<String>)option.getClass().getMethod("values").invoke(option);
            if(values.size()>=8 && values.size()<=20){selected=option;break;}
        }
        String name=(String)selected.getClass().getMethod("name").invoke(selected);
        List<String> raw=(List<String>)selected.getClass().getMethod("values").invoke(selected);
        Method label=pack.getClass().getMethod("label",String.class,String.class),text=pack.getClass().getMethod("text",String.class);
        String caption=label.invoke(pack,"option."+name,name)+"##minecraft."+id+"."+name;
        String[] options=new String[raw.size()];
        for(int i=0;i<options.length;i++)options[i]=text.invoke(pack,"prefix."+name)+""+label.invoke(pack,"value."+name+"."+raw.get(i),raw.get(i))+text.invoke(pack,"suffix."+name);
        System.out.println("SELECTED_OPTION="+name+" VALUES="+options.length);
        suite("CN_imported_pack_active",caption,options);
        Translator.language=Language.EN;
        suite("EN_imported_pack_active",caption,options);
        Files.writeString(Path.of(args[1]),"[\n"+String.join(",\n",results)+"\n]\n");
    }
}
