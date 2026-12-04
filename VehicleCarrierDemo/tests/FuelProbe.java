import zombie.vehicles.*;import zombie.scripting.ScriptManager;import org.joml.*;import se.krka.kahlua.luaj.compiler.LuaCompiler;
public class FuelProbe {
 public static void main(String[] args)throws Exception {
  AssetProbe.main(args);
  var cell=new zombie.iso.IsoCell(300,300);zombie.iso.IsoWorld.instance.currentCell=cell;
  var script=ScriptManager.instance.getVehicle("Base.VCD_Carrier");var area=script.getAreaById("GasTank");
  var v=new BaseVehicle(cell);v.setScript("Base.VCD_Carrier");
  var part=new VehiclePart(v);part.setScriptPart(script.getPartById("GasTank"));part.setContainerCapacity(90);part.setContainerContentAmount(12);
  zombie.SoundManager.instance=new zombie.DummySoundManager();
  zombie.characters.SurvivorDesc.HairCommonColors.add(new zombie.core.ImmutableColor(.2f,.1f,.05f));
  zombie.core.skinnedmodel.population.HairStyles.init();zombie.core.skinnedmodel.population.BeardStyles.init();
  zombie.core.skinnedmodel.population.PopTemplateManager.instance.maleSkins.add("MaleBody01");zombie.core.skinnedmodel.population.PopTemplateManager.instance.femaleSkins.add("FemaleBody01");
  var player=new ApiProbe.HeadlessPlayer(cell);
  zombie.Lua.LuaManager.env.rawset("fuelVehicle",v);zombie.Lua.LuaManager.env.rawset("fuelPart",part);zombie.Lua.LuaManager.env.rawset("fuelPlayer",player);
  zombie.Lua.LuaManager.env.rawset("fuelHeadingCount",0.0);
  var point=new zombie.iso.Vector2();
  var center=script.getCenterOfMassOffset();var size=script.getExtents();
  if(area.x-area.w/2<center.x+size.x/2)throw new AssertionError("Fuel access extends inside chassis");
  for(int heading=0;heading<8;heading++){
   v.jniTransform.setIdentity();v.jniTransform.origin.set(50,.665f,50);v.jniTransform.setRotation(new Quaternionf().rotationY((float)(heading*java.lang.Math.PI/4)));
   v.setX(50);v.setY(50);
   v.areaPositionWorld4PlayerInteract(area,point);player.setX(point.x);player.setY(point.y);player.setZ(0);
   if(!v.isInArea("GasTank",player))throw new AssertionError("Reached fuel access point rejected at heading "+heading);
  }
  // The inherited pickup area required standing inside the new truck's hull.
  float originalX=area.x,originalY=area.y,originalW=area.w,originalH=area.h;
  area.x=.6703f;area.y=-.5879f;area.w=.4725f;area.h=.4725f;
  v.jniTransform.setIdentity();v.jniTransform.origin.set(50,.665f,50);v.setX(50);v.setY(50);
  player.setX(51.65f);player.setY(49.4121f);
  if(v.isInArea("GasTank",player))throw new AssertionError("Old inaccessible area no longer reproduces refuel failure");
  area.x=originalX;area.y=originalY;area.w=originalW;area.h=originalH;
  v.areaPositionWorld4PlayerInteract(area,point);player.setX(point.x);player.setY(point.y);
  String code="require=function()end; ISBaseTimedAction={derive=function()return {}end}; dofile=nil; Vehicles={JerryCanLitres=10}; local pump={fuel=100,getPipedFuelAmount=function(self)return self.fuel end,setPipedFuelAmount=function(self,n)self.fuel=n end}; fuelAction={vehicle=fuelVehicle,part=fuelPart,character=fuelPlayer,fuelStation=pump}; fuelPump=pump";
  zombie.Lua.LuaManager.thread.debugOwnerThread=Thread.currentThread();
  zombie.Lua.LuaManager.thread.call(LuaCompiler.loadstring(code,"native-refuel-fixture",zombie.Lua.LuaManager.env),null);
  String source=java.nio.file.Files.readString(java.nio.file.Path.of("media/lua/shared/Vehicles/TimedActions/ISRefuelFromGasPump.lua"));
  zombie.Lua.LuaManager.thread.call(LuaCompiler.loadstring(source,"stock-gas-pump-action",zombie.Lua.LuaManager.env),null);
  zombie.Lua.LuaManager.thread.call(LuaCompiler.loadstring("assert(ISRefuelFromGasPump.isValid(fuelAction)); local duration=ISRefuelFromGasPump.getDuration(fuelAction); assert(duration>0 and fuelAction.tankTarget==90); fuelAction.getJobDelta=function()return 1 end; ISRefuelFromGasPump.update(fuelAction); assert(fuelPump.fuel==38); assert(ISRefuelFromGasPump.complete(fuelAction)); assert(fuelPart:getContainerContentAmount()==90)","native-fuel-transfer",zombie.Lua.LuaManager.env),null);
  System.out.println("PASS native fuel access outside chassis, 8 headings, reproduced old area rejection and stock pump action fills tank 12 -> 90 L");
 }
}
