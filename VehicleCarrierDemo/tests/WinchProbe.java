import zombie.core.physics.Bullet;
import zombie.iso.*;
public class WinchProbe {
 public static void main(String[] args)throws Exception{
  AssetProbe.main(args);IsoWorld.instance.currentCell=new IsoCell(300,300);
  Bullet.initWorld(0,0,2,2,0,0,0,0,13);
  Bullet.addVehicle(200,60,60,.7f,0,0,0,1,"Base.VCD_Carrier");
  Bullet.addVehicle(201,60,48,.14f,0,0,0,1,"Base.SmallCar");
  zombie.vehicles.VehicleManager.instance=new zombie.vehicles.VehicleManager();
  var a=new zombie.vehicles.BaseVehicle(null);var b=new zombie.vehicles.BaseVehicle(null);a.vehicleId=200;b.vehicleId=201;
  a.jniTransform.setIdentity();b.jniTransform.setIdentity();
  zombie.vehicles.VehicleManager.instance.registerVehicle(a);zombie.vehicles.VehicleManager.instance.registerVehicle(b);
  a.setVehicleTowing(b,"VCDWinchNative","trailerfront");b.setVehicleTowedBy(a,"VCDWinchNative","trailerfront");
  a.constraintChangedTime=0;b.constraintChangedTime=0;
  Bullet.setVehicleStatic(200,true);Bullet.setVehicleStatic(201,true);
  int rope=Bullet.addRopeConstraint(200,201,0,-.56f,-10.2f,0,0,1.8f,1.5f);
  if(rope<0)throw new AssertionError("Native rope not created");
  float[] readback=new float[256];
  for(int i=0;i<300;i++){
   float z=48+i*.018f,y=.14f+i*.002f;
   Bullet.setVehicleStatic(201,false);Bullet.setVehicleActive(201,false);
   Bullet.teleportVehicle(201,60,z,y,0,0,0,1);
   Bullet.setVehicleStatic(201,true);Bullet.setVehicleActive(201,false);
   if(i%30==0){Bullet.removeConstraint(rope);rope=Bullet.addRopeConstraint(200,201,0,y-.7f,z+1.8f-60,0,0,1.8f,1.5f);a.constraintTowing=rope;b.constraintTowing=rope;Bullet.setVehicleStatic(200,true);Bullet.setVehicleStatic(201,true);Bullet.setVehicleActive(200,false);Bullet.setVehicleActive(201,false);}
   Bullet.stepSimulation(1f/60,2,1f/60);Bullet.getOwnVehiclePhysics(201,readback);
   if(a.getVehicleTowing()!=b || b.getVehicleTowedBy()!=a)throw new AssertionError("Native rope spontaneously detached");
   if(Math.abs(readback[1]-z)>.01 || Math.abs(readback[2]-y)>.01)throw new AssertionError("Native rope fights controlled winch pose at "+i+" expected "+z+","+y+" actual "+java.util.Arrays.toString(java.util.Arrays.copyOf(readback,3)));
  }
  Bullet.removeConstraint(rope);Bullet.setVehicleStatic(201,false);Bullet.setVehicleActive(201,true);
  Bullet.removeVehicle(201);Bullet.removeVehicle(200);Bullet.destroyWorld();
  System.out.println("PASS native stock rope constraint stays linked during 300 controlled winch moves without snapping");
 }
}
