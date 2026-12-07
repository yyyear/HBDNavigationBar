//
//  HBDNavigationBar.m
//  HBDNavigationBar
//
//  Created by Listen on 2018/3/23.
//

#import "HBDNavigationBar.h"
#import <objc/runtime.h>

static CGFloat HBDHairlineWidthForView(UIView *view) {
    if (view.traitCollection.displayScale > 0) {
        return 1.f / view.traitCollection.displayScale;
    }
    return 1.f;
}

static void hbd_exchangeImplementations(Class class, SEL originalSelector, SEL swizzledSelector) {
    Method originalMethod = class_getInstanceMethod(class, originalSelector);
    Method swizzledMethod = class_getInstanceMethod(class, swizzledSelector);

    BOOL success = class_addMethod(class, originalSelector, method_getImplementation(swizzledMethod), method_getTypeEncoding(swizzledMethod));
    if (success) {
        class_replaceMethod(class, swizzledSelector, method_getImplementation(originalMethod), method_getTypeEncoding(originalMethod));
    } else {
        method_exchangeImplementations(originalMethod, swizzledMethod);
    }
}

//static UIView* findViewByName(UIView *view, NSString *name) {
//    NSString *viewName = [[[view classForCoder] description] stringByReplacingOccurrencesOfString:@"_" withString:@""];
//    if ([viewName isEqualToString:name]) {
//        return view;
//    }
//
//    UIView *v = nil;
//
//    if (view.subviews.count > 0) {
//        for (UIView *sub in view.subviews) {
//            v = findViewByName(sub, name);
//            if (v != nil) {
//                break;
//            }
//        }
//    }
//
//    return v;
//}

@interface HBDNavigationBar ()

@property(nonatomic, strong, readwrite) UIImageView *shadowImageView;
@property(nonatomic, strong, readwrite) UIVisualEffectView *fakeView;
@property(nonatomic, strong, readwrite) UIImageView *backgroundImageView;
@property(nonatomic, assign) BOOL hbd_contentHidden;

@end

@implementation HBDNavigationBar

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    if (self.hbd_contentHidden || !self.isUserInteractionEnabled || self.isHidden || self.alpha < 0.01) {
        return nil;
    }

    UIView *view = [super hitTest:point withEvent:event];
    NSString *viewName = [[[view classForCoder] description] stringByReplacingOccurrencesOfString:@"_" withString:@""];

    NSArray *array = @[@"UINavigationBarContentView", @"UIButtonBarStackView", @"UIKit.NavigationBarContentView", NSStringFromClass([self class])];
    if ([array containsObject:viewName]) {
        if (self.backgroundImageView.image) {
            if (self.backgroundImageView.alpha < 0.01) {
                return nil;
            }
        } else if (self.fakeView.alpha * self.fakeView.contentView.alpha < 0.01) {
            return nil;
        }
    }

    return view;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [self makeSureFakeView];
    if (self.hbd_contentHidden) {
        [self hbd_setContentHidden:YES];
    }
}

- (void)setBarTintColor:(UIColor *)barTintColor {
    self.fakeView.contentView.backgroundColor = barTintColor;
}

- (UIVisualEffectView *)fakeView {
    if (!_fakeView) {
        _fakeView = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleLight]];
        _fakeView.userInteractionEnabled = NO;
        [self setNeedsLayout];
    }
    return _fakeView;
}

- (UIImageView *)backgroundImageView {
    if (!_backgroundImageView) {
        _backgroundImageView = [[UIImageView alloc] init];
        _backgroundImageView.userInteractionEnabled = NO;
        _backgroundImageView.contentScaleFactor = 1;
        _backgroundImageView.contentMode = UIViewContentModeScaleToFill;
        [self setNeedsLayout];
    }
    return _backgroundImageView;
}

