import java.nio.file.*;
import org.joml.Vector3f;
public class MaterialProbe {
 static int winding(GameMesh mesh){int positive=0,negative=0;
  for(int i=0;i<mesh.getNumFaces();i++){
   int[] f=mesh.getFace(i);Vector3f[] p=new Vector3f[3];for(int j=0;j<3;j++)p[j]=new Vector3f(mesh.getPositionX(f[j]),mesh.getPositionY(f[j]),mesh.getPositionZ(f[j]));
   var n=new Vector3f(p[1]).sub(p[0]).cross(new Vector3f(p[2]).sub(p[0]));if(n.lengthSquared()<1e-14)continue;
   var average=new Vector3f(mesh.getNormal(f[0])).add(mesh.getNormal(f[1])).add(mesh.getNormal(f[2]));
   if(n.dot(average)>0)positive++;else negative++;
  }
  System.out.println("WINDING positive="+positive+" negative="+negative);
  if(Math.min(positive,negative)>Math.max(2,(positive+negative)/1000))throw new AssertionError("Mixed triangle winding/normals");return positive>negative?1:-1;
 }
 public static void main(String[] args)throws Exception{
  AssetProbe.main(args);Path media=Path.of(args[0]);int expected=winding(GameMesh.load(media.resolve("models_X/VCD_Cable.x")));
  for(String name:new String[]{"VCD_CabinShade","VCD_WinchDrum","VCD_WinchStowed","VCD_WinchHook","VCD_Carrier","VCD_Flatbed","VCD_Wheel","VCD_WheelR","VCD_RearWheel","VCD_RearWheelR","VCD_DoorL","VCD_DoorR"}){
   System.out.println(name);if(winding(GameMesh.load(media.resolve("models_X/"+name+".x")))!=expected)throw new AssertionError("Mirrored winding "+name);
  }
  var image=javax.imageio.ImageIO.read(media.resolve("textures/Vehicles/VCD_SourceAtlasHD.png").toFile());
  var raw=javax.imageio.ImageIO.read(media.resolve("../../../../../source-assets/supplied-flatbed/game-export/VCD_BakedAlbedo.png").normalize().toFile());
  int rawWhite=0,shaded=0;
  int red=0,light=0,blue=0;for(int y=0;y<image.getHeight();y++)for(int x=0;x<image.getWidth();x++){
   int rgb=image.getRGB(x,y),r=(rgb>>16)&255,g=(rgb>>8)&255,b=rgb&255;
   int original=raw.getRGB(x,y),rr=(original>>16)&255,gg=(original>>8)&255,bb=original&255;
   if(rr>180 && Math.abs(rr-gg)<15 && Math.abs(rr-bb)<15)rawWhite++;
   if(r>rr || g>gg || b>bb || r<rr*.85-2 || g<gg*.85-2 || b<bb*.85-2)throw new AssertionError("Cavity bake changed base hue or exceeded intended strength");
   if(rr-r>4)shaded++;
   if(r>110 && r>g*1.6 && r>b*1.6)red++;
   if(r>180 && Math.abs(r-g)<15 && Math.abs(r-b)<15)light++;
   if(b>110 && b>r*1.8 && b>g*1.8)blue++;
  }
  if(image.getWidth()!=8192 || red<3000 || rawWhite<100000 || shaded<1000)throw new AssertionError("Missing baked white/red livery "+red+" "+light);
  System.out.println("PASS 8192 source livery plus bounded cavity shading: white="+light+" red="+red+" blue="+blue);
 }
}
