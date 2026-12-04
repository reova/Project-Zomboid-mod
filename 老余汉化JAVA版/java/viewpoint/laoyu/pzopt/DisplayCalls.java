package laoyu.pzopt;

import zombie.ui.TextManager;
import zombie.ui.UIFont;

public final class DisplayCalls {
    public static int MeasureStringX(TextManager receiver, UIFont font, String value) {
        return receiver.MeasureStringX(UiText.font(font), UiText.text(value));
    }
    public static int getFontHeight(TextManager receiver, UIFont font) {
        return receiver.getFontHeight(UiText.font(font));
    }
    public static void DrawString(TextManager receiver, UIFont font, double x, double y, String value,
                                  double r, double g, double b, double a) {
        receiver.DrawString(UiText.font(font), x, y, UiText.text(value), r, g, b, a);
    }
}
