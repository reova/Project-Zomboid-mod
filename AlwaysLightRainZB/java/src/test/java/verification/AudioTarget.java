package verification;

/** Separate package intentionally catches illegal access in inlined advice. */
public final class AudioTarget {
    public float actual;
    public float calculateCurrentValue() { return actual; }
    public float wind() { return actual; }
    public static float last;
    public static int FMOD_Studio_EventInstance_SetParameterByName(long event, String name, float value) {
        last = value;
        return 7;
    }
}
