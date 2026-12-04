package laoyu.viewpoint;

import java.lang.ref.WeakReference;
import java.util.*;
import se.krka.kahlua.vm.*;
import zombie.Lua.Event;
import zombie.Lua.LuaEventManager;

/** Resolves add-on menu callers and the tile inspector's display-only notice. */
public final class AddonText {
    private record Notice(WeakReference<Prototype> prototype,int index,String original) {}
    private static final Map<KahluaTable,List<Notice>> NOTICES=Collections.synchronizedMap(new WeakHashMap<>());

    public static void register(KahluaTable env) {
        if(env==null)return;
        MovementDisplay.register(env);
        AdsDisplay.register(env);
        ViewpointLuaDisplay.register(env);
        InterfaceDisplay.register(env);
        env.rawset("LaoYuViewpointDisplayText",(JavaFunction)(frame,count)->
            frame.push(count>0 && frame.get(0) instanceof String value?UiText.text(value):null));
        env.rawset("LaoYuAddonMenuScope",(JavaFunction)AddonText::menuScope);
        env.rawset("LaoYuAddonInstallTileNotice",(JavaFunction)(f,n)->installNotice(env,f,n));
        env.rawset("LaoYuAddonTileNoticeText",(JavaFunction)(f,n)->noticeText(env,f,n));
    }

    private static boolean has(Prototype p,String value) {
        return p.constants!=null && Arrays.asList(p.constants).contains(value);
    }

    private static int menuScope(LuaCallFrame frame,int count) {
        Coroutine coroutine=frame.coroutine;
        int top=coroutine.getCallframeTop();
        for(int i=top-1;i>=Math.max(0,top-24);i--) {
            LuaCallFrame call=coroutine.getCallFrame(i);
            if(call.closure==null)continue;
            Prototype p=call.closure.prototype;
            if("openEquipChooser".equals(p.name) && p.numParams==3
                    && has(p,"Hold in Primary Hand") && has(p,"Hold in Secondary Hand"))return frame.push(1d);
            if("openLootDestChooser".equals(p.name) && p.numParams==1 && has(p," (current)"))return frame.push(2d);
            if("openEatPortionChooser".equals(p.name) && p.numParams==5 && has(p,"ContextMenu_Eat_All"))return frame.push(3d);
        }
        return frame.push(0d);
    }

    private static Prototype dumpPrototype(LuaClosure root) {
        Set<LuaClosure> seen=Collections.newSetFromMap(new IdentityHashMap<>());
        Deque<LuaClosure> pending=new ArrayDeque<>();pending.push(root);
        while(!pending.isEmpty() && seen.size()<256) {
            LuaClosure closure=pending.pop();
            if(!seen.add(closure))continue;
            Prototype p=closure.prototype;
            if("dump".equals(p.name) && has(p,"Tiles saved (")
                    && has(p,"[ViewpointTileFix] dump %d saved at %d,%d,%d"))return p;
            for(UpValue upvalue:closure.upvalues) {
                if(upvalue!=null && upvalue.getValue() instanceof LuaClosure child)pending.push(child);
            }
        }
        return null;
    }

    private static int installNotice(KahluaTable env,LuaCallFrame frame,int count) {
        if(count<1 || !(frame.get(0) instanceof LuaClosure refresh))return frame.push(0d);
        List<Notice> notices=NOTICES.computeIfAbsent(env,k->new ArrayList<>());
        ArrayList<Event> events=new ArrayList<>();HashMap<String,Event> byName=new HashMap<>();
        LuaEventManager.getEvents(events,byName);
        Event keys=byName.get("OnKeyPressed");
        if(keys==null)return frame.push(0d);
        if(keys.callbacks.contains(refresh))return frame.push((double)notices.size());
        for(int i=0;i<keys.callbacks.size();i++) {
            Prototype p=dumpPrototype(keys.callbacks.get(i));
            if(p==null)continue;
            for(int j=0;j<p.constants.length;j++) {
                if("Tiles saved (".equals(p.constants[j])) {
                    notices.add(new Notice(new WeakReference<>(p),j,"Tiles saved ("));
                    // Run before the inspector; retain the original callback's identity.
                    keys.callbacks.add(i,refresh);
                    return frame.push((double)notices.size());
                }
            }
        }
        return frame.push(0d);
    }

    private static int noticeText(KahluaTable env,LuaCallFrame frame,int count) {
        String translated=count>0 && frame.get(0) instanceof String s?s:null;
        int changed=0;
        for(Notice notice:NOTICES.getOrDefault(env,List.of())) {
            Prototype p=notice.prototype.get();
            if(p==null)continue;
            p.constants[notice.index]=translated==null?notice.original:translated;
            changed++;
        }
        return frame.push((double)changed);
    }
}
