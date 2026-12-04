import java.nio.*;
import java.nio.file.*;
import zombie.Lua.LuaManager;
import se.krka.kahlua.luaj.compiler.LuaCompiler;
import se.krka.kahlua.j2se.KahluaTableImpl;
public class StorageProbe {
 static void run(String code) throws Exception { LuaManager.thread.call(LuaCompiler.loadstring(code,"storage-real-roundtrip",LuaManager.env),null); }
 public static void main(String[] args) throws Exception {
  zombie.core.random.RandStandard.INSTANCE.init();
  zombie.ZomboidFileSystem.instance.init(); LuaManager.init();
  LuaManager.thread.debugOwnerThread=Thread.currentThread();
  run(Files.readString(Path.of(args[0])));
  run("a={md={},getSqlId=function() return 101 end,getModData=function(self) return self.md end}; b={md={},getSqlId=function() return 102 end,getModData=function(self) return self.md end}; assert(VCDStorage.write(a,b,'locked',-1.2,0.139)); a.md.VCDBedProgress=0.435; a.md.VCDRampOpen=false; saved={a=a.md,b=b.md}");
  run("saved.walk={version=1,carrierId=101,x=0.98,z=-1.2,collidable=true,climbing=false,ignoreContext=false,blocked=false,groundX=100,groundY=102}");
  KahluaTableImpl saved=(KahluaTableImpl)LuaManager.env.rawget("saved");
  ByteBuffer buf=ByteBuffer.allocate(16384); saved.save(buf); buf.flip();
  KahluaTableImpl restored=(KahluaTableImpl)LuaManager.platform.newTable(); restored.load(buf,249);
  LuaManager.env.rawset("restored",restored);
  run("a.md=restored.a; b.md=restored.b; assert(a.md.VCDBedProgress==0.435 and a.md.VCDRampOpen==false); local r=VCDStorage.read(a,b); assert(r and r.phase=='locked' and r.ground==0.139 and r.z==-1.2); assert(VCDStorage.write(a,b,'ramp',-6,0.139))");
  run("assert(restored.walk.carrierId==101 and restored.walk.x==0.98 and restored.walk.collidable and not restored.walk.climbing and not restored.walk.blocked)");
  System.out.println("PASS: game KahluaTable save/load roundtrip preserves vehicle pair and platform-walking checkpoint/flags");
 }
}
