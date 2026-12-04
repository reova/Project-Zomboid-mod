import zombie.vehicles.BaseVehicle;
import zombie.core.physics.CarController;
public class DrivingProbe {
 public static void main(String[] args) throws Exception {
  AssetProbe.main(args);
  var script=zombie.scripting.ScriptManager.instance.getVehicle("Base.VCD_Carrier");
  if(script.maxSpeed!=60 || script.maxSpeedReverse!=18 || script.getEngineForce()!=4450)throw new AssertionError("Driving script settings");
  var v=new BaseVehicle(null);v.setScript("Base.VCD_Carrier");v.setEngineFeature(73,110,4450);
  zombie.iso.IsoWorld.instance.currentCell=new zombie.iso.IsoCell(300,300); zombie.core.physics.Bullet.initWorld(0,0,2,2,0,0,0,0,13); var c=new CarController(v);
  var reverse=CarController.class.getDeclaredMethod("control_Reverse",float.class);reverse.setAccessible(true);
  v.setEngineSpeed(1000);reverse.invoke(c,-5f);
  if(c.engineForce>=0)throw new AssertionError("No reverse drive below limit");
  v.setEngineSpeed(1000);reverse.invoke(c,-13f);
  if(c.engineForce!=0)throw new AssertionError("Reverse throttle not cut above 12 km/h");
  if(v.getEngineQuality()!=73)throw new AssertionError("Quality changed");
  System.out.println("PASS heavy driving script; native reverse drives at 5 km/h and cuts throttle above 12 km/h");
 }
}


