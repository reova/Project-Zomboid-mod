import zombie.core.physics.Bullet;
import zombie.iso.*;
import java.util.Arrays;
public class GroundProbe {
 public static void main(String[] args) throws Exception {
  AssetProbe.main(args);
  IsoWorld.instance.currentCell=new IsoCell(300,300);
  Bullet.initWorld(0,0,2,2,0,0,0,0,13);
  byte floor=0;
  for(Object v:Class.forName("zombie.iso.IsoChunk$PhysicsShapes").getEnumConstants()) if(v.toString().equals("Floor")) floor=(byte)(((Enum<?>)v).ordinal()+1);
  if(floor==0) throw new AssertionError("Floor shape missing");
  for(int x=0;x<13;x++) for(int y=0;y<13;y++) {
   IsoChunk chunk=new IsoChunk(IsoWorld.instance.currentCell); chunk.wx=x; chunk.wy=y; chunk.minLevel=0; chunk.maxLevel=0;
   Bullet.beginUpdateChunk(chunk,0);
   for(int a=0;a<8;a++) for(int b=0;b<8;b++) Bullet.updateChunk(a,b,1,new byte[]{floor});
   Bullet.endUpdateChunk();
  }
  Bullet.addVehicle(100,60,60,0.8f,0,0,0,1,"Base.VCD_Carrier");
  Bullet.setVehicleMass(100,1660);
  Bullet.addVehicle(101,80,60,1.5f,0,0,0,1,"Base.SmallCar");
  Bullet.addVehicle(102,40,60,0.8f,0,0,0,1,"Base.VCD_Carrier");
  Bullet.setVehicleMass(102,3860);
  Bullet.addVehicle(103,20,60,0,0,0,0,1,"Base.VCD_Carrier");
  Bullet.setVehicleMass(103,1660);
  for(int v=100;v<=103;v++) for(int w=0;w<4;w++) {Bullet.setTireRemoved(v,w,false); Bullet.setTireInflation(v,w,1);}
  float[] pos=new float[256];
  for(int i=0;i<240;i++) Bullet.stepSimulation(1f/60,2,1f/60);
  Bullet.getOwnVehiclePhysics(100,pos);
  if(pos[2]<0.4f || Math.abs(pos[3])>0.1 || Math.abs(pos[5])>0.1) throw new AssertionError("Corrected carrier not supported/upright "+Arrays.toString(Arrays.copyOf(pos,7)));
  System.out.println("PASS supported corrected carrier: "+Arrays.toString(Arrays.copyOf(pos,3)));
  Bullet.getOwnVehiclePhysics(102,pos);
  if(Math.abs(pos[2]+0.075f)>0.01) throw new AssertionError("Old-mass reproduction did not match live failure");
  System.out.println("PASS reproduced old carrier belly height: "+pos[2]);
  Bullet.getOwnVehiclePhysics(103,pos);
  System.out.println("LOW-SPAWN corrected mass: "+Arrays.toString(Arrays.copyOf(pos,3)));
  Bullet.setVehicleStatic(103,false); Bullet.setVehicleActive(103,true);
  Bullet.teleportVehicle(103,20,60,0.8f,0,0,0,1);
  Bullet.setVehicleStatic(100,true);
  for(int i=0;i<120;i++) Bullet.stepSimulation(1f/60,2,1f/60);
  Bullet.setVehicleStatic(100,false); Bullet.setVehicleActive(100,true);
  for(int i=0;i<120;i++) Bullet.stepSimulation(1f/60,2,1f/60);
  Bullet.getOwnVehiclePhysics(100,pos);
  System.out.println("FREEZE-RELEASE "+Arrays.toString(Arrays.copyOf(pos,7)));
  Bullet.getOwnVehiclePhysics(103,pos);
  if(pos[2]<0.4f) throw new AssertionError("Low-spawn repair failed");
  System.out.println("PASS repaired low-spawn corrected mass: "+Arrays.toString(Arrays.copyOf(pos,3)));
  for(int i=0;i<120;i++) {
   for(int id=100;id<=102;id++) {Bullet.setVehicleActive(id,true); Bullet.controlVehicle(id,14000,0,0);}
   Bullet.stepSimulation(1f/60,2,1f/60);
  }
  Bullet.getOwnVehiclePhysics(100,pos);
  if(pos[1]<65 || pos[2]<0.4f) throw new AssertionError("Corrected carrier cannot drive "+Arrays.toString(Arrays.copyOf(pos,3)));
  System.out.println("PASS native driven corrected carrier: "+Arrays.toString(Arrays.copyOf(pos,3)));
  Bullet.getOwnVehiclePhysics(102,pos);
  if(Math.abs(pos[1]-60)>0.3f) throw new AssertionError("Old carrier unexpectedly moved");
  System.out.println("PASS old-mass control remains stuck under identical force");
  Bullet.controlVehicle(102,0,0,0); Bullet.setVehicleMass(102,1660);
  for(int i=0;i<120;i++) {Bullet.setVehicleActive(102,true);Bullet.stepSimulation(1f/60,2,1f/60);}
  Bullet.getOwnVehiclePhysics(102,pos);
  System.out.println("CORRECT-MASS-AFTER-SINK "+Arrays.toString(Arrays.copyOf(pos,3)));
  Bullet.teleportVehicle(102,40,60,0.8f,0,0,0,1);
  for(int i=0;i<120;i++) {Bullet.setVehicleActive(102,true);Bullet.stepSimulation(1f/60,2,1f/60);}
  Bullet.getOwnVehiclePhysics(102,pos);
  if(pos[2]<0.4f) throw new AssertionError("Repair of already sunken body failed");
  System.out.println("PASS repaired previously sunken body: "+Arrays.toString(Arrays.copyOf(pos,3)));
  for(int i=0;i<60;i++) {Bullet.setVehicleActive(102,true);Bullet.controlVehicle(102,14000,0,0);Bullet.stepSimulation(1f/60,2,1f/60);}
  Bullet.getOwnVehiclePhysics(102,pos);
  if(pos[1]<62 || pos[2]<0.4f) throw new AssertionError("Repaired body cannot drive");
  System.out.println("PASS previously sunken body drives after repair");
  // Reproduce steering/recentering, not just straight-line acceleration.
  Bullet.removeVehicle(100);
  Bullet.addVehicle(100,60,40,.8f,0,0,0,1,"Base.VCD_Carrier");
  Bullet.setVehicleMass(100,1660);
  for(int w=0;w<4;w++){Bullet.setTireRemoved(100,w,false);Bullet.setTireInflation(100,w,1);}
  Bullet.controlVehicle(100,0,150,0);
  for(int i=0;i<180;i++) Bullet.stepSimulation(1f/60,2,1f/60);
  double worstRoll=0;
  for(int i=0;i<480;i++) {
   float steer=(i/80)%2==0?.16f:-.16f;
   Bullet.setVehicleActive(100,true); Bullet.controlVehicle(100,1800,35,steer);
   Bullet.stepSimulation(1f/60,2,1f/60); Bullet.getOwnVehiclePhysics(100,pos);
   double roll=Math.asin(Math.max(-1,Math.min(1,2*(pos[3]*pos[4]+pos[5]*pos[6]))));
   worstRoll=Math.max(worstRoll,Math.abs(roll));
   if(!Float.isFinite(pos[2]) || pos[2]<.35 || Math.abs(roll)>.30) throw new AssertionError("Steering roll/contact failure "+Arrays.toString(Arrays.copyOf(pos,7)));
  }
  System.out.println("PASS native alternating steer / contact, max roll radians="+worstRoll);
  Bullet.removeVehicle(100);Bullet.removeVehicle(101);
  Bullet.addVehicle(100,60,40,.8f,0,0,0,1,"Base.VCD_Carrier");Bullet.setVehicleMass(100,1660);
  Bullet.addVehicle(101,60,37.89846f,1.4f,0,0,0,1,"Base.SmallCar");
  for(int id=100;id<=101;id++)for(int w=0;w<4;w++){Bullet.setTireRemoved(id,w,false);Bullet.setTireInflation(id,w,1);}
  for(int i=0;i<180;i++)Bullet.stepSimulation(1f/60,2,1f/60);
  float startZ=40;
  for(int i=0;i<180;i++){
   Bullet.getOwnVehiclePhysics(100,pos);
   var q=new org.joml.Quaternionf(pos[3],pos[4],pos[5],pos[6]);
   var offset=q.transform(new org.joml.Vector3f(0,.483501046f+.14f,-2.10154084f));
   Bullet.setVehicleStatic(101,false);Bullet.setVehicleActive(101,false);
   Bullet.teleportVehicle(101,pos[0]+offset.x,pos[1]+offset.z,pos[2]+offset.y,pos[3],pos[4],pos[5],pos[6]);
   Bullet.setVehicleActive(100,true);Bullet.controlVehicle(100,3500,0,0);
   Bullet.stepSimulation(1f/60,2,1f/60);
  }
  Bullet.getOwnVehiclePhysics(100,pos);
  if(pos[1]<startZ+3 || pos[2]<.4)throw new AssertionError("Stowed loaded carrier cannot drive "+Arrays.toString(Arrays.copyOf(pos,3)));
  System.out.println("PASS stowed carrier drives with a held cargo body, displacement="+(pos[1]-startZ));
  for(int id=100;id<=103;id++) Bullet.removeVehicle(id);
  Bullet.destroyWorld();
 }
}
