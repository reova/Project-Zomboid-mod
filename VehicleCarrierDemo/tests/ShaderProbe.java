import java.nio.file.*;
import org.lwjgl.glfw.GLFW;
import org.lwjgl.opengl.GL;
import static org.lwjgl.opengl.GL33.*;
public class ShaderProbe {
 static int stage(int type,String text){int s=glCreateShader(type);glShaderSource(s,text);glCompileShader(s);if(glGetShaderi(s,GL_COMPILE_STATUS)==0)throw new AssertionError(glGetShaderInfoLog(s));return s;}
 static void f(int p,String n,float a){glUniform1f(glGetUniformLocation(p,n),a);}
 public static void main(String[] args)throws Exception {
  if(!GLFW.glfwInit())throw new AssertionError("GLFW init");GLFW.glfwWindowHint(GLFW.GLFW_VISIBLE,GLFW.GLFW_FALSE);
  long w=GLFW.glfwCreateWindow(16,16,"VCD shader validation",0,0);if(w==0)throw new AssertionError("GL context");GLFW.glfwMakeContextCurrent(w);GL.createCapabilities();
  try {
   for(String name:new String[]{"VCD_Body","VCD_Part","VCD_Paint","VCD_Glass","VCD_Deck","VCD_WheelMaterial"}){
    Path root=Path.of(args[0],"shaders");int vs=stage(GL_VERTEX_SHADER,Files.readString(root.resolve(name+"_static.vert"))),fs=stage(GL_FRAGMENT_SHADER,Files.readString(root.resolve(name+".frag")));
    int p=glCreateProgram();glAttachShader(p,vs);glAttachShader(p,fs);glLinkProgram(p);if(glGetProgrami(p,GL_LINK_STATUS)==0)throw new AssertionError(glGetProgramInfoLog(p));glUseProgram(p);
    if(glGetAttribLocation(p,"uv")!=2)throw new AssertionError("Donor UV layout mismatch");
    if(name.equals("VCD_Body") && glGetUniformLocation(p,"TextureRust")<0)throw new AssertionError("PZ body renderer would not initialize transform");
    float[] identity={1,0,0,0,0,1,0,0,0,0,1,0,0,0,0,1};glUniformMatrix4fv(glGetUniformLocation(p,"transform"),false,identity);glUniformMatrix4fv(glGetUniformLocation(p,"ModelViewProjection"),false,identity);
    glUniform3f(glGetUniformLocation(p,"AmbientColour"),1,1,1);glUniform3f(glGetUniformLocation(p,"TintColour"),1,1,1);f(p,"Alpha",1);glUniform4f(glGetUniformLocation(p,"TexturePainColor"),0,0,0,1);f(p,"TextureRustA",0);
    int tex=glGenTextures();glBindTexture(GL_TEXTURE_2D,tex);glTexImage2D(GL_TEXTURE_2D,0,GL_RGBA8,2,1,0,GL_RGBA,GL_UNSIGNED_BYTE,new int[]{0xff0000ff,0xff00ff00});glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_MIN_FILTER,GL_NEAREST);glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_MAG_FILTER,GL_NEAREST);
    if(name.equals("VCD_Glass"))glTexImage2D(GL_TEXTURE_2D,0,GL_RGBA8,2,1,0,GL_RGBA,GL_UNSIGNED_BYTE,new int[]{0x400000ff,0x4000ff00});
    int vao=glGenVertexArrays(),vbo=glGenBuffers();glBindVertexArray(vao);glBindBuffer(GL_ARRAY_BUFFER,vbo);
    // Native X vertex layout: position, normal, UV; no tangent/UV at location 3.
    glBufferData(GL_ARRAY_BUFFER,new float[]{-1,-1,0,0,1,0,.75f,.5f, 3,-1,0,0,1,0,.75f,.5f, -1,3,0,0,1,0,.75f,.5f},GL_STATIC_DRAW);
    for(int i=0;i<3;i++){glEnableVertexAttribArray(i);glVertexAttribPointer(i,i==2?2:3,GL_FLOAT,false,32,i==0?0:i==1?12:24);}
    glViewport(0,0,16,16);glDisable(GL_DEPTH_TEST);glDrawArrays(GL_TRIANGLES,0,3);int[] pixel=new int[1];glReadPixels(8,8,1,1,GL_RGBA,GL_UNSIGNED_BYTE,pixel);
    if(name.equals("VCD_Glass") && ((pixel[0]>>>24)&255)!=255)throw new AssertionError("Cosmetic glass is still see-through");
    int green=(pixel[0]>>8)&255,red=pixel[0]&255,blue=(pixel[0]>>16)&255;
    if(!name.equals("VCD_Glass") && (green<70 || green<red+30 || green<blue+30))throw new AssertionError("Wrong GPU texture sample "+Integer.toHexString(pixel[0]));
    glBufferData(GL_ARRAY_BUFFER,new float[]{-1,-1,0,0,-1,0,.75f,.5f,3,-1,0,0,-1,0,.75f,.5f,-1,3,0,0,-1,0,.75f,.5f},GL_STATIC_DRAW);
    glDrawArrays(GL_TRIANGLES,0,3);glReadPixels(8,8,1,1,GL_RGBA,GL_UNSIGNED_BYTE,pixel);
    if(!name.equals("VCD_Glass") && green-((pixel[0]>>8)&255)<20)throw new AssertionError("Ambient-only surfaces remain flat "+name);
    glUniform3f(glGetUniformLocation(p,"AmbientColour"),0,0,0);glDrawArrays(GL_TRIANGLES,0,3);glReadPixels(8,8,1,1,GL_RGBA,GL_UNSIGNED_BYTE,pixel);
    if((pixel[0]&0x00ffffff)!=0)throw new AssertionError("Material glows without world light");
    if(name.equals("VCD_Deck")){
     glUniform3f(glGetUniformLocation(p,"AmbientColour"),1,1,1);
     glTexImage2D(GL_TEXTURE_2D,0,GL_RGBA8,2,1,0,GL_RGBA,GL_UNSIGNED_BYTE,new int[]{0xff808080,0xff808080});
     float[] plan={16.666667f,0,0,0,0,0,1,0,0,16.666667f,0,0,-1,1,0,1};
     glUniformMatrix4fv(glGetUniformLocation(p,"ModelViewProjection"),false,plan);
     glBufferData(GL_ARRAY_BUFFER,new float[]{0,0,-.12f,0,1,0,.75f,.5f, .24f,0,-.12f,0,1,0,.75f,.5f, 0,0,.12f,0,1,0,.75f,.5f},GL_STATIC_DRAW);
     glDrawArrays(GL_TRIANGLES,0,3);int[] patch=new int[256];glReadPixels(0,0,16,16,GL_RGBA,GL_UNSIGNED_BYTE,patch);
     int min=255,max=0;for(int c:patch){int g=(c>>8)&255;min=Math.min(min,g);max=Math.max(max,g);}
     if(max-min<6)throw new AssertionError("Deck tread does not appear on actual top-plane coordinates");
     System.out.println("PASS GPU deck top-plane tread contrast="+(max-min));
     // Distant projection: 16 cells across 16 pixels. High-frequency tread
     // must disappear while the broad tyre tracks are still allowed to remain.
     float[] distant={1.0416667f,0,0,0,0,0,1,0,0,1.0416667f,0,0,-1,1,0,1};
     glUniformMatrix4fv(glGetUniformLocation(p,"ModelViewProjection"),false,distant);
     glBufferData(GL_ARRAY_BUFFER,new float[]{0,0,-1.92f,0,1,0,.75f,.5f,3.84f,0,-1.92f,0,1,0,.75f,.5f,0,0,1.92f,0,1,0,.75f,.5f},GL_STATIC_DRAW);
     glDrawArrays(GL_TRIANGLES,0,3);glReadPixels(0,0,16,16,GL_RGBA,GL_UNSIGNED_BYTE,patch);
     int worst=0;for(int x=0;x<16;x++){int lo=255,hi=0;for(int y=0;y<16;y++){int g=(patch[y*16+x]>>8)&255;lo=Math.min(lo,g);hi=Math.max(hi,g);}worst=Math.max(worst,hi-lo);}
     if(worst>12)throw new AssertionError("Distant tread aliases along deck: "+worst);
     System.out.println("PASS distant deck tread fades without pixel speckle, variation="+worst);
    }
    if(name.equals("VCD_Body") || name.equals("VCD_Paint") || name.equals("VCD_Glass")){
     glUniform3f(glGetUniformLocation(p,"AmbientColour"),1,1,1);
     glUniformMatrix4fv(glGetUniformLocation(p,"ModelViewProjection"),false,identity);
     glBufferData(GL_ARRAY_BUFFER,new float[]{-1,-1,0,0,0,1,.75f,.5f,3,-1,0,0,0,1,.75f,.5f,-1,3,0,0,0,1,.75f,.5f},GL_STATIC_DRAW);
     int env=glGenTextures();glActiveTexture(GL_TEXTURE2);glBindTexture(GL_TEXTURE_2D,env);
     int[] gradient=new int[1024];for(int y=0;y<32;y++)for(int x=0;x<32;x++)gradient[y*32+x]=0xff000000|(x*8)|((y*8)<<16);
     glTexImage2D(GL_TEXTURE_2D,0,GL_RGBA8,32,32,0,GL_RGBA,GL_UNSIGNED_BYTE,gradient);glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_MIN_FILTER,GL_LINEAR);glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_MAG_FILTER,GL_LINEAR);
     glUniform1i(glGetUniformLocation(p,"TextureReflectionA"),2);glUniform1i(glGetUniformLocation(p,"TextureReflectionB"),2);glUniform3f(glGetUniformLocation(p,"ReflectionParam"),.5f,1,1);
     glDrawArrays(GL_TRIANGLES,0,3);glReadPixels(8,8,1,1,GL_RGBA,GL_UNSIGNED_BYTE,pixel);int near=pixel[0];
     float[] farther=identity.clone();farther[14]=.65f;glUniformMatrix4fv(glGetUniformLocation(p,"ModelViewProjection"),false,farther);
     glDrawArrays(GL_TRIANGLES,0,3);glReadPixels(8,8,1,1,GL_RGBA,GL_UNSIGNED_BYTE,pixel);
     if((near&0xffffff)==(pixel[0]&0xffffff))throw new AssertionError("View position no longer changes reflection: "+name);
     glDeleteTextures(env);glActiveTexture(GL_TEXTURE0);
     System.out.println("PASS view-dependent environment reflection: "+name);
    }
    glDeleteBuffers(vbo);glDeleteVertexArrays(vao);glDeleteTextures(tex);glDeleteProgram(p);glDeleteShader(vs);glDeleteShader(fs);
    System.out.println("PASS real GPU shader/UV sample: "+name);
   }
  }finally{GLFW.glfwDestroyWindow(w);GLFW.glfwTerminate();}
 }
}
