package laoyu.viewpoint;

import java.util.*;
import se.krka.kahlua.vm.*;

/** Routes Viewpoint's own radial and controller prompts to display adapters. */
public final class ViewpointLuaDisplay {
    private static final Set<Prototype> PATCHED=Collections.newSetFromMap(new WeakHashMap<>());

    public static void register(KahluaTable env) {
        env.rawset("LaoYuViewpointHookLuaDisplay",(JavaFunction)ViewpointLuaDisplay::hook);
    }

    private static boolean has(Prototype p,String value) {
        return p.constants!=null && Arrays.asList(p.constants).contains(value);
    }

    private static int hook(LuaCallFrame frame,int count) {
        if(count<1 || !(frame.get(0) instanceof LuaClosure root))return frame.push(0d);
        Set<LuaClosure> seen=Collections.newSetFromMap(new IdentityHashMap<>());
        Deque<LuaClosure> pending=new ArrayDeque<>();pending.push(root);
        int changed=0;
        while(!pending.isEmpty() && seen.size()<256) {
            LuaClosure closure=pending.pop();
            if(!seen.add(closure))continue;
            Prototype p=closure.prototype;
            if(!PATCHED.contains(p)) {
                String from=null,to=null;
                if(has(p,"playerNum") && has(p,"next") && has(p,"addSlice")) {
                    from="addSlice";to="LaoYuViewpointAddSlice";
                } else if(has(p,"getFocusForPlayer") && has(p,"Pads") && has(p,"drawText")) {
                    from="drawText";to="LaoYuViewpointDrawText";
                }
                if(from!=null) {
                    for(int i=0;i<p.constants.length;i++)if(from.equals(p.constants[i]))p.constants[i]=to;
                    PATCHED.add(p);changed++;
                }
            }
            for(UpValue value:closure.upvalues)
                if(value!=null && value.getValue() instanceof LuaClosure child)pending.push(child);
        }
        return frame.push((double)changed);
    }
}
