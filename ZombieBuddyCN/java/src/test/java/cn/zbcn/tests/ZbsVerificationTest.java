package cn.zbcn.tests;

import java.lang.reflect.Method;
import java.nio.file.Files;
import java.nio.file.Path;
import java.security.MessageDigest;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

import me.zed_0xff.zombie_buddy.ModFlags;
import me.zed_0xff.zombie_buddy.SteamWorkshop.SteamID64;

import static cn.zbcn.tests.Tests.check;

/**
 * Verifies the generated .zbs with ZombieBuddy's own Ed25519 verifier. The
 * signer's public key hex comes from the independent signature report
 * (verify-signature.ps1); no private material is involved.
 */
public final class ZbsVerificationTest {

    private ZbsVerificationTest() {}

    public static void main(String[] args) throws Exception {
        String projectRoot = args[0];
        String workshopRoot = args[3];
        Path jar = Path.of(projectRoot, "Contents/mods/ZombieBuddyCN/libs/ZombieBuddyCN.jar");
        Path zbs = Path.of(projectRoot, "Contents/mods/ZombieBuddyCN/libs/ZombieBuddyCN.jar.zbs");

        List<String> lines = Files.readAllLines(zbs);
        check(lines.size() == 3, ".zbs has exactly 3 lines");
        check("ZBS".equals(lines.get(0)), "first line is ZBS");
        check(lines.get(1).matches("^SteamID64:\\d{17}$"), "SteamID64 line format");
        check(lines.get(2).matches("^Signature:[0-9a-fA-F]{128}$"), "signature line format");
        long steamId = Long.parseLong(lines.get(1).substring("SteamID64:".length()));

        String sha256 = sha256(jar);
        Map<String, Object> report = Tests.jsonObject(Files.readString(
                Path.of(projectRoot, "build/signature-report.json")));
        check(Long.parseLong((String) report.get("steamId")) == steamId,
                "signature report signer matches .zbs SteamID64");
        String publicKeyHex = (String) report.get("publicKeyHex");
        check(publicKeyHex != null && publicKeyHex.matches("^[0-9a-f]{64}$"),
                "signature report contains a 64-hex public key");

        me.zed_0xff.zombie_buddy.KnownAuthors.AuthorEntry signer =
                new me.zed_0xff.zombie_buddy.KnownAuthors.AuthorEntry();
        signer.id = new SteamID64(steamId);
        signer.name = "ZombieBuddyCN signer";
        List<String> keyList = new ArrayList<>();
        keyList.add(publicKeyHex);
        signer.keys = keyList;
        Map<SteamID64, me.zed_0xff.zombie_buddy.KnownAuthors.AuthorEntry> known =
                Map.of(signer.id, signer);

        Class<?> verifier = Class.forName("me.zed_0xff.zombie_buddy.ZBSVerifier");
        Class<?> workshopItemId = Class.forName("me.zed_0xff.zombie_buddy.SteamWorkshop$WorkshopItemID");
        Method checkMethod = verifier.getMethod(
                "check",
                Path.class,
                String.class,
                workshopItemId,
                boolean.class,
                boolean.class,
                Map.class,
                Map.class);
        Object result = checkMethod.invoke(
                null,
                jar,
                sha256,
                null,
                false,
                false,
                Map.of(),
                known);

        Method flagsMethod = result.getClass().getMethod("flags");
        flagsMethod.setAccessible(true);
        Object flags = flagsMethod.invoke(result);
        Method has = flags.getClass().getMethod("has", int.class);
        check(Boolean.TRUE.equals(has.invoke(flags, ModFlags.MF_VALID)),
                "ZBS verification: MF_VALID set");
        check(Boolean.TRUE.equals(has.invoke(flags, ModFlags.MF_SIGNED)),
                "ZBS verification: MF_SIGNED set");
        System.out.println("ZbsVerificationTest: " + Tests.assertions + " assertions (signer " + steamId + ")");
    }

    private static String sha256(Path p) throws Exception {
        MessageDigest md = MessageDigest.getInstance("SHA-256");
        md.update(Files.readAllBytes(p));
        StringBuilder sb = new StringBuilder();
        for (byte b : md.digest()) {
            sb.append(String.format("%02x", b & 0xff));
        }
        return sb.toString();
    }
}
