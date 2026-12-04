import java.nio.file.*;
import java.util.*;
import zombie.ZomboidFileSystem;
import zombie.gameStates.ChooseGameInfo;

public final class ModProbe {
    public static void main(String[] args) throws Exception {
        Path target=Path.of(args[0]).toAbsolutePath().normalize();
        ZomboidFileSystem.instance.init();
        ArrayList<String> folders=new ArrayList<>();
        ZomboidFileSystem.instance.getAllModFolders(folders);
        boolean found=folders.stream().map(s->Path.of(s).toAbsolutePath().normalize()).anyMatch(target::equals);
        if(!found)throw new AssertionError("Installed mod not discovered");
        var mod=ChooseGameInfo.readModInfo(target.toString());
        if(mod==null || !"中文模组备注与分类预设".equals(mod.getId()))throw new AssertionError("Wrong mod metadata");
        if(mod.getRequire()==null || !mod.getRequire().containsAll(List.of("modtag","ModFolders")))throw new AssertionError("Missing hard dependencies");
        if(!"中文模组备注与分类预设".equals(mod.getName()))throw new AssertionError("Incorrect Chinese display name");
        System.out.println("discovered=true\nid="+mod.getId()+"\nname="+mod.getName()+"\nrequire="+mod.getRequire()+"\nversionDir="+mod.getVersionDir());
    }
}
