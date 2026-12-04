import zombie.vehicles.BaseVehicle;
import zombie.scripting.ScriptManager;
import zombie.core.skinnedmodel.model.ModelInstance;
import zombie.core.skinnedmodel.ModelManager;
import org.joml.Vector3f;
import org.joml.Matrix4f;
public class WinchRenderProbe {
 public static void main(String[] args)throws Exception {
  AssetProbe.main(args);
  var v=new BaseVehicle(null);var script=ScriptManager.instance.getVehicle("Base.VCD_Carrier");
  var f=BaseVehicle.class.getDeclaredField("script");f.setAccessible(true);f.set(v,script);v.jniTransform.setIdentity();
  v.getSprite().modelSlot=new ModelManager.ModelSlot(0,new ModelInstance(),null);
  v.getSprite().modelSlot.model.modelScript=ScriptManager.instance.getModelScript("VCD_Carrier");
  for(String id:new String[]{"VCDRamp","VCDWinchRig","VCDWinchCable"})for(var model:script.getPartById(id).models){
   var info=new BaseVehicle.ModelInfo();info.scriptModel=model;info.modelScript=ScriptManager.instance.getModelScript(model.file);info.wheelIndex=-1;v.models.add(info);
  }
  var update=BaseVehicle.class.getDeclaredMethod("updateTransform");update.setAccessible(true);
  var drum=v.models.stream().filter(m->m.scriptModel.id.equals("drum")).findFirst().get();
  var bed=v.models.stream().filter(m->m.scriptModel.id.equals("bed")).findFirst().get();
  Vector3f original=new Vector3f(drum.scriptModel.offset);float deck=.483501046f,front=.798459159f;
  for(int i=0;i<=100;i++)for(int turn:new int[]{0,40,180,300}){
   double p=i/100.0,slide=Math.min(1,p/.6),tilt=Math.max(0,Math.min(1,(p-.2)/.8));slide=3.8*slide*slide*(3-2*slide);tilt=tilt*tilt*(3-2*tilt);
   double pitch=Math.asin((.7+deck+.85)/6)*tilt;
   float by=(float)(deck+.85*tilt),bz=(float)(front-slide),angle=(float)-Math.toDegrees(pitch);
   bed.scriptModel.offset.set(0,by,bz);bed.scriptModel.rotate.set(angle,0,0);
   double y=original.y-deck,z=original.z-front;
   drum.scriptModel.offset.set(original.x,(float)(by+y*Math.cos(pitch)+z*Math.sin(pitch)),(float)(bz+z*Math.cos(pitch)-y*Math.sin(pitch)));
   drum.scriptModel.rotate.set(angle+turn,0,0);update.invoke(v);
   var relative=new Matrix4f(bed.renderTransform).invert().mul(drum.renderTransform);
   var center=relative.transformPosition(new Vector3f());
   var expected=new Vector3f(-original.x,original.y-deck,original.z-front);
   if(center.distance(expected)>.0001)throw new AssertionError("Winch detached from bed "+i+" "+center+" expected "+expected);
   var axis=relative.transformDirection(new Vector3f(1,0,0));if(Math.abs(axis.y)+Math.abs(axis.z)>.0001)throw new AssertionError("Spool axis tilts independently of bed");
  }
  System.out.println("PASS native winch spindle alignment: 404 bed/rotation poses");
  // Cable segments must point at the target, including off-centre and raised cars.
  var cable=v.models.stream().filter(m->m.scriptModel.id.equals("cable1")).findFirst().get();
  for(var delta:new Vector3f[]{new Vector3f(.3f,-1,-6),new Vector3f(-.3f,-.5f,-2),new Vector3f(0,0,-1)}){
   var start=new Vector3f(-.08f,1.4f,-3.3f);float forward=delta.z>=0?1:-1;float yaw=(float)Math.toDegrees(Math.atan2(delta.x,forward*Math.hypot(delta.y,delta.z))),pitch=(float)Math.toDegrees(Math.atan2(-delta.y*forward,Math.abs(delta.z)));
   cable.scriptModel.offset.set(start);cable.scriptModel.rotate.set(pitch,yaw,0);update.invoke(v);
   var relative=new Matrix4f(v.renderTransform).invert().mul(cable.renderTransform);
   var direction=relative.transformDirection(new Vector3f(0,0,1)).normalize();
   var expected=new Vector3f(-delta.x,delta.y,delta.z).normalize();
   if(direction.distance(expected)>.001)throw new AssertionError("Cable points away from target "+direction+" expected "+expected);
  }
  System.out.println("PASS native cable orientation toward 3 offset/raised targets");
 }
}

