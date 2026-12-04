package laoyu.pzopt;

import java.lang.management.ManagementFactory;
import java.util.*;
import zombie.core.*;

public final class PzoptPerformanceVerification {
    private static volatile long sink;
    public static void main(String[] args)throws Exception {
        zombie.ZomboidFileSystem.instance.init();Languages.instance.init();
        Translator.setLanguage(Languages.instance.getByName("CN"));
        var memory=(com.sun.management.ThreadMXBean)ManagementFactory.getThreadMXBean();
        memory.setThreadAllocatedMemoryEnabled(true);long thread=Thread.currentThread().getId();
        for(String source:new String[]{"performance overlay: waiting for frames","p50 1.23   p99 4.56   p99.9 7.89   max 8.0 ms   (120 frames / 5 s)","zombie.render.Default.update"}) {
            for(int i=0;i<50000;i++)sink+=UiText.text(source).length();
            double[] times=new double[5],allocations=new double[5];
            for(int round=0;round<5;round++) {
                long allocated=memory.getThreadAllocatedBytes(thread),start=System.nanoTime(),value=0;
                for(int i=0;i<100000;i++)value+=UiText.text(source).length();
                times[round]=(System.nanoTime()-start)/100000d;
                allocations[round]=(memory.getThreadAllocatedBytes(thread)-allocated)/100000d;sink=value;
            }
            Arrays.sort(times);Arrays.sort(allocations);
            if(allocations[2]!=0)throw new AssertionError("cached display allocated "+allocations[2]);
            System.out.printf(Locale.ROOT,"PZOPT_CACHED ns=%.3f bytes=%.3f source=%s%n",times[2],allocations[2],source);
        }
        System.out.println("PASS_PZOPT_CACHED_DISPLAY_ZERO_ALLOCATION");
    }
}