- (UILabel *)backButtonLabel {
    if (@available(iOS 26.0, *)) {
        return nil;
    }
    UIView *navigationBarContentView = [self hbd_contentView];
    __block UILabel *backButtonLabel = nil;
    [navigationBarContentView.subviews enumerateObjectsWithOptions:NSEnumerationReverse usingBlock:^(__kindof UIView *_Nonnull subview, NSUInteger idx, BOOL *_Nonnull stop) {
        if ([subview isKindOfClass:NSClassFromString(@"_UIButtonBarButton")]) {
            UIButton *titleButton = [subview valueForKeyPath:@"visualProvider.titleButton"];
            backButtonLabel = titleButton.titleLabel;
            *stop = YES;
        }
    }];
    return backButtonLabel;
}

- (void)hbd_setContentHidden:(BOOL)hidden {
    self.hbd_contentHidden = hidden;
    UIView *contentView = [self hbd_contentView];
    contentView.alpha = hidden ? 0.0 : 1.0;
}

- (UIView *)hbd_contentView {
    for (UIView *subview in self.subviews) {
        NSString *viewName = NSStringFromClass(subview.class);
        if ([viewName hasSuffix:@"NavigationBarContentView"]) {
            return subview;
        }
    }

    return nil;
}

- (void)setBackgroundImage:(UIImage *)backgroundImage forBarMetrics:(UIBarMetrics)barMetrics {
    self.backgroundImageView.image = backgroundImage;
}

- (UIView *)hbd_backgroundView {
    for (UIView *subview in self.subviews) {
        if ([NSStringFromClass(subview.class) hasSuffix:@"BarBackground"]) {
            return subview;
        }
    }
    return self;
}

- (void)setTranslucent:(BOOL)translucent {
    // prevent default behavior
    [super setTranslucent:YES];
}

- (void)setShadowImage:(UIImage *)shadowImage {
    self.shadowImageView.image = shadowImage;
    if (shadowImage) {
        self.shadowImageView.backgroundColor = nil;
    } else {
        self.shadowImageView.backgroundColor = [UIColor colorWithRed:0 green:0 blue:0 alpha:77.0 / 255];
    }
}

- (UIImageView *)shadowImageView {
    if (!_shadowImageView) {
        _shadowImageView = [[UIImageView alloc] init];
        _shadowImageView.userInteractionEnabled = NO;
        _shadowImageView.contentScaleFactor = 1;
        _shadowImageView.layer.allowsEdgeAntialiasing = YES;
        [self setNeedsLayout];
    }
    return _shadowImageView;
}

- (void)makeSureFakeView {
    UIView *background = self.hbd_backgroundView;
    if (self.fakeView.superview != background) {
        [background insertSubview:self.fakeView atIndex:0];
        [background insertSubview:self.backgroundImageView aboveSubview:self.fakeView];
        [background insertSubview:self.shadowImageView aboveSubview:self.backgroundImageView];
    }

    CGRect bounds = background.bounds;
    self.fakeView.frame = bounds;
    self.backgroundImageView.frame = bounds;
    CGFloat hairlineWidth = HBDHairlineWidthForView(self);
    self.shadowImageView.frame = CGRectMake(CGRectGetMinX(bounds), CGRectGetMaxY(bounds) - hairlineWidth,
                                            CGRectGetWidth(bounds), hairlineWidth);
}

@end


@implementation UILabel (NavigationBarTransition)

- (UIColor *)hbd_specifiedTextColor {
    return objc_getAssociatedObject(self, _cmd);
}

- (void)setHbd_specifiedTextColor:(UIColor *)color {
    objc_setAssociatedObject(self, @selector(hbd_specifiedTextColor), color, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

+ (void)load {
    if (@available(iOS 11, *)); else return;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        Class class = [self class];
        hbd_exchangeImplementations(class, @selector(setAttributedText:), @selector(hbd_setAttributedText:));
    });
}

- (void)hbd_setAttributedText:(NSAttributedString *)attributedText {
    if (self.hbd_specifiedTextColor) {
        NSMutableAttributedString *mutableAttributedText = [attributedText isKindOfClass:NSMutableAttributedString.class] ? attributedText : [attributedText mutableCopy];
        [mutableAttributedText addAttributes:@{NSForegroundColorAttributeName: self.hbd_specifiedTextColor} range:NSMakeRange(0, mutableAttributedText.length)];
        attributedText = mutableAttributedText;
    }
    [self hbd_setAttributedText:attributedText];
}


@end
