package laoyu.viewpoint;

import java.util.*;
import se.krka.kahlua.vm.*;
import zombie.Lua.Event;
import zombie.Lua.LuaEventManager;

/** Local display adapters for Source Movement and Parkour notifications. */
public final class MovementDisplay {
    private static final Set<LuaClosure> WRAPPERS=Collections.newSetFromMap(new WeakHashMap<>());
    private static final Set<Prototype> MANAGERS=Collections.newSetFromMap(new WeakHashMap<>());
    private static final Set<Prototype> RADIALS=Collections.newSetFromMap(new WeakHashMap<>());

    public static void register(KahluaTable env) {
        if(env==null)return;
        env.rawset("LaoYuMovementDisplayText",(JavaFunction)(frame,count)->
            frame.push(count>0 && frame.get(0) instanceof String value?text(value):null));
        env.rawset("LaoYuMovementHookSource",(JavaFunction)MovementDisplay::hookSource);
        env.rawset("LaoYuMovementHookThirdKeys",(JavaFunction)MovementDisplay::hookThirdKeys);
    }

    public static String text(String value) {
        if(value==null || !UiText.chinese())return value;
        if(!value.startsWith("Parkour level "))return UiText.text(value);
        String[] parts=value.split(" - ",-1);
        String level=parts[0].substring("Parkour level ".length());
        if(!level.matches("[0-9]+"))return value;
        StringBuilder display=new StringBuilder(UiText.text(parts[0]));
        for(int i=1;i<parts.length;i++) {
            if(!parts[i].endsWith(" unlocked"))return value;
            display.append(" - ").append(UiText.text(parts[i]));
        }
        return display.toString();
    }

    private static boolean has(Prototype prototype,String value) {
        return prototype.constants!=null && Arrays.asList(prototype.constants).contains(value);
    }

    private static boolean sourceRoot(Prototype prototype) {
        if(prototype.constants==null)return false;
        String file=prototype.filename!=null?prototype.filename:prototype.file;
        if(file!=null && !file.replace('\\','/').endsWith("SourceMovement.lua"))return false;
        for(Object value:prototype.constants)if(value instanceof String name && name.startsWith("SourceMove_"))return true;
        return false;
    }

    private static int hookSource(LuaCallFrame frame,int count) {
        if(count<1 || !(frame.get(0) instanceof LuaClosure factory))return frame.push(0d);
        ArrayList<Event> events=new ArrayList<>();HashMap<String,Event> byName=new HashMap<>();
        LuaEventManager.getEvents(events,byName);
        Set<LuaClosure> seen=Collections.newSetFromMap(new IdentityHashMap<>());
        Deque<LuaClosure> pending=new ArrayDeque<>();
        for(String name:new String[]{"OnGameStart","OnTick","OnKeyPressed","OnServerCommand","OnPostUIDraw"}) {
            Event event=byName.get(name);
            if(event!=null)for(LuaClosure closure:event.callbacks)if(sourceRoot(closure.prototype))pending.push(closure);
        }
        int changed=0;
        while(!pending.isEmpty() && seen.size()<256) {
            LuaClosure closure=pending.pop();
            if(!seen.add(closure) || WRAPPERS.contains(closure))continue;
            Prototype prototype=closure.prototype;
            if(!MANAGERS.contains(prototype) && has(prototype,"getTextManager")) {
                for(int i=0;i<prototype.constants.length;i++)if("getTextManager".equals(prototype.constants[i])) {
                    prototype.constants[i]="LaoYuSourceMovementTextManager";changed++;
                }
                MANAGERS.add(prototype);
            }
            for(UpValue upvalue:closure.upvalues) {
                if(upvalue==null || !(upvalue.getValue() instanceof LuaClosure child) || WRAPPERS.contains(child))continue;
                Prototype p=child.prototype;
                if("note".equals(p.name) && p.numParams==1 && has(p,"setHaloNote") && has(p,"getPlayer")) {
                    Object replacement=frame.getThread().call(factory,child,null,null);
                    if(replacement instanceof LuaClosure wrapper) {
                        WRAPPERS.add(wrapper);upvalue.setValue(wrapper);changed++;
                    }
                } else pending.push(child);
            }
        }
        return frame.push((double)changed);
    }

    private static int hookThirdKeys(LuaCallFrame frame,int count) {
        if(count<1 || !(frame.get(0) instanceof LuaClosure closure))return frame.push(0d);
        Deque<Prototype> pending=new ArrayDeque<>();pending.push(closure.prototype);
        int changed=0;
        while(!pending.isEmpty()) {
            Prototype prototype=pending.pop();
            if(!RADIALS.contains(prototype) && has(prototype,"media/ui/ViewpointThirdPerson/")
                    && has(prototype,"Keys") && has(prototype,"label")) {
                for(int i=0;i<prototype.constants.length;i++)if("label".equals(prototype.constants[i])) {
                    prototype.constants[i]="LaoYuDisplayLabel";changed++;
                }
                RADIALS.add(prototype);
            }
            if(prototype.prototypes!=null)for(Prototype child:prototype.prototypes)pending.push(child);
        }
        return frame.push((double)changed);
    }
}
