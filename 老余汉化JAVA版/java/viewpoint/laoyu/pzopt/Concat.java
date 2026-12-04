package laoyu.pzopt;

import java.lang.invoke.*;

/** Keep concat arguments and original recipes intact when switching languages. */
public final class Concat {
    public static CallSite makeConcatWithConstants(MethodHandles.Lookup lookup, String name, MethodType type,
                                                   String recipe, Object... constants) throws Throwable {
        MethodHandle original=StringConcatFactory.makeConcatWithConstants(lookup,name,type,recipe,constants).getTarget();
        String translated=Strings.TEXT.get(recipe);
        if(translated==null)return new ConstantCallSite(original);
        MethodHandle chinese=StringConcatFactory.makeConcatWithConstants(lookup,name,type,translated,constants).getTarget();
        MethodHandle test=MethodHandles.lookup().findStatic(UiText.class,"chinese",MethodType.methodType(boolean.class));
        return new ConstantCallSite(MethodHandles.guardWithTest(test,chinese,original));
    }
}
