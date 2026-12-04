import zombie.core.znet.SteamWorkshopItem;

public class CheckWorkshopPackage {
    public static void main(String[] args) throws Exception {
        zombie.ZomboidFileSystem.instance.init();
        SteamWorkshopItem item = new SteamWorkshopItem(args[0]);
        if (!item.readWorkshopTxt()) throw new IllegalStateException("Cannot read workshop.txt");
        String error = item.validateContents();
        if (error != null) throw new IllegalStateException(error);
        System.out.println("PASS: " + item.getTitle());
        System.out.println("content=" + item.getContentFolder());
        System.out.println("preview=" + item.getPreviewImage());
    }
}
