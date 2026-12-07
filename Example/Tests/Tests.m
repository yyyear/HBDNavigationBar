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

@end

