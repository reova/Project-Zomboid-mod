import java.nio.file.Files;
import java.nio.file.Path;
import java.security.MessageDigest;
import java.util.HexFormat;
import me.zed_0xff.zombie_buddy.ZBSVerifier;

public class VerifyReleaseSignature {
    public static void main(String[] args) throws Exception {
        Path jar = Path.of(args[0]);
        String hash = HexFormat.of().formatHex(MessageDigest.getInstance("SHA-256")
                .digest(Files.readAllBytes(jar)));
        var result = ZBSVerifier.verify(jar, Path.of(args[0] + ".zbs"), hash);
        if (!(result instanceof ZBSVerifier.ValidSignature)) {
            throw new IllegalStateException(result.shortMessage + " " + result.detailedMessage);
        }
        System.out.println("PASS: official verifier accepted Steam author signature; SHA256=" + hash);
        var tampered = ZBSVerifier.verify(jar, Path.of(args[0] + ".zbs"), "0".repeat(64));
        if (!(tampered instanceof ZBSVerifier.InvalidSignature)) {
            throw new IllegalStateException("Modified hash was not rejected");
        }
        System.out.println("PASS: changed JAR hash rejected");
    }
}
