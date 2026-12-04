package com.yuruichang.trailerstayattachedzb;

import java.nio.file.Files;
import java.nio.file.Path;
import java.security.MessageDigest;
import java.util.HexFormat;
import me.zed_0xff.zombie_buddy.ZBSVerifier;

public final class ReleaseSignatureTests {
    public static void main(String[] args) throws Exception {
        Path jar = Path.of(args[0]);
        Path signature = Path.of(args[0] + ".zbs");
        String hash = HexFormat.of().formatHex(MessageDigest.getInstance("SHA-256").digest(Files.readAllBytes(jar)));
        var result = ZBSVerifier.verify(jar, signature, hash);
        if (!(result instanceof ZBSVerifier.ValidSignature)) {
            throw new AssertionError("Framework signature verification: " + result.detailedMessage);
        }
        var tampered = ZBSVerifier.verify(jar, signature, "0".repeat(64));
        if (!(tampered instanceof ZBSVerifier.InvalidSignature)) {
            throw new AssertionError("Framework verifier did not reject a changed JAR hash");
        }
        System.out.println("Framework signature: valid via published author key; changed JAR hash rejected");
    }
}
