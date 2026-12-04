import java.nio.file.*;
import zombie.scripting.*;
import zombie.scripting.objects.VehicleScript;
import zombie.core.skinnedmodel.model.jassimp.JAssImpImporter;
import jassimp.*;
public class AssetProbe {
 public static void main(String[] args) throws Exception {
  zombie.core.random.RandStandard.INSTANCE.init();
  zombie.debug.DebugLog.getInstance().setStdOut(System.out);
  zombie.debug.DebugLog.getInstance().setStdErr(System.err);
  zombie.debug.DebugLog.getInstance().init();
  zombie.debug.DebugLog.setLogEnabled(zombie.debug.DebugType.Script,true);
  zombie.ZomboidFileSystem.instance.init();
  zombie.Lua.LuaManager.init();
  zombie.core.physics.Bullet.init();
  var sm=ScriptManager.instance;
  sm.Reset();
  var modField=ScriptManager.class.getDeclaredField("currentLoadFileMod");
  modField.setAccessible(true); modField.set(null,"pz-vanilla");
  // Register vanilla templates before resolving the demo vehicle. No vanilla assets are distributed.
  try(var files=Files.walk(Path.of("media/scripts/generated/vehicles"))) {
   for(var p:files.filter(p->p.toString().endsWith(".txt")).sorted().toList()) {
    String txt=Files.readString(p);
    if(txt.contains("template vehicle")) { sm.LoadFile(ScriptLoadMode.Init,p.toAbsolutePath().toString(),false); }
   }
  }
  Path media=Path.of(args[0]);
  sm.LoadFile(ScriptLoadMode.Init,media.resolve("scripts/VCD_Carrier.txt").toString(),false);
  sm.LoadFile(ScriptLoadMode.Init,Path.of("media/scripts/generated/vehicles/vehicle_car_small.txt").toAbsolutePath().toString(),false);
  for(var module:sm.moduleList) module.vehicleTemplates.LoadScripts(ScriptLoadMode.Init);
  for(var module:sm.moduleList) module.models.LoadScripts(ScriptLoadMode.Init);
  for(var module:sm.moduleList) module.items.LoadScripts(ScriptLoadMode.Init);
  for(String id:new String[]{"VCDSeat","VCDToolbox","VCDDeckAssembly","VCDWinchAssembly"})if(sm.getItem("Base."+id)==null || sm.getItem("Base."+id).getActualWeight()<=0)throw new AssertionError("Invalid commercial component "+id);
  for(var module:sm.moduleList) module.vehicles.LoadScripts(ScriptLoadMode.Init);
  VehicleScript v=sm.getVehicle("Base.VCD_Carrier");
  System.out.println("MODULES: "+sm.moduleMap.keySet()+" loadErrors="+sm.hasLoadErrors());
  System.out.println("SCRIPT: "+v+" wheels="+(v==null?0:v.getWheelCount())+" passengers="+(v==null?0:v.getPassengerCount())+" engine="+(v==null?null:v.getPartById("Engine"))+" ramp="+(v==null?null:v.getPartById("VCDRamp")));
  if(v==null || v.getWheelCount()!=4 || v.getPassengerCount()!=2 || v.getPartById("Engine")==null || v.getPartById("VCDRamp")==null) throw new AssertionError("Incomplete vehicle script");
  System.out.println("PASS: vehicle script, four wheels, two passengers, engine, ramp; parts="+v.getPartCount());
  if(v.getPartById("VCDRamp").getModelById("bed")==null) throw new AssertionError("Rigid rollback bed missing");
  zombie.Lua.LuaManager.thread.debugOwnerThread=Thread.currentThread();
  zombie.Lua.LuaManager.env.rawset("probeRampPart",v.getPartById("VCDRamp"));
  var rampLua=se.krka.kahlua.luaj.compiler.LuaCompiler.loadstring(Files.readString(media.resolve("lua/shared/VCD/RampMotion.lua")),"ramp-model-probe",zombie.Lua.LuaManager.env);
  zombie.Lua.LuaManager.thread.call(rampLua,null);
  String poseCheck="local p=VCDRampMotion.pose(0.75,1.5); local m=probeRampPart:getModelById('bed'); m:getOffset():set(0,p.y,p.z); m:getRotate():set(p.angle,0,0); assert(math.abs(m:getOffset():y()-p.y)<0.00001); assert(math.abs(m:getRotate():x()-p.angle)<0.0001)";
  zombie.Lua.LuaManager.thread.call(se.krka.kahlua.luaj.compiler.LuaCompiler.loadstring(poseCheck,"real-ramp-transform-api",zombie.Lua.LuaManager.env),null);
  System.out.println("PASS: real Lua vehicle model offset/rotation updates for rollback bed");
  var seatedVehicle=new zombie.vehicles.BaseVehicle(null);
  var scriptField=zombie.vehicles.BaseVehicle.class.getDeclaredField("script");
  scriptField.setAccessible(true); scriptField.set(seatedVehicle,v);
  if(seatedVehicle.getPassengerAnim(0,"openDoor")==null) throw new AssertionError("Carrier outside door animation missing");
  if(seatedVehicle.getPassengerAnim(0,"enter")==null) throw new AssertionError("Carrier passenger enter animation missing");
  if(seatedVehicle.getPassengerAnim(0,"exit")==null) throw new AssertionError("Carrier passenger exit animation missing");
  if(v.getPassenger(0).showPassenger || v.getPassenger(1).showPassenger) throw new AssertionError("Opaque cosmetic glass must hide cab occupants");
  for(String part:new String[]{"DoorFrontLeft","DoorFrontRight"}) if(v.getPartById(part).getModelById("vcdDoor")==null) throw new AssertionError("Door mesh missing");
  for(String part:new String[]{"WindowFrontLeft","WindowFrontRight"}) if(v.getPartById(part).getModelById("vcdWindow")==null) throw new AssertionError("Window mesh missing");
  var cargoVehicle=new zombie.vehicles.BaseVehicle(null);
  scriptField.set(cargoVehicle,sm.getVehicle("Base.SmallCar"));
  zombie.Lua.LuaManager.env.rawset("profileVehicle",cargoVehicle);
  zombie.Lua.LuaManager.env.rawset("nativeWheelRadius",(double)cargoVehicle.getScript().getWheel(0).radius);
  zombie.Lua.LuaManager.env.rawset("nativeWheelY",(double)(cargoVehicle.getScript().getWheel(0).offset.y+cargoVehicle.getScript().getModel().offset.y));
  zombie.Lua.LuaManager.thread.call(se.krka.kahlua.luaj.compiler.LuaCompiler.loadstring(Files.readString(media.resolve("lua/shared/VCD/WheelRadii.lua")),"wheel-radii",zombie.Lua.LuaManager.env),null);
  zombie.Lua.LuaManager.thread.call(se.krka.kahlua.luaj.compiler.LuaCompiler.loadstring(Files.readString(media.resolve("lua/shared/VCD/Cargo.lua")),"cargo-profile",zombie.Lua.LuaManager.env),null);
  zombie.Lua.LuaManager.thread.call(se.krka.kahlua.luaj.compiler.LuaCompiler.loadstring("local p=VCDCargo.profile(profileVehicle); assert(p and p.width>1 and p.wheelbase>1); assert(#p.wheels>=4, 'missing wheel radii from source script'); assert(math.abs(p.wheels[1].radius-nativeWheelRadius)<.00001,'wheel scaling'); assert(math.abs(p.wheels[1].y-nativeWheelY)<.00001,'wheel model offset'); print('PASS real cargo script dimensions and wheelbase',p.width,p.length,p.wheelbase)","cargo-profile-native",zombie.Lua.LuaManager.env),null);
  zombie.Lua.LuaManager.env.rawset("nativeAnchorVehicle",seatedVehicle);
  zombie.Lua.LuaManager.thread.call(se.krka.kahlua.luaj.compiler.LuaCompiler.loadstring("local a=nativeAnchorVehicle:getScript():getAttachmentById('VCDWinchNative'); assert(a); local v=a:getOffset(); local x,y,z=v:x(),v:y(),v:z(); v:set(1,2,3); assert(v:z()==3); v:set(x,y,z)","native-winch-anchor-api",zombie.Lua.LuaManager.env),null);
  seatedVehicle.setZ(0);
  seatedVehicle.jniTransform.setIdentity();
  seatedVehicle.jniTransform.origin.set(1200,0.7f,1300);
  for(int deg=0;deg<360;deg+=45) {
   seatedVehicle.jniTransform.setRotation(new org.joml.Quaternionf().rotationY((float)Math.toRadians(deg)));
   var localSeat=v.getPassenger(0).getPositionById("inside");
   var world=seatedVehicle.getPassengerPositionWorldPos(localSeat,new org.joml.Vector3f());
   if(!Float.isFinite(world.x) || !Float.isFinite(world.y) || world.z!=0 || Math.abs(world.x-1200)>4 || Math.abs(world.y-1300)>4) throw new AssertionError("Cabin seat floor/position "+world);
  }
  System.out.println("PASS: real cabin passenger world position, 8 headings, finite nearby coordinates on floor 0");
  if(v.getPassenger(0).getPositionById("inside").offset.x<=0 || v.getPassenger(0).getPositionById("outside").offset.x<=0)throw new AssertionError("Driver must be on native left +X");
  if(v.getPassenger(1).getPositionById("inside").offset.x>=0)throw new AssertionError("Passenger must be on right -X");
  if(v.getPartById("DoorFrontLeft").getModelById("vcdDoor").offset.x<=0 || v.getPartById("WindowFrontLeft").getModelById("vcdWindow").offset.x<=0)throw new AssertionError("Left driver door/window mapped to wrong mesh");
  System.out.println("PASS native left-hand driver, boarding door and window mapping");
  if(!"Base.VCD_Carrier".equals(v.getCarMechanicsOverlay()))throw new AssertionError("Mechanics overlay not assigned");
  if(!v.getPartById("SeatFrontLeft").itemType.contains("Base.VCDSeat"))throw new AssertionError("Commercial seat item changed by suffix expansion");
  if(!v.getPartById("VCDRamp").category.equals("bodywork"))throw new AssertionError("Hydraulic deck hidden from mechanics");
  System.out.println("PASS commercial seat, hydraulic deck and mechanics overlay script bindings");
  var toolboxArea=v.getAreaById("VCDToolbox");
  if(toolboxArea==null || toolboxArea.w<3.9 || !v.getPartById("TruckBedOpen").area.equals("VCDToolbox"))throw new AssertionError("Toolbox still uses rear pickup-bed access");
  System.out.println("PASS toolbox uses registered wide side access area");
  if(zombie.core.Core.getInstance().getMaxTextureSizeFromFlags(4)<8192)throw new AssertionError("HD preload flags unexpectedly impose model cap");
  System.out.println("PASS ordinary texture preload flags bypass model-specific resize without changing settings");
  JAssImpImporter.Init();
  var detailedBed=GameMesh.load(media.resolve("models_X/VCD_Flatbed.x"));
  if(detailedBed.getNumFaces()<6000 || detailedBed.getNumFaces()>6500)throw new AssertionError("Deck detail budget changed");
  int raised=0;
  for(int i=0;i<detailedBed.getNumVertices();i++){
   float x=detailedBed.getPositionX(i),y=detailedBed.getPositionY(i),z=detailedBed.getPositionZ(i);
   if(Math.abs(Math.abs(x)-.57f)<.22f && z<-.25f && z>-5.75f && y>0 && y<.025f){
    if(y>.012f)throw new AssertionError("Raised tread reaches wheel support clearance");
    raised++;
   }
  }
  if(raised<100)throw new AssertionError("Raised tread missing from native mesh");
  System.out.println("PASS native raised deck details stay below wheel support clearance, samples="+raised);


  for(String name:new String[]{"VCD_CabinShade","VCD_WinchDrum","VCD_WinchStowed","VCD_WinchHook","VCD_Carrier","VCD_Flatbed","VCD_Wheel","VCD_DoorL","VCD_DoorR","VCD_WindowL","VCD_WindowR","VCD_Windshield","VCD_WheelR","VCD_RearWheel","VCD_RearWheelR","VCD_Cable"}) {
   AiScene scene=Jassimp.importFile(media.resolve("models_X/"+name+".x").toString());
   if(scene.getMeshes().isEmpty()) throw new AssertionError("Empty mesh");
   for(AiMesh mesh:scene.getMeshes()) if(!mesh.hasNormals() || !mesh.hasTexCoords(0) || mesh.getNumFaces()==0) throw new AssertionError("Incomplete mesh");
   System.out.println("PASS: native Assimp import "+name+" vertices="+scene.getMeshes().get(0).getNumVertices());
  }
  if(args.length>1 && args[1].equals("--physics")) {
   zombie.iso.IsoWorld.instance.currentCell=new zombie.iso.IsoCell(300,300);
   zombie.core.physics.Bullet.initWorld(0,0,2,2,0,0,0,0,13);
   zombie.core.physics.Bullet.addVehicle(100,60,60,0.7f,0,0,0,1,"Base.VCD_Carrier");
   zombie.core.physics.Bullet.addVehicle(101,60,49,0.6f,0,0,0,1,"Base.SmallCar");
   zombie.core.physics.Bullet.setVehicleStatic(100,true);
   zombie.core.physics.Bullet.setVehicleStatic(101,false);
   zombie.core.physics.Bullet.setVehicleActive(101,false);
   float[] body=new float[256];
   for(int i=0;i<600;i++) {
    float t=1-i/599f;
    double a=Math.max(0,Math.min(1,t/.60)), b=Math.max(0,Math.min(1,(t-.20)/.80));
    double slide=a*a*(3-2*a)*3.8, tilt=b*b*(3-2*b), pitch=Math.asin((0.483501046+.7+.85)/6)*tilt;
    float z=(float)(60+0.798459159-slide-2.9*Math.cos(pitch)-.14*Math.sin(pitch));
    float y=(float)(0.483501046+.7+.85*tilt-2.9*Math.sin(pitch)+.14*Math.cos(pitch));
    float qx=(float)-Math.sin(pitch/2), qw=(float)Math.cos(pitch/2);
    zombie.core.physics.Bullet.teleportVehicle(101,60,z,y,qx,0,0,qw);
    zombie.core.physics.Bullet.setVehicleActive(101,false);
    zombie.core.physics.Bullet.stepSimulation(1f/60,2,1f/60);
    if(zombie.core.physics.Bullet.getOwnVehiclePhysics(101,body)!=0 || Math.abs(body[0]-60)>0.01 || Math.abs(body[1]-z)>0.01 || Math.abs(body[2]-y)>0.01 || Math.abs(body[3]-qx)>0.001 || Math.abs(body[6]-qw)>0.001) throw new AssertionError("Native pose mismatch frame "+i+" "+java.util.Arrays.toString(java.util.Arrays.copyOf(body,3)));
   }
   if(zombie.core.physics.Bullet.getVehicleCount()!=2) throw new AssertionError("Native body count");
   int result=zombie.core.physics.Bullet.getOwnVehiclePhysics(101,body);
   System.out.println("NATIVE READBACK: result="+result+" "+java.util.Arrays.toString(java.util.Arrays.copyOf(body,10)));
   zombie.core.physics.Bullet.setVehicleStatic(101,false);
   zombie.core.physics.Bullet.setVehicleActive(101,true);
   zombie.core.physics.Bullet.teleportVehicle(101,60,55,1.5f,0,0,0,1);
   zombie.core.physics.Bullet.stepSimulation(1f/60,2,1f/60);
   zombie.core.physics.Bullet.getOwnVehiclePhysics(101,body);
   if(Math.abs(body[1]-55)>0.01 || Math.abs(body[2]-1.5f)>0.01) throw new AssertionError("Release teleport");
   zombie.core.physics.Bullet.setVehicleStatic(101,false);
   zombie.core.physics.Bullet.removeVehicle(101);
   zombie.core.physics.Bullet.removeVehicle(100);
   zombie.core.physics.Bullet.destroyWorld();
   System.out.println("PASS: real PZBullet world, two vehicles, 600 loaded rollback position/quaternion readbacks (<1cm error), release and cleanup (no terrain/rendering)");
  }
 }
}
