package local.saveguard;

import java.lang.reflect.Field;
import java.util.concurrent.atomic.AtomicLong;
import zombie.core.Core;
import zombie.core.skinnedmodel.visual.HumanVisual;
import zombie.iso.objects.IsoMannequin;

public final class Guards {
    private static final AtomicLong holes = new AtomicLong();
    private static final AtomicLong mannequins = new AtomicLong();
    private Guards() {}

    private static final class Version {
        static final String value = Core.getInstance().getVersionNumber();
        static final boolean supported = value != null && (value.equals("42.21") || value.startsWith("42.21."));
        static {
            System.out.println("[SaveEntryGuard] 1.0.0-test, game=" + value
                    + ", guards=" + (supported ? "enabled" : "disabled (requires 42.21)"));
        }
    }

    private static final class MannequinFields {
        static final Field model = field("modelScriptName");
        static final Field initialized = field("init");
        private static Field field(String name) {
            try {
                Field field = IsoMannequin.class.getDeclaredField(name);
                field.setAccessible(true);
                return field;
            } catch (ReflectiveOperationException failure) {
                throw new IllegalStateException("Unsupported mannequin layout: " + name, failure);
            }
        }
    }

    public static boolean skipHole(HumanVisual visual) {
        if (visual != null || !Version.supported) return false;
        long count = holes.incrementAndGet();
        if (report(count)) System.out.println("[SaveEntryGuard] skipped clothing hole without HumanVisual; count=" + count);
        return true;
    }

    public static boolean deferSync(Object value) {
        if (!Version.supported) return false;
        try {
            if (MannequinFields.model.get(value) != null) return false;
            long count = mannequins.incrementAndGet();
            if (report(count)) {
                IsoMannequin mannequin = (IsoMannequin)value;
                var square = mannequin.getSquare();
                String position = square == null ? "unplaced" : square.x + "," + square.y + "," + square.z;
                System.out.println("[SaveEntryGuard] deferred mannequin sync with null model; count=" + count
                        + ", initialized=" + MannequinFields.initialized.getBoolean(value)
                        + ", position=" + position + ", script=" + mannequin.getMannequinScriptName());
            }
            // addToWorld/initOutfit fills the model before the regular sync; leave inventory and initialization intact.
            return true;
        } catch (IllegalAccessException failure) {
            throw new IllegalStateException("Cannot inspect mannequin model", failure);
        }
    }

    private static boolean report(long count) {
        return count <= 3 || (count & (count - 1)) == 0;
    }

    public static long holeCount() { return holes.get(); }
    public static long mannequinCount() { return mannequins.get(); }
}
