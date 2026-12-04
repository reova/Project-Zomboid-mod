import zombie.core.znet.SteamWorkshopItem;
import java.nio.charset.StandardCharsets;

public final class StageProbe {
    public static void main(String[] args) throws Exception {
        zombie.ZomboidFileSystem.instance.init();
        var item=new SteamWorkshopItem(args[0]);
        if(!item.readWorkshopTxt())throw new AssertionError("Cannot read workshop.txt");
        if(!"中文模组备注与分类预设".equals(item.getTitle()))throw new AssertionError("Incorrect title");
        String error=item.validateContents();
        if(error!=null)throw new AssertionError(error+": "+item.getExtendedErrorInfo(error));
        if(item.getDescription().getBytes(StandardCharsets.UTF_8).length>8000)throw new AssertionError("Description too large");
        System.out.println("WORKSHOP_VALIDATE_OK\ntitle="+item.getTitle()+"\nid="+item.getID()+"\nvisibility="+item.getVisibility()+"\npreview="+item.getPreviewImage());
    }
}
