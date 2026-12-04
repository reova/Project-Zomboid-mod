import zombie.scripting.ScriptManager;
public class WheelProbe {
 public static void main(String[] args) throws Exception {
  AssetProbe.main(args);
  var s=ScriptManager.instance.getVehicle("Base.VCD_Carrier");
  for(int i=0;i<s.getWheelCount();i++) {
   var w=s.getWheel(i);
   var p=s.getPartById("Tire"+w.id);
   System.out.println("WHEEL "+i+" "+w.id+" offset="+w.offset+" radius="+w.radius+" front="+w.front+" part="+p.wheel+" models="+p.getModelCount()+" items="+p.itemType);
  }
 }
}
