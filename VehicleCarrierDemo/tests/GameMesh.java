import java.nio.file.Path;
import java.util.*;
import org.joml.Vector3f;
import zombie.asset.AssetPath;
import zombie.core.skinnedmodel.model.*;
import zombie.core.skinnedmodel.model.jassimp.*;
// Exercise the actual game loader, including its Assimp flags, node transforms and vertex conversion.
public final class GameMesh {
 private final Vector3f[] vertices; private final int[][] triangles; private final Vector3f[] normals; private final float[][] uvs;
 private GameMesh(Vector3f[] vertices,int[][] triangles,Vector3f[] normals,float[][] uvs){this.vertices=vertices;this.triangles=triangles;this.normals=normals;this.uvs=uvs;}
 public float getU(int i){return uvs[i][0];} public float getV(int i){return uvs[i][1];}
 public Vector3f getNormal(int i){return normals[i];}
 public int getNumFaces(){return triangles.length;}
 public int[] getFace(int i){return triangles[i];}
 public int getNumVertices(){return vertices.length;}
 public float getPositionX(int i){return vertices[i].x;}
 public float getPositionY(int i){return vertices[i].y;}
 public float getPositionZ(int i){return vertices[i].z;}
 public static GameMesh load(Path path)throws Exception {
  var staged=java.nio.file.Files.createTempFile(Path.of(zombie.ZomboidFileSystem.instance.getCacheDir()),"vcd-mesh-probe-",".x");
  java.nio.file.Files.copy(path,staged,java.nio.file.StandardCopyOption.REPLACE_EXISTING);
  path=staged;
  var params=new ModelMesh.MeshAssetParams();params.isStatic=true;
  var mesh=new ModelMesh(new AssetPath(path.toString()),MeshAssetManager.instance,params);
  var task=new FileTask_LoadMesh(mesh,null,null);
  var filename=FileTask_AbstractLoadModel.class.getDeclaredField("fileName");filename.setAccessible(true);filename.set(task,path.toString());
  ProcessedAiScene scene;try {scene=task.loadX();} finally {java.nio.file.Files.deleteIfExists(staged);}
  var sm=ProcessedAiScene.class.getDeclaredField("staticMeshes");sm.setAccessible(true);
  var objects=(ArrayList<?>)sm.get(scene);
  var output=new ArrayList<Vector3f>();var normals=new ArrayList<Vector3f>();var triangles=new ArrayList<int[]>();var uvs=new ArrayList<float[]>();
  for(Object object:objects){
   var vf=ImportedStaticMesh.class.getDeclaredField("verticesUnskinned");vf.setAccessible(true);
   var tf=ImportedStaticMesh.class.getDeclaredField("transform");tf.setAccessible(true);
   var source=(VertexBufferObject.VertexArray)vf.get(object);
   var transform=new org.joml.Matrix4f();
   if(tf.get(object)!=null){zombie.core.math.PZMath.convertMatrix((org.lwjgl.util.vector.Matrix4f)tf.get(object),transform);transform.transpose();}
   var ef=ImportedStaticMesh.class.getDeclaredField("elements");ef.setAccessible(true);var indices=(int[])ef.get(object);int base=output.size();
   for(int i=0;i<indices.length;i+=3)triangles.add(new int[]{base+indices[i],base+indices[i+1],base+indices[i+2]});
   if(Boolean.getBoolean("vcd.dumpUv"))for(int i=0;i<3;i++)System.out.println("UV "+source.getElementFloat(i,0,0)+","+source.getElementFloat(i,0,1)+","+source.getElementFloat(i,0,2)+" "+source.getElementFloat(i,2,0)+","+source.getElementFloat(i,2,1));
   for(int i=0;i<source.numVertices;i++)normals.add(transform.transformDirection(new Vector3f(source.getElementFloat(i,1,0),source.getElementFloat(i,1,1),source.getElementFloat(i,1,2))).normalize());
   for(int i=0;i<source.numVertices;i++)uvs.add(new float[]{source.getElementFloat(i,2,0),source.getElementFloat(i,2,1)});
   for(int i=0;i<source.numVertices;i++)output.add(transform.transformPosition(new Vector3f(source.getElementFloat(i,0,0),source.getElementFloat(i,0,1),source.getElementFloat(i,0,2))));
  }
  if(output.isEmpty())throw new AssertionError("No game vertices: "+path);
  return new GameMesh(output.toArray(new Vector3f[0]),triangles.toArray(new int[0][]),normals.toArray(new Vector3f[0]),uvs.toArray(new float[0][]));
 }
}
