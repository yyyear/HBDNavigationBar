//
//  HBDNavigationBarTests.m
//  HBDNavigationBarTests
//
//  Created by listenzz@163.com on 03/23/2018.
//  Copyright (c) 2018 listenzz@163.com. All rights reserved.
//

@import XCTest;
#import <HBDNavigationBar/HBDNavigationBar.h>
#import <HBDNavigationBar/HBDNavigationController.h>
#import <HBDNavigationBar/UIViewController+HBD.h>

@interface Tests : XCTestCase

@end

@implementation Tests

- (void)testBackgroundFollowsNavigationBarBounds {
    HBDNavigationBar *bar = [[HBDNavigationBar alloc] initWithFrame:CGRectMake(0, 0, 466, 56)];
    UIImage *image = [UIImage systemImageNamed:@"circle.fill"];
    [bar setBackgroundImage:image forBarMetrics:UIBarMetricsDefault];

    for (NSNumber *width in @[@466, @669]) {
        bar.bounds = CGRectMake(0, 0, width.doubleValue, 56);
        [bar setNeedsLayout];
        [bar layoutIfNeeded];
        UIView *background = bar.hbd_backgroundView;
        XCTAssertEqual(bar.backgroundImageView.superview, background);
        XCTAssertEqual(bar.backgroundImageView.image, image);
        XCTAssertTrue(CGRectEqualToRect(bar.backgroundImageView.frame, background.bounds));
        XCTAssertEqualWithAccuracy(CGRectGetMaxY(bar.shadowImageView.frame), CGRectGetMaxY(background.bounds), 0.01);
    }
}

- (void)testHiddenBarRestoresAdditionalSafeAreaInsets {
    UIViewController *root = [[UIViewController alloc] init];
    HBDNavigationController *nav = [[HBDNavigationController alloc] initWithRootViewController:root];
    nav.view.frame = CGRectMake(0, 0, 466, 678);
    [nav.view layoutIfNeeded];
    HBDNavigationBar *bar = (HBDNavigationBar *)nav.navigationBar;
    XCTAssertGreaterThan(CGRectGetHeight(bar.bounds), 0);
    UIEdgeInsets insets = UIEdgeInsetsMake(8, 12, 16, 20);
    root.additionalSafeAreaInsets = insets;

    root.hbd_barHidden = YES;
    [root hbd_setNeedsUpdateNavigationBar];
    XCTAssertEqualWithAccuracy(root.additionalSafeAreaInsets.top, insets.top - CGRectGetHeight(bar.bounds), 0.01);
    XCTAssertEqual(root.additionalSafeAreaInsets.right, insets.right);
    XCTAssertNil([bar hitTest:CGPointMake(1, 1) withEvent:nil]);
    [root hbd_setNeedsUpdateNavigationBar];
    XCTAssertEqualWithAccuracy(root.additionalSafeAreaInsets.top, insets.top - CGRectGetHeight(bar.bounds), 0.01);

    root.hbd_barHidden = NO;
    [root hbd_setNeedsUpdateNavigationBar];
    XCTAssertTrue(UIEdgeInsetsEqualToEdgeInsets(root.additionalSafeAreaInsets, insets));
}

- (void)testBarAlphaUpdatesTintAndImageWithoutFadingNavigationItems {
    UIViewController *root = [[UIViewController alloc] init];
    root.hbd_barTintColor = UIColor.redColor;
    root.title = @"Title";
    UIBarButtonItem *button = [[UIBarButtonItem alloc] initWithTitle:@"Action"
                                                            style:UIBarButtonItemStylePlain
                                                           target:nil
                                                           action:nil];
    root.navigationItem.rightBarButtonItem = button;
    HBDNavigationController *nav = [[HBDNavigationController alloc] initWithRootViewController:root];
    nav.view.frame = CGRectMake(0, 0, 466, 678);
    [nav.view layoutIfNeeded];
    HBDNavigationBar *bar = (HBDNavigationBar *)nav.navigationBar;

    for (NSNumber *value in @[@0.5, @0, @1]) {
        CGFloat alpha = value.doubleValue;
        root.hbd_barAlpha = alpha;
        [root hbd_setNeedsUpdateNavigationBar];
        if (@available(iOS 27.0, *)) {
            XCTAssertEqual(bar.fakeView.alpha, 1);
            XCTAssertEqualWithAccuracy(bar.fakeView.contentView.alpha, alpha, 0.001);
            if (alpha == 0) {
                XCTAssertNil(bar.fakeView.effect);
            } else if (alpha == 1) {
                XCTAssertNotNil(bar.fakeView.effect);
            }
        } else {
            XCTAssertEqualWithAccuracy(bar.fakeView.alpha, alpha, 0.001);
        }
        XCTAssertEqualWithAccuracy(bar.shadowImageView.alpha, alpha, 0.001);
        XCTAssertEqual(bar.alpha, 1);
        XCTAssertEqualObjects(bar.topItem.title, @"Title");
        XCTAssertEqual(bar.topItem.rightBarButtonItem, button);
    }

    UIImage *image = [UIImage systemImageNamed:@"circle.fill"];
    root.hbd_barImage = image;
    root.hbd_barAlpha = 0.5;
    [root hbd_setNeedsUpdateNavigationBar];
    XCTAssertEqual(bar.backgroundImageView.image, image);
    XCTAssertEqualWithAccuracy(bar.backgroundImageView.alpha, 0.5, 0.001);
    XCTAssertEqual(bar.fakeView.alpha * bar.fakeView.contentView.alpha, 0);
}

- (void)testTopScrollEdgeEffectFollowsBarAlphaOnIOS27 {
    if (@available(iOS 27.0, *)) {
        UIViewController *page = [UIViewController new];
        UIView *content = [UIView new];
        UIScrollView *scrollView = [UIScrollView new];
        [page.view addSubview:content];
        [content addSubview:scrollView];
        page.hbd_barAlpha = 0.01;
        page.hbd_barHidden = YES;

        HBDNavigationController *nav = [[HBDNavigationController alloc] initWithRootViewController:page];
        nav.view.frame = CGRectMake(0, 0, 466, 678);
        [nav.view layoutIfNeeded];
        XCTAssertTrue(scrollView.topEdgeEffect.hidden);
        XCTAssertFalse(scrollView.bottomEdgeEffect.hidden);

        page.hbd_barHidden = NO;
        [page hbd_setNeedsUpdateNavigationBar];
        XCTAssertTrue(scrollView.topEdgeEffect.hidden);
        XCTAssertEqualWithAccuracy(page.hbd_barAlpha, 0.01, 0.001);

        page.hbd_barAlpha = 1;
        [page hbd_setNeedsUpdateNavigationBar];
        XCTAssertFalse(scrollView.topEdgeEffect.hidden);

        page.hbd_barHidden = YES;
        [page hbd_setNeedsUpdateNavigationBar];
        XCTAssertTrue(scrollView.topEdgeEffect.hidden);

        page.hbd_barHidden = NO;
        [page hbd_setNeedsUpdateNavigationBar];
        XCTAssertFalse(scrollView.topEdgeEffect.hidden);

        scrollView.topEdgeEffect.hidden = YES;
        page.hbd_barHidden = YES;
        [page hbd_setNeedsUpdateNavigationBar];
        page.hbd_barHidden = NO;
        [page hbd_setNeedsUpdateNavigationBar];
        XCTAssertTrue(scrollView.topEdgeEffect.hidden);
    }
}

@end

