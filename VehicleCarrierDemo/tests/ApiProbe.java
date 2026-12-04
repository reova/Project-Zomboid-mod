import zombie.Lua.LuaManager;
import zombie.core.Core;
import zombie.ZomboidFileSystem;
import se.krka.kahlua.luaj.compiler.LuaCompiler;
public class ApiProbe {
 // Keep the real player/action graph, but omit the GPU-backed animation player.
 public static class HeadlessPlayer extends zombie.characters.IsoPlayer {
  public HeadlessPlayer(zombie.iso.IsoCell cell) { super(cell); }
  @Override public zombie.core.skinnedmodel.animation.AnimationPlayer getAnimationPlayer() { return null; }
  @Override public void Say(String text) { throw new AssertionError("Audible speech invoked"); }
  @Override public void SayWhisper(String text) { throw new AssertionError("Whisper invoked"); }
  @Override public void SayShout(String text) { throw new AssertionError("Shout invoked"); }
 }
 public static class RecordingChat extends zombie.chat.ChatElement {
  public String last; public int count;
  public RecordingChat(zombie.characters.IsoPlayer owner) { super(owner,5,"player"); }
  @Override public void addChatLine(String text,float r,float g,float b,zombie.ui.UIFont font,float range,String tag,boolean a,boolean c,boolean d,boolean e,boolean f,boolean h) {
   last=text;count++;
   if(font!=zombie.ui.UIFont.Dialogue)throw new AssertionError("Not overhead dialogue text");
  }
 }
 public static void main(String[] args) throws Exception {
  zombie.core.random.RandStandard.INSTANCE.init();
  ZomboidFileSystem.instance.init();
  LuaManager.init();
  LuaManager.env.rawset("probeVehicle",new zombie.vehicles.BaseVehicle(null));
  var cell=new zombie.iso.IsoCell(300,300);
  cell.getVehicles().add(new zombie.vehicles.BaseVehicle(null));
  LuaManager.env.rawset("probeCell",cell);
  LuaManager.thread.call(LuaCompiler.loadstring("local v=probeCell:getVehicles():iterator():next(); assert(probeCell:getVehicles():contains(v))","native-loaded-vehicle-set",LuaManager.env),null);
  LuaManager.thread.debugOwnerThread=Thread.currentThread();
  zombie.SoundManager.instance=new zombie.DummySoundManager();
  zombie.characters.SurvivorDesc.HairCommonColors.add(new zombie.core.ImmutableColor(0.2f,0.1f,0.05f));
  zombie.core.skinnedmodel.population.HairStyles.init();
  zombie.core.skinnedmodel.population.BeardStyles.init();
  zombie.core.skinnedmodel.population.PopTemplateManager.instance.maleSkins.add("MaleBody01");
  zombie.core.skinnedmodel.population.PopTemplateManager.instance.femaleSkins.add("FemaleBody01");
  var cabinPart=new zombie.vehicles.VehiclePart(new zombie.vehicles.BaseVehicle(null));
  LuaManager.env.rawset("nativeDoor",new zombie.vehicles.VehicleDoor(cabinPart));
  LuaManager.env.rawset("nativeWindow",new zombie.vehicles.VehicleWindow(cabinPart));
  LuaManager.thread.call(LuaCompiler.loadstring("nativeDoor:setOpen(true); assert(nativeDoor:isOpen()); nativeDoor:setOpen(false); assert(not nativeDoor:isOpen()); nativeWindow:setOpen(true); assert(nativeWindow:isOpen()); nativeWindow:setOpenDelta(0.5); assert(nativeWindow:getOpenDelta()==0.5); assert(type(nativeWindow:isDestroyed())=='boolean')","native-cabin-api",LuaManager.env),null);
  var walkingPlayer=new HeadlessPlayer(cell);
  LuaManager.env.rawset("probePlayer",walkingPlayer);
  var entryTable=new se.krka.kahlua.j2se.J2SEPlatform().newTable();entryTable.rawset("maxTime",1.0);
  var entryMeta=new se.krka.kahlua.j2se.J2SEPlatform().newTable();entryMeta.rawset("Type","VCDEnterAction");entryTable.setMetatable(entryMeta);
  var entryAction=new zombie.characters.CharacterTimedActions.LuaTimedActionNew(entryTable,walkingPlayer);
  LuaManager.env.rawset("probeEntryAction",entryAction);
  LuaManager.thread.call(LuaCompiler.loadstring("probeEntryAction:setTime(35); probeEntryAction:setWaitForFinished(true); probeEntryAction:setUseProgressBar(true); probeEntryAction:setCurrentTime(35); assert(not probeEntryAction:finished()); probeEntryAction:forceComplete(); assert(probeEntryAction:isForceComplete())","native-entry-completion-gate",LuaManager.env),null);
  System.out.println("PASS native visible progress and explicit entry completion despite expired native timer");
  if(args.length>0) {
   var recorder=new RecordingChat(walkingPlayer);
   var field=zombie.characters.IsoGameCharacter.class.getDeclaredField("chatElement");field.setAccessible(true);field.set(walkingPlayer,recorder);
   int sounds=zombie.WorldSoundManager.instance.soundList.size();
   var notice=java.nio.file.Path.of(args[0]).getParent().getParent().getParent().resolve("client/VCD/Notice.lua");
   LuaManager.thread.call(LuaCompiler.loadstring(java.nio.file.Files.readString(notice),"native-silent-notice",LuaManager.env),null);
   LuaManager.thread.call(LuaCompiler.loadstring("assert(VCDNotice.show(probePlayer,'Lock the vehicle before exiting.')); assert(not VCDNotice.show(probePlayer,'Lock the vehicle before exiting.'))","native-overhead-text-call",LuaManager.env),null);
   if(recorder.count!=1 || !"Lock the vehicle before exiting.".equals(recorder.last))throw new AssertionError("Silent text not delivered once");
   if(zombie.WorldSoundManager.instance.soundList.size()!=sounds)throw new AssertionError("Notice emitted world noise");
   System.out.println("PASS native overhead text API with no speech calls or world-noise events");
  }
  LuaManager.thread.call(LuaCompiler.loadstring("local v=probePlayer:getDeferredMovement(Vector2.new()); assert(v and v:getX()==0 and v:getY()==0)","unresolved-animation-motion-api",LuaManager.env),null);
  String walkApi="probePlayer:setZ(0.6); probePlayer:setLlz(0.6); probePlayer:setbClimbing(true); probePlayer:setCollidable(false); probePlayer:setIgnoreContextKey(true); probePlayer:setbFalling(false); probePlayer:setFallTime(0); probePlayer:setLastFallSpeed(0); probePlayer:clearFallDamage(); assert(not probePlayer:shouldBeFalling()); assert(math.abs(probePlayer:getZ()-0.6)<0.0001); probePlayer:setZ(0); probePlayer:setbClimbing(false); probePlayer:setCollidable(true); probePlayer:setIgnoreContextKey(false); assert(not probePlayer:isClimbing() and probePlayer:isCollidable())";
  LuaManager.thread.call(LuaCompiler.loadstring(walkApi,"real-platform-player-api",LuaManager.env),null);
  if(args.length>0) {
   LuaManager.thread.call(LuaCompiler.loadstring(java.nio.file.Files.readString(java.nio.file.Path.of(args[0])),"on-foot-production",LuaManager.env),null);
   LuaManager.thread.call(LuaCompiler.loadstring("probePlayer:setVehicle(probeVehicle); probePlayer:checkActionGroup(); probePlayer:setIgnoreMovement(true); probePlayer:setBlockMovement(true); probePlayer:setVehicle(nil); assert(VCDOnFoot.reset(probePlayer)); assert(not probePlayer:getIgnoreMovement() and not probePlayer:isBlockMovement()); assert(probePlayer:getCurrentActionContextStateName()=='idle'); probePlayer:setNextX(12); probePlayer:setNextY(34); assert(probePlayer:getNextX()==12 and probePlayer:getNextY()==34)","actual-driving-to-onfoot-transition",LuaManager.env),null);
   var actualSet=walkingPlayer.getAdvancedAnimator().animSet;
   var expectedSet=zombie.core.skinnedmodel.advancedanimation.AnimationSet.GetAnimationSet("player",false);
   System.out.println("ANIM actual="+(actualSet==null?"null":actualSet.name)+" expected="+expectedSet.name+" character="+walkingPlayer.GetAnimSetName()+" state="+walkingPlayer.getCurrentActionContextStateName());
   if(actualSet!=expectedSet) throw new AssertionError("Vehicle animation set retained");
   System.out.println("PASS real driving-to-onfoot action/animation set reset and pending movement coordinates");
  }
  LuaManager.thread.call(LuaCompiler.loadstring("local vs=probeCell:getVehicles(); local it=vs:iterator(); local n=0; while it:hasNext() do local v=it:next(); assert(v:getModData()); n=n+1 end; assert(n==1)","set-probe",LuaManager.env),null);
  String code = "assert(Transform and Transform.new); local t=Transform.new(); t:setIdentity(); local v=t:getOrigin(); v:set(1,2,3); assert(v:x()==1 and v:y()==2 and v:z()==3); local p=Vector3f.new(2,3,4); t:transform(p); assert(p:x()==3 and p:y()==5 and p:z()==7); print('REAL LUA TRANSFORM API PASS')";
  var c=LuaCompiler.loadstring(code,"api-probe",LuaManager.env);
  LuaManager.thread.debugOwnerThread=Thread.currentThread();
  LuaManager.thread.call(c,null);
  String methods="getLocalPos,isRemovedFromWorld,getSquare,isExitBlocked,getPassengerPosition,getWorldPos,isHotwired,isKeysInIgnition,getKeyId,getSqlId,setPreviouslyMoved,setCurrentSquareFromPosition,getWorldTransform,setWorldTransform,setPhysicsActive,setAngles,getForwardVector,setX,setY,getPartById,getModData,repair,getDriver,getSquare,isRemovedFromWorld,enter,exit,isSeatInstalled,isSeatOccupied,setCharacterPosition,transmitCharacterPosition,playPassengerAnim,updateHasExtendOffsetForExitEnd,addPointConstraint,breakConstraint,getVehicleTowing,getVehicleTowedBy,getTowingPartner,attachmentExist,getTowingLocalPos,getTowedByLocalPos,getTowAttachmentSelf";
  for(String method:methods.split(",")) {
   LuaManager.thread.call(LuaCompiler.loadstring("assert(probeVehicle."+method+", 'missing "+method+"')","method-probe",LuaManager.env),null);
  }
  for(String method:new String[]{"setX","setY","setZ","setLastX","setLastY","setLastZ","setCurrent","setLast","clearVariable","nullifyAiming"}) {
   if(java.util.Arrays.stream(zombie.characters.IsoPlayer.class.getMethods()).noneMatch(m->m.getName().equals(method))) throw new AssertionError("Missing player API "+method);
  }
  LuaManager.thread.call(LuaCompiler.loadstring("getDebugOptions():setBoolean('Animation.Debug',false); assert(getDebugOptions():getBoolean('Animation.Debug')==false)","overlay-probe",LuaManager.env),null);
  LuaManager.thread.call(LuaCompiler.loadstring("assert(type(getTimestampMs())=='number'); assert(type(getCore():isDoingTextEntry())=='boolean'); assert(type(UIManager.isModalVisible())=='boolean'); probePlayer:setBlockMovement(true); assert(probePlayer:isBlockMovement()); probePlayer:setBlockMovement(false)","interaction-api",LuaManager.env),null);
  System.out.println("PASS: real IsoPlayer platform flags/height and restoration, interaction APIs, vehicle Set and transforms");
 }
}

