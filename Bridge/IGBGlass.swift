import UIKit

/// جسر صغير: يخلي الـ Objective-C (التويك) يقدر يستدعي LiquidGlassKit
@objc(IGBGlass)
public final class IGBGlass: NSObject {
    @MainActor @objc public static func makeGlass(tint: UIColor?) -> UIView {
        let effect = LiquidGlassEffect(style: .regular, isNative: true) // iOS 26 → زجاج أبل الحقيقي، غيره → Metal
        effect.tintColor = tint
        return VisualEffectView(effect: effect)
    }
}
