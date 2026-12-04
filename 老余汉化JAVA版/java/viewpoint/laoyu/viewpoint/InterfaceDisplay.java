package laoyu.viewpoint;

import java.util.*;
import se.krka.kahlua.vm.*;

/** Applies only the Interface's verified display constants and weapon detail. */
public final class InterfaceDisplay {
    private record Slot(int index,String source) {}
    private static final Map<Prototype,List<Slot>> SLOTS=new WeakHashMap<>();
    private static final Set<LuaClosure> WRAPPERS=Collections.newSetFromMap(new WeakHashMap<>());
    private static final Map<String,Set<String>> ALLOWED=Map.of(
        "skills",Set.of("MAX","   %s / %s xp"),"health",Set.of("Exercise"),
        "inventory",Set.of("E","H"));

    public static void register(KahluaTable env) {
        env.rawset("LaoYuInterfaceUiConstants",(JavaFunction)InterfaceDisplay::constants);
        env.rawset("LaoYuInterfaceWeaponDetail",(JavaFunction)InterfaceDisplay::weapon);
    }

    private static boolean has(Prototype p,String value) {
        return p.constants!=null && Arrays.asList(p.constants).contains(value);
    }

    private static int constants(LuaCallFrame frame,int count) {
        if(count<3 || !(frame.get(0) instanceof KahluaTable table) || !(frame.get(1) instanceof String role)
                || !(frame.get(2) instanceof KahluaTable translations))return frame.push(0d);
        Set<String> allowed=ALLOWED.get(role);if(allowed==null)return frame.push(0d);
        Deque<LuaClosure> pending=new ArrayDeque<>();
        KahluaTableIterator iterator=table.iterator();
        while(iterator.advance())if(iterator.getValue() instanceof LuaClosure closure)pending.push(closure);
        Set<LuaClosure> seen=Collections.newSetFromMap(new IdentityHashMap<>());
        Set<Prototype> prototypes=Collections.newSetFromMap(new IdentityHashMap<>());
        int changed=0;
        while(!pending.isEmpty() && seen.size()<512) {
            LuaClosure closure=pending.pop();if(!seen.add(closure))continue;
            Deque<Prototype> nested=new ArrayDeque<>();nested.push(closure.prototype);
            while(!nested.isEmpty()) {
                Prototype p=nested.pop();if(!prototypes.add(p))continue;
                boolean inventory="inventory".equals(role);
                boolean shape=!inventory || (has(p,"equipped") && has(p,"hotbar") && has(p,"drawItemIcon"));
                List<Slot> slots=SLOTS.get(p);
                if(slots==null && shape && p.constants!=null) {
                    slots=new ArrayList<>();
                    for(int i=0;i<p.constants.length;i++)if(p.constants[i] instanceof String source && allowed.contains(source))slots.add(new Slot(i,source));
                    if(!slots.isEmpty())SLOTS.put(p,slots);
                }
                if(slots!=null)for(Slot slot:slots) {
                    Object value=translations.rawget(slot.source);
                    if(value instanceof String text){p.constants[slot.index]=text;changed++;}
                }
                if(p.prototypes!=null)for(Prototype child:p.prototypes)nested.push(child);
            }
            for(UpValue value:closure.upvalues)if(value!=null && value.getValue() instanceof LuaClosure child)pending.push(child);
        }
        return frame.push((double)changed);
    }

    private static int weapon(LuaCallFrame frame,int count) {
        if(count<2 || !(frame.get(0) instanceof KahluaTable table) || !(frame.get(1) instanceof LuaClosure factory))return frame.push(0d);
        Deque<LuaClosure> pending=new ArrayDeque<>();KahluaTableIterator iterator=table.iterator();
        while(iterator.advance())if(iterator.getValue() instanceof LuaClosure closure)pending.push(closure);
        Set<LuaClosure> seen=Collections.newSetFromMap(new IdentityHashMap<>());int changed=0;
        while(!pending.isEmpty() && seen.size()<256) {
            LuaClosure closure=pending.pop();if(!seen.add(closure))continue;
            for(UpValue value:closure.upvalues) {
                if(value==null || !(value.getValue() instanceof LuaClosure child) || WRAPPERS.contains(child))continue;
                Prototype p=child.prototype;
                if("detailText".equals(p.name) && p.numParams==1 && has(p,"jammed") && has(p,"noMag") && has(p,"upper")) {
                    Object replacement=frame.getThread().call(factory,child,null,null);
                    if(replacement instanceof LuaClosure wrapper){WRAPPERS.add(wrapper);value.setValue(wrapper);changed++;}
                } else pending.push(child);
            }
        }
        return frame.push((double)changed);
    }
}
