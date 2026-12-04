import java.nio.file.Files;
import java.nio.file.Path;
import java.security.MessageDigest;
import java.util.HexFormat;
import me.zed_0xff.zombie_buddy.ZBSVerifier;
import me.zed_0xff.zombie_buddy.SteamWorkshop.SteamID64;

public final class SignatureVerification {
    public static void main(String[] args) throws Exception {
        Path jar = Path.of(args[0]);
        Path signature = Path.of(args[0] + ".zbs");
        String hash = HexFormat.of().formatHex(MessageDigest.getInstance("SHA-256").digest(Files.readAllBytes(jar)));
        SteamID64 uploader = new SteamID64(Long.parseLong(args[1]));
        var result = ZBSVerifier.verify(jar, signature, hash, uploader);
        if (!(result instanceof ZBSVerifier.ValidSignature) || !uploader.equals(result.sid)) {
            throw new AssertionError("Published author key verification failed: " + result.detailedMessage);
        }
        if (!result.profileKeys.contains(args[2])) {
            throw new AssertionError("Published key differs from the selected signing identity");
        }
        var tampered = ZBSVerifier.verify(jar, signature, "0".repeat(64), uploader);
        if (!(tampered instanceof ZBSVerifier.InvalidSignature)) {
            throw new AssertionError("Changed JAR hash was accepted");
        }
        var wrongUploader = ZBSVerifier.verify(jar, signature, hash, new SteamID64(uploader.value() + 1));
        if (!(wrongUploader instanceof ZBSVerifier.InvalidSignature)) {
            throw new AssertionError("Different Workshop uploader was accepted");
        }
        System.out.println("SIGNATURE_VALID published_author_key=" + args[2]);
        System.out.println("CHANGED_HASH_REJECTED UPLOADER_MISMATCH_REJECTED");
    }
}
