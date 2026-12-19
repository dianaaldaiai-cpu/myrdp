// InstaGlassBar — Liquid Glass floating tab bar for Instagram + YouTube
// الإعدادات: اضغط مطولاً (0.8 ثانية) على البار السفلي.

#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <dlfcn.h>

#define kGlassTag 0x4C47
#define kTintTag  0x4C49
#define kLensTag  0x4C48
static const char kGestureFlag = 0;

static NSUserDefaults *P(void) {
    static NSUserDefaults *d;
    static dispatch_once_t t;
    dispatch_once(&t, ^{
        d = [[NSUserDefaults alloc] initWithSuiteName:@"com.yourname.instaglassbar"];
        [d registerDefaults:@{
            @"enabled": @YES,
            @"style": @0,       // 0 auto, 1 light, 2 dark
            @"radius": @-1,     // -1 = كبسولة كاملة
            @"side": @20,
            @"height": @60,
            @"tint": @0.06,
            @"lens": @YES,
            @"useLGK": @YES     // استخدام LiquidGlassKit
        }];
    });
    return d;
}

// ---------- تحميل LiquidGlassKit ----------
static Class GlassFactory(void) {
    static Class c;
    static dispatch_once_t t;
    dispatch_once(&t, ^{
        if (![P() boolForKey:@"useLGK"]) return;
        NSString *rel = @"Application Support/InstaGlassBar/LiquidGlassKit.framework/LiquidGlassKit";
        NSMutableArray *paths = [NSMutableArray array];
        Dl_info info;
        if (dladdr((void *)&GlassFactory, &info) && info.dli_fname) {
            // .../Library/MobileSubstrate/DynamicLibraries/X.dylib  ->  .../Library
            NSString *lib = [[[[NSString stringWithUTF8String:info.dli_fname] stringByDeletingLastPathComponent]
                               stringByDeletingLastPathComponent] stringByDeletingLastPathComponent];
            [paths addObject:[lib stringByAppendingPathComponent:rel]];
        }
        [paths addObject:[@"/var/jb/Library" stringByAppendingPathComponent:rel]];
        [paths addObject:[@"/Library" stringByAppendingPathComponent:rel]];
        // للتطبيقات المعدلة (sideload): الـ framework داخل التطبيق
        [paths addObject:[[NSBundle mainBundle].privateFrameworksPath stringByAppendingPathComponent:@"LiquidGlassKit.framework/LiquidGlassKit"]];
        for (NSString *p in paths) {
            if ([NSFileManager.defaultManager fileExistsAtPath:p] && dlopen(p.UTF8String, RTLD_NOW)) break;
        }
        c = NSClassFromString(@"IGBGlass");
        if (![c respondsToSelector:NSSelectorFromString(@"makeGlassWithTint:")]) c = nil;
    });
    return c;
}

// ---------- بناء الزجاج ----------
static UIView *MakeGlass(void) {
    UIView *container = [UIView new];
    container.tag = kGlassTag;
    container.userInteractionEnabled = NO;
    container.layer.shadowColor = UIColor.blackColor.CGColor;
    container.layer.shadowOpacity = 0.22;
    container.layer.shadowRadius = 16;
    container.layer.shadowOffset = CGSizeMake(0, 6);

    UIView *ev = nil;
    Class F = GlassFactory();
    if (F) {
        ev = ((UIView *(*)(Class, SEL, UIColor *))objc_msgSend)(F, NSSelectorFromString(@"makeGlassWithTint:"), nil);
    }
    if (!ev) ev = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterial]];
    ev.tag = 1;
    ev.clipsToBounds = YES;
    ev.userInteractionEnabled = NO;
    [container addSubview:ev];

    UIView *tint = [UIView new];
    tint.tag = kTintTag; tint.userInteractionEnabled = NO; tint.clipsToBounds = YES;
    [container addSubview:tint];

    CAGradientLayer *rim = [CAGradientLayer layer];
    rim.name = @"rim";
    rim.startPoint = CGPointMake(0, 0); rim.endPoint = CGPointMake(1, 1);
    rim.colors = @[(id)[UIColor colorWithWhite:1 alpha:0.75].CGColor,
                   (id)[UIColor colorWithWhite:1 alpha:0.05].CGColor,
                   (id)[UIColor colorWithWhite:1 alpha:0.45].CGColor];
    CAShapeLayer *mask = [CAShapeLayer layer];
    mask.fillColor = nil; mask.strokeColor = UIColor.whiteColor.CGColor; mask.lineWidth = 1.2;
    rim.mask = mask;
    [container.layer addSublayer:rim];
    return container;
}

