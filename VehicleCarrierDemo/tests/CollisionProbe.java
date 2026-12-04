import zombie.vehicles.BaseVehicle;
import zombie.scripting.ScriptManager;
public class CollisionProbe {
 public static void main(String[] args) throws Exception {
  AssetProbe.main(args);
  var s=ScriptManager.instance.getVehicle("Base.VCD_Carrier");
  double front=s.getCenterOfMassOffset().z+s.getExtents().z/2;
  double rear=s.getCenterOfMassOffset().z-s.getExtents().z/2;
  if(Math.abs(front-3.86256)>.03 || Math.abs(rear+5.31216)>.03)throw new AssertionError("Collision exceeds body bounds: "+front+", "+rear);
  double physicalFront=s.getCenterOfMassOffset().z+s.getPhysicsChassisShape().z/2;
  if(Math.abs(physicalFront-front)>.001)throw new AssertionError("Bullet and walking front disagree");
  var v=new BaseVehicle(null);
  var f=BaseVehicle.class.getDeclaredField("script");f.setAccessible(true);f.set(v,s);
  v.jniTransform.setIdentity();v.jniTransform.origin.set(40,.665f,40);v.setX(40);v.setY(40);
  var poly=v.getPoly();
  double maxY=Math.max(Math.max(poly.y1,poly.y2),Math.max(poly.y3,poly.y4))-40;
  double minY=Math.min(Math.min(poly.y1,poly.y2),Math.min(poly.y3,poly.y4))-40;
  if(Math.abs(maxY-front)>.001 || Math.abs(minY-rear)>.001)throw new AssertionError("Native path polygon misaligned "+maxY+", "+minY);
  System.out.println("PASS native path/Bullet collision aligns with body front and rear within 3 cm: "+front+", "+rear);
 }
}
