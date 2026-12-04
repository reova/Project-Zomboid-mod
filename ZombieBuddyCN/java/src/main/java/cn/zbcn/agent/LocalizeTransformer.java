package cn.zbcn.agent;

import java.lang.instrument.ClassFileTransformer;
import java.security.ProtectionDomain;
import java.util.Set;
import java.util.concurrent.atomic.AtomicInteger;

/**
 * A {@link ClassFileTransformer} that localizes display text in a fixed
 * allowlist of ZombieBuddy classes. Transformation is strictly cosmetic:
 * exact-match string constants are replaced with Simplified Chinese, and two
 * small stack-neutral hooks are injected (CJK font for ImGui, child-process
 * agent attachment for the Swing approval subprocess). No security/approval
 * logic is modified.
 */
public final class LocalizeTransformer implements ClassFileTransformer {

    public static final Set<String> TARGET_CLASSES = Set.of(
            "me.zed_0xff.zombie_buddy.Watermark",
            "me.zed_0xff.zombie_buddy.Loader",
            "me.zed_0xff.zombie_buddy.Loader$PreloadMods",
            "me.zed_0xff.zombie_buddy.ZBSVerifier",
            "me.zed_0xff.zombie_buddy.ZBSVerifier$CheckResult",
            "me.zed_0xff.zombie_buddy.ZBSVerifier$MissingSignature",
            "me.zed_0xff.zombie_buddy.ZBSVerifier$InvalidSignature",
            "me.zed_0xff.zombie_buddy.ZBSVerifier$VerificationError",
            "me.zed_0xff.zombie_buddy.frontend.TinyfdModApprovalFrontend",
            "me.zed_0xff.zombie_buddy.frontend.ConsoleModApprovalFrontend",
            "me.zed_0xff.zombie_buddy.frontend.SwingModApprovalFrontend",
            "me.zed_0xff.zombie_buddy.frontend.SwingApprovalMain",
            "me.zed_0xff.zombie_buddy.frontend.ImguiApprovalDialog",
            "me.zed_0xff.zombie_buddy.frontend.ImguiApprovalMain",
            "me.zed_0xff.zombie_buddy.frontend.ImguiModApprovalFrontend",
            "me.zed_0xff.zombie_buddy.frontend.ImguiModApprovalFrontend$OwnedImguiContext");

    private static final AtomicInteger TRANSFORM_COUNT = new AtomicInteger();

    @Override
    public byte[] transform(
            ClassLoader loader,
            String className,
            Class<?> classBeingRedefined,
            ProtectionDomain protectionDomain,
            byte[] classfileBuffer) {
        if (className == null || classfileBuffer == null) {
            return null;
        }
        String dotName = className.replace('/', '.');
        if (!TARGET_CLASSES.contains(dotName)) {
            return null;
        }
        try {
            if (ClassPatcher.isAlreadyLocalized(classfileBuffer, dotName)) {
                return null;
            }
            byte[] out = ClassPatcher.patch(classfileBuffer, dotName);
            if (out != null) {
                TRANSFORM_COUNT.incrementAndGet();
                return out;
            }
        } catch (Throwable t) {
            EarlyLocalizer.logWarn("transform failed for " + dotName + " (kept original, non-fatal): " + t);
        }
        return null;
    }

    public static int getTransformedClassCount() {
        return TRANSFORM_COUNT.get();
    }
}