static void LayoutGlass(UIView *container, CGRect f) {
    CGFloat r = [P() floatForKey:@"radius"];
    if (r < 0) r = f.size.height / 2;
    container.frame = f;
    UIView *ev = [container viewWithTag:1];
    ev.frame = container.bounds;
    ev.layer.cornerRadius = r;
    ev.layer.cornerCurve = kCACornerCurveContinuous;
    UIView *tint = [container viewWithTag:kTintTag];
    tint.frame = container.bounds;
    tint.layer.cornerRadius = r;
    tint.backgroundColor = [UIColor colorWithWhite:1 alpha:[P() floatForKey:@"tint"]];
    NSInteger s = [P() integerForKey:@"style"];
    container.overrideUserInterfaceStyle = s == 1 ? UIUserInterfaceStyleLight : s == 2 ? UIUserInterfaceStyleDark : UIUserInterfaceStyleUnspecified;
    for (CALayer *l in container.layer.sublayers) {
        if ([l.name isEqualToString:@"rim"]) {
            l.frame = container.bounds;
            l.mask.frame = container.bounds;
            ((CAShapeLayer *)l.mask).path = [UIBezierPath bezierPathWithRoundedRect:CGRectInset(container.bounds, .6, .6) cornerRadius:r].CGPath;
        }
    }
    container.layer.shadowPath = [UIBezierPath bezierPathWithRoundedRect:container.bounds cornerRadius:r].CGPath;
}

// ---------- قائمة الإعدادات ----------
static UIViewController *Top(void) {
    UIViewController *vc = nil;
    for (UIScene *sc in UIApplication.sharedApplication.connectedScenes)
        if ([sc isKindOfClass:UIWindowScene.class])
            for (UIWindow *w in ((UIWindowScene *)sc).windows) if (w.isKeyWindow) vc = w.rootViewController;
    while (vc.presentedViewController) vc = vc.presentedViewController;
    return vc;
}

@interface IGBHelper : NSObject
+ (void)longPress:(UILongPressGestureRecognizer *)g;
@end
@implementation IGBHelper
+ (void)longPress:(UILongPressGestureRecognizer *)g {
    if (g.state != UIGestureRecognizerStateBegan) return;
    UIView *bar = g.view;
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"InstaGlassBar"
        message:@"تخصيص البار" preferredStyle:UIAlertControllerStyleActionSheet];
    void (^add)(NSString *, void (^)(void)) = ^(NSString *t, void (^h)(void)) {
        [a addAction:[UIAlertAction actionWithTitle:t style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){ h(); [bar setNeedsLayout]; }]];
    };
    add([P() boolForKey:@"enabled"] ? @"تعطيل التويك" : @"تفعيل التويك", ^{ [P() setBool:![P() boolForKey:@"enabled"] forKey:@"enabled"]; });
    add(@"المظهر: تلقائي ← فاتح ← داكن", ^{ [P() setInteger:([P() integerForKey:@"style"] + 1) % 3 forKey:@"style"]; });
    add(@"الزوايا: كبسولة ← مستديرة ← حادة", ^{ CGFloat r = [P() floatForKey:@"radius"]; [P() setFloat:(r < 0 ? 24 : r == 24 ? 10 : -1) forKey:@"radius"]; });
    add(@"اللون الأبيض فوق الزجاج: دورة", ^{ CGFloat t = [P() floatForKey:@"tint"]; [P() setFloat:(t >= 0.3 ? 0 : t + 0.06) forKey:@"tint"]; });
    add(@"الارتفاع: 52 ← 60 ← 68", ^{ CGFloat h = [P() floatForKey:@"height"]; [P() setFloat:(h >= 68 ? 52 : h + 8) forKey:@"height"]; });
    add(@"الهامش الجانبي: 8 ← 20 ← 32", ^{ CGFloat s = [P() floatForKey:@"side"]; [P() setFloat:(s >= 32 ? 8 : s == 8 ? 20 : 32) forKey:@"side"]; });
    add(@"مؤشر العدسة: تشغيل/إيقاف", ^{ [P() setBool:![P() boolForKey:@"lens"] forKey:@"lens"]; });
    add([P() boolForKey:@"useLGK"] ? @"LiquidGlassKit: مفعّل (أعد فتح التطبيق للتغيير)" : @"LiquidGlassKit: معطّل (أعد فتح التطبيق للتغيير)",
        ^{ [P() setBool:![P() boolForKey:@"useLGK"] forKey:@"useLGK"]; });
    [a addAction:[UIAlertAction actionWithTitle:@"إغلاق" style:UIAlertActionStyleCancel handler:nil]];
    a.popoverPresentationController.sourceView = bar;
    a.popoverPresentationController.sourceRect = bar.bounds;
    [Top() presentViewController:a animated:YES completion:nil];
}
@end

