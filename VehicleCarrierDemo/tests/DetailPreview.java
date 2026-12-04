import java.nio.*;import java.nio.file.*;import java.util.*;import javax.imageio.ImageIO;import java.awt.image.BufferedImage;
import org.lwjgl.glfw.GLFW;import org.lwjgl.opengl.GL;import static org.lwjgl.opengl.GL33.*;import org.joml.Matrix4f;import org.joml.Vector3f;
import zombie.vehicles.BaseVehicle;import zombie.scripting.ScriptManager;import zombie.core.skinnedmodel.ModelManager;import zombie.core.skinnedmodel.model.ModelInstance;
public class DetailPreview {
 record Part(String shader,GameMesh mesh,Matrix4f matrix,int texture){}
 static int stage(int type,String source){int s=glCreateShader(type);glShaderSource(s,source);glCompileShader(s);if(glGetShaderi(s,GL_COMPILE_STATUS)==0)throw new AssertionError(glGetShaderInfoLog(s));return s;}
 static int program(Path shaders,String name)throws Exception{int p=glCreateProgram();glAttachShader(p,stage(GL_VERTEX_SHADER,Files.readString(shaders.resolve(name+"_static.vert"))));glAttachShader(p,stage(GL_FRAGMENT_SHADER,Files.readString(shaders.resolve(name+".frag"))));glLinkProgram(p);if(glGetProgrami(p,GL_LINK_STATUS)==0)throw new AssertionError(glGetProgramInfoLog(p));return p;}
 static int texture(Path path)throws Exception{
  var img=ImageIO.read(path.toFile());int[] pixels=img.getRGB(0,0,img.getWidth(),img.getHeight(),null,0,img.getWidth());
  for(int i=0;i<pixels.length;i++){int c=pixels[i];pixels[i]=(c&0xff00ff00)|((c>>16)&255)|((c&255)<<16);}
  int id=glGenTextures();glBindTexture(GL_TEXTURE_2D,id);glTexImage2D(GL_TEXTURE_2D,0,GL_RGBA8,img.getWidth(),img.getHeight(),0,GL_RGBA,GL_UNSIGNED_BYTE,pixels);glGenerateMipmap(GL_TEXTURE_2D);glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_MIN_FILTER,GL_LINEAR_MIPMAP_LINEAR);glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_MAG_FILTER,GL_LINEAR);return id;
 }
 static void matrix(int p,String name,Matrix4f m){glUniformMatrix4fv(glGetUniformLocation(p,name),false,m.get(new float[16]));}
 static void draw(Part part,int p,Matrix4f projection){
  glUseProgram(p);matrix(p,"transform",part.matrix);matrix(p,"ModelViewProjection",projection);
  glUniform3f(glGetUniformLocation(p,"AmbientColour"),.63f,.66f,.70f);glUniform3f(glGetUniformLocation(p,"TintColour"),1,1,1);
  glUniform1f(glGetUniformLocation(p,"Alpha"),1);glUniform4f(glGetUniformLocation(p,"TexturePainColor"),0,0,0,1);
  glUniform3f(glGetUniformLocation(p,"Light0Direction"),.45f,.85f,.30f);glUniform3f(glGetUniformLocation(p,"Light0Colour"),.22f,.22f,.21f);
  glUniform1i(glGetUniformLocation(p,"TextureRust"),1);glUniform1f(glGetUniformLocation(p,"TextureRustA"),0);
  glActiveTexture(GL_TEXTURE0);glBindTexture(GL_TEXTURE_2D,part.texture);
  var mesh=part.mesh;float[] data=new float[mesh.getNumFaces()*3*8];int k=0;
  for(int i=0;i<mesh.getNumFaces();i++)for(int j:mesh.getFace(i)){
   data[k++]=mesh.getPositionX(j);data[k++]=mesh.getPositionY(j);data[k++]=mesh.getPositionZ(j);var n=mesh.getNormal(j);
   data[k++]=n.x;data[k++]=n.y;data[k++]=n.z;data[k++]=mesh.getU(j);data[k++]=mesh.getV(j);
  }
  int vao=glGenVertexArrays(),vbo=glGenBuffers();glBindVertexArray(vao);glBindBuffer(GL_ARRAY_BUFFER,vbo);glBufferData(GL_ARRAY_BUFFER,data,GL_STATIC_DRAW);
  for(int i=0;i<3;i++){glEnableVertexAttribArray(i);glVertexAttribPointer(i,i==2?2:3,GL_FLOAT,false,32,i==0?0:i==1?12:24);}
  glDrawArrays(GL_TRIANGLES,0,data.length/8);glDeleteBuffers(vbo);glDeleteVertexArrays(vao);
 }
 public static void main(String[] args)throws Exception{
  AssetProbe.main(new String[]{args[0]});Path media=Path.of(args[0]),assets=Path.of(args[1]),output=Path.of(args[2]);Files.createDirectories(output);
  if(!GLFW.glfwInit())throw new AssertionError("GLFW");GLFW.glfwWindowHint(GLFW.GLFW_VISIBLE,GLFW.GLFW_FALSE);GLFW.glfwWindowHint(GLFW.GLFW_SAMPLES,4);
  long window=GLFW.glfwCreateWindow(1200,800,"Model material preview",0,0);GLFW.glfwMakeContextCurrent(window);GL.createCapabilities();
  int atlas=texture(media.resolve("textures/Vehicles/VCD_SourceAtlasHD.png")),glass=texture(media.resolve("textures/Vehicles/VCD_SourceGlass.png")),blank=texture(media.resolve("textures/Vehicles/VCD_Blank.png"));
  glActiveTexture(GL_TEXTURE1);glBindTexture(GL_TEXTURE_2D,blank);glActiveTexture(GL_TEXTURE0);
  var v=new BaseVehicle(null);var s=ScriptManager.instance.getVehicle("Base.VCD_Carrier");var field=BaseVehicle.class.getDeclaredField("script");field.setAccessible(true);field.set(v,s);
  v.jniTransform.setIdentity();v.getSprite().modelSlot=new ModelManager.ModelSlot(0,new ModelInstance(),null);v.getSprite().modelSlot.model.modelScript=ScriptManager.instance.getModelScript("VCD_Carrier");
  for(String id:new String[]{"VCDRamp","DoorFrontLeft","DoorFrontRight","WindowFrontLeft","WindowFrontRight","Windshield","VCDWinchRig","TireFrontLeft","TireFrontRight","TireRearLeft","TireRearRight"}){
   var part=s.getPartById(id);for(var model:part.models){if(model.id.equals("hook") || model.id.equals("open") || model.id.equals("inner") || model.id.equals("outer") || model.id.equals("DeflatedTirePlusWheel"))continue;
    var info=new BaseVehicle.ModelInfo();info.scriptModel=model;info.modelScript=ScriptManager.instance.getModelScript(model.file);info.wheelIndex=-1;
    if(id.startsWith("Tire")){info.wheelIndex=s.getIndexOfWheelById(id.substring(4));v.wheelInfo[info.wheelIndex].suspensionLength=.26875f;}
    v.models.add(info);
   }
  }
  var update=BaseVehicle.class.getDeclaredMethod("updateTransform");update.setAccessible(true);
  var programs=new HashMap<String,Integer>();for(String shader:new String[]{"VCD_Body","VCD_Paint","VCD_Glass","VCD_Deck","VCD_WheelMaterial","VCD_Part"})programs.put(shader,program(assets.resolve("shaders"),shader));
  var meshes=new HashMap<String,GameMesh>();meshes.put("VCD_Carrier",GameMesh.load(assets.resolve("models_X/VCD_Carrier.x")));
  for(var info:v.models)if(!meshes.containsKey(info.scriptModel.file))meshes.put(info.scriptModel.file,GameMesh.load(assets.resolve("models_X/"+info.scriptModel.file+".x")));
  for(int view=0;view<3;view++){
   var bed=s.getPartById("VCDRamp").getModelById("bed");double pitch=view==2?Math.asin((.67+.483501046+.85)/6):0;
   bed.offset.set(0,view==2?1.333501f:.483501f,view==2?-3.001541f:.798459f);bed.rotate.set((float)-Math.toDegrees(pitch),0,0);update.invoke(v);
   var parts=new ArrayList<Part>();parts.add(new Part("VCD_Body",meshes.get("VCD_Carrier"),new Matrix4f(v.renderTransform),atlas));
   for(var info:v.models){String name=info.scriptModel.file;String shader=name.contains("Wheel")?"VCD_WheelMaterial":name.contains("Window")||name.equals("VCD_Windshield")?"VCD_Glass":name.contains("Door")?"VCD_Paint":name.equals("VCD_Flatbed")?"VCD_Deck":"VCD_Part";
    parts.add(new Part(shader,meshes.get(name),new Matrix4f(info.renderTransform),shader.equals("VCD_Glass")?glass:atlas));
   }
   Matrix4f projection=new Matrix4f().ortho(-6.4f,6.4f,-4.267f,4.267f,.1f,100).lookAt(view==1?-11:11,view==1?7:10,14,0,.7f,view==2?-2:-.7f,0,1,0);
   glViewport(0,0,1200,800);glEnable(GL_DEPTH_TEST);glEnable(GL_MULTISAMPLE);glDisable(GL_CULL_FACE);glClearColor(.13f,.15f,.17f,1);glClear(GL_COLOR_BUFFER_BIT|GL_DEPTH_BUFFER_BIT);
   for(var part:parts)draw(part,programs.get(part.shader),projection);
   int[] pixels=new int[1200*800];glReadPixels(0,0,1200,800,GL_RGBA,GL_UNSIGNED_BYTE,pixels);var image=new BufferedImage(1200,800,BufferedImage.TYPE_INT_ARGB);
   for(int y=0;y<800;y++)for(int x=0;x<1200;x++){int c=pixels[y*1200+x];image.setRGB(x,799-y,(c&0xff00ff00)|((c>>16)&255)|((c&255)<<16));}
   ImageIO.write(image,"png",output.resolve("native-detail-"+view+".png").toFile());
  }
  GLFW.glfwDestroyWindow(window);GLFW.glfwTerminate();System.out.println("PASS three native-loader and production-shader previews: "+output);
 }
}

