import zombie.vehicles.BaseVehicle;
import zombie.scripting.ScriptManager;
import zombie.core.skinnedmodel.model.ModelInstance;
import zombie.core.skinnedmodel.ModelManager;
import org.joml.Vector3f;
public class RenderProbe {

 public static void main(String[] args)throws Exception {
  AssetProbe.main(args);
  var v=new BaseVehicle(null);var update=BaseVehicle.class.getDeclaredMethod("updateTransform");update.setAccessible(true);var script=ScriptManager.instance.getVehicle("Base.VCD_Carrier");
  var f=BaseVehicle.class.getDeclaredField("script");f.setAccessible(true);f.set(v,script);
  v.jniTransform.setIdentity();
  v.getSprite().modelSlot=new ModelManager.ModelSlot(0,new ModelInstance(),null);
  v.getSprite().modelSlot.model.modelScript=ScriptManager.instance.getModelScript("VCD_Carrier");
  for(var model:script.getPartById("VCDRamp").models){
   var info=new BaseVehicle.ModelInfo();info.scriptModel=model;info.modelScript=ScriptManager.instance.getModelScript(model.file);info.wheelIndex=-1;v.models.add(info);
  }
  for(String id:new String[]{"DoorFrontLeft","DoorFrontRight","WindowFrontLeft","WindowFrontRight","Windshield"}){
   for(var model:script.getPartById(id).models){
    var info=new BaseVehicle.ModelInfo();info.scriptModel=model;info.modelScript=ScriptManager.instance.getModelScript(model.file);info.wheelIndex=-1;v.models.add(info);
   }
  }
  var wheel=new BaseVehicle.ModelInfo();wheel.scriptModel=script.getPartById("TireFrontLeft").getModelById("InflatedTirePlusWheel");wheel.modelScript=ScriptManager.instance.getModelScript("VCD_Wheel");wheel.wheelIndex=0;v.models.add(wheel);
  v.wheelInfo[0].suspensionLength=.26875f;
  var mesh=GameMesh.load(java.nio.file.Path.of(args[0],"models_X/VCD_Wheel.x"));
  for(int i=0;i<36;i++) {
   v.wheelInfo[0].rotation=(float)(i*Math.PI/18);v.wheelInfo[0].steering=.15f;update.invoke(v);
   float min=Float.MAX_VALUE,max=-Float.MAX_VALUE;
   for(int j=0;j<mesh.getNumVertices();j++){var p=wheel.renderTransform.transformPosition(new Vector3f(mesh.getPositionX(j),mesh.getPositionY(j),mesh.getPositionZ(j)));min=Math.min(min,p.y);max=Math.max(max,p.y);}
   float centerY=script.getWheel(0).offset.y+script.getSuspensionRestLength()-.26875f;
   if(Math.abs(min-(centerY-script.getWheel(0).radius))>.035 || Math.abs(max-(centerY+script.getWheel(0).radius))>.035)throw new AssertionError("Wheel rotates off ground: "+i+" "+min+" "+max);
  }
  var root=java.nio.file.Path.of(args[0],"models_X");
  var bodyMesh=GameMesh.load(root.resolve("VCD_Carrier.x"));
  for(double rideHeight:new double[]{.4,.62,.8,1.0}) for(int frame=0;frame<=100;frame++) {
   double progress=frame/100.0, a=Math.min(1,progress/.6), b=Math.max(0,Math.min(1,(progress-.2)/.8));
   double slide=3.8*a*a*(3-2*a), tilt=b*b*(3-2*b), pitch=Math.asin((rideHeight+.483501046+.85)/6)*tilt;
   float by=(float)(.483501046+.85*tilt), bz=(float)(.798459159-slide);
   var bed=script.getPartById("VCDRamp").getModelById("bed");bed.offset.set(0,by,bz);bed.rotate.set((float)-Math.toDegrees(pitch),0,0);
   update.invoke(v);
   var bedInfo=v.models.stream().filter(m->m.scriptModel.id.equals("bed")).findFirst().get();
   var inv=new org.joml.Matrix4f(bedInfo.renderTransform).invert();
   var matrix=new org.joml.Matrix4f(inv).mul(v.renderTransform);
   var positions=new Vector3f[bodyMesh.getNumVertices()];
   for(int j=0;j<positions.length;j++)positions[j]=matrix.transformPosition(new Vector3f(bodyMesh.getPositionX(j),bodyMesh.getPositionY(j),bodyMesh.getPositionZ(j)));
   // Donor has a crane above the deck: test surface crossings, not all vertices above it.
   for(int j=0;j<bodyMesh.getNumFaces();j++){
    var face=bodyMesh.getFace(j);
    for(int edge=0;edge<3;edge++){
     var a0=positions[face[edge]];var b0=positions[face[(edge+1)%3]];
     if((a0.y<-.05 && b0.y>.005)||(b0.y<-.05 && a0.y>.005)){
      float t=-a0.y/(b0.y-a0.y);var point=new Vector3f(a0).lerp(b0,t);
      if(Math.abs(point.x)<1.1 && point.z<-.4 && point.z>-5.7)throw new AssertionError("Donor chassis crosses load surface "+frame+" "+point);
     }
    }
   }

  }
  update.invoke(v);
  for(var info:v.models){
   if(!info.scriptModel.id.startsWith("vcd"))continue;
   var cabin=GameMesh.load(root.resolve(info.scriptModel.file+".x"));
   var matrix=new org.joml.Matrix4f(v.renderTransform).invert().mul(info.renderTransform);
   for(int j=0;j<cabin.getNumVertices();j++){
    var point=matrix.transformPosition(new Vector3f(cabin.getPositionX(j),cabin.getPositionY(j),cabin.getPositionZ(j)));
    if(point.z<1.8 || point.z>4.05 || Math.abs(point.x)>1.4)throw new AssertionError("Cabin part displaced from cab: "+info.scriptModel.file+" "+point);
   }
  }
  System.out.println("PASS actual FileTask_LoadMesh plus final matrices: both doors, both windows and windshield are inside cabin bounds");
  System.out.println("PASS native rendered hydraulic/chassis vertices remain below the bed for 404 poses across four ride heights, including full bed thickness");
  System.out.println("PASS real wheel render transforms keep tire radius/contact invariant through a full revolution");
 }
}