// ---------- منطق مشترك لانستا ويوتيوب ----------
static BOOL IsItem(UIView *v) {
    if ([v isKindOfClass:UIControl.class]) return YES;                       // انستا
    NSString *n = NSStringFromClass(v.class);
    return [n containsString:@"PivotBarItemView"] || [n containsString:@"TabBarItem"]; // يوتيوب
}
static BOOL IsSelectedItem(UIView *v) {
    if ([v isKindOfClass:UIControl.class] && ((UIControl *)v).isSelected) return YES;
    for (UIView *s in v.subviews) if ([s isKindOfClass:UIControl.class] && ((UIControl *)s).isSelected) return YES;
    return NO;
}

static void ApplyGlass(UIView *bar) {
    bar.backgroundColor = UIColor.clearColor;
    bar.clipsToBounds = NO;

    UIView *glass = [bar viewWithTag:kGlassTag];
    if (!glass) { glass = MakeGlass(); [bar insertSubview:glass atIndex:0]; }
    else if (bar.subviews.firstObject != glass) [bar sendSubviewToBack:glass];

    if (!objc_getAssociatedObject(bar, &kGestureFlag)) {
        UILongPressGestureRecognizer *lp = [[UILongPressGestureRecognizer alloc] initWithTarget:IGBHelper.class action:@selector(longPress:)];
        lp.minimumPressDuration = 0.8;
        [bar addGestureRecognizer:lp];
        objc_setAssociatedObject(bar, &kGestureFlag, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }

    NSMutableArray<UIView *> *items = [NSMutableArray array];
    for (UIView *v in bar.subviews) {
        if (v == glass || v.tag == kLensTag) continue;
        if (IsItem(v)) { [items addObject:v]; continue; }
        if (v.bounds.size.width >= bar.bounds.size.width * 0.9) v.hidden = YES; // الخلفية/الخط الأصلي
    }
    if (items.count == 0) return;
    [items sortUsingComparator:^NSComparisonResult(UIView *a, UIView *b) {
        return a.frame.origin.x < b.frame.origin.x ? NSOrderedAscending : NSOrderedDescending; }];

    CGFloat side = [P() floatForKey:@"side"];
    CGFloat H = [P() floatForKey:@"height"];
    CGFloat bottomGap = MAX(bar.safeAreaInsets.bottom * 0.5, 8);
    H = MIN(H, bar.bounds.size.height - 6 - bottomGap);
    CGRect pill = CGRectMake(side, bar.bounds.size.height - bottomGap - H, bar.bounds.size.width - 2 * side, H);
    LayoutGlass(glass, pill);

    CGFloat pad = 6, w = (pill.size.width - 2 * pad) / items.count;
    UIView *selected = nil;
    for (NSUInteger i = 0; i < items.count; i++) {
        UIView *b = items[i];
        b.frame = CGRectMake(pill.origin.x + pad + i * w, pill.origin.y, w, pill.size.height);
        if (!selected && IsSelectedItem(b)) selected = b;
        [bar bringSubviewToFront:b];
    }

    UIView *lens = [bar viewWithTag:kLensTag];
    if (![P() boolForKey:@"lens"] || !selected) { lens.hidden = YES; return; }
    if (!lens) {
        lens = [UIView new]; lens.tag = kLensTag; lens.userInteractionEnabled = NO;
        lens.backgroundColor = [UIColor colorWithWhite:1 alpha:0.22];
        lens.layer.borderWidth = 0.8; lens.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.35].CGColor;
        [bar insertSubview:lens aboveSubview:glass];
    }
    lens.hidden = NO;
    CGRect target = CGRectInset(selected.frame, 2, 5);
    BOOL first = CGRectIsEmpty(lens.frame);
    void (^set)(void) = ^{ lens.frame = target; lens.layer.cornerRadius = target.size.height / 2; };
    if (first) set();
    else [UIView animateWithDuration:0.45 delay:0 usingSpringWithDamping:0.7 initialSpringVelocity:0.6
                            options:UIViewAnimationOptionAllowUserInteraction animations:set completion:nil];
}

// انستقرام
%hook IGTabBar
- (void)layoutSubviews {
    %orig;
    if ([P() boolForKey:@"enabled"]) ApplyGlass((UIView *)self);
}
%end

// يوتيوب (Pivot Bar = البار السفلي)
%hook YTPivotBarView
- (void)layoutSubviews {
    %orig;
    if ([P() boolForKey:@"enabled"]) ApplyGlass((UIView *)self);
}
%end
