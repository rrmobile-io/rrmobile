// What each React Native view draws in place of its layer's background, border and corners, for the
// iOS SDK (feature spec 010, rule 20).
//
// React Native draws a border that is not plain, a border with rounded corners, and an outline as
// pictures in layers of its own, and moves the background into a layer of its own shaped like the
// view. The iOS SDK reads none of them. Each time React Native draws a view's layers again, in
// `invalidateLayer`, this reads the view's background, border, corners and outline from its props and
// gives them to the view through the iOS SDK's `DrawnBox`.

#import <objc/runtime.h>

#import <React/RCTConversions.h>
#import <React/RCTViewComponentView.h>

#import "RRMobileRNSwift.h"

using namespace facebook::react;

// React Native's own method, which is not in its header. A release without it leaves this file idle.
@interface RCTViewComponentView (RRMobileReactNativePrivate)
- (void)invalidateLayer;
@end

@implementation RCTViewComponentView (RRMobileDrawnBox)

- (void)rrmobile_invalidateLayer
{
  [self rrmobile_invalidateLayer];
  if (!_props) {
    [RRMobileRNRecorderBridge clearDrawnBoxOn:self];
    return;
  }
  const auto &props = *_props;
  const auto metrics = props.resolveBorderMetrics(_layoutMetrics);
  const auto &widths = metrics.borderWidths;
  const auto &colors = metrics.borderColors;
  NSArray<NSNumber *> *borderWidths = @[ @(widths.top), @(widths.right), @(widths.bottom), @(widths.left) ];
  id (^color)(const SharedColor &) = ^id(const SharedColor &shared) {
    UIColor *resolved = RCTUIColorFromSharedColor(shared);
    return resolved ?: (id)[NSNull null];
  };
  NSArray *borderColors = @[ color(colors.top), color(colors.right), color(colors.bottom), color(colors.left) ];
  const bool bordered = widths.top > 0 || widths.right > 0 || widths.bottom > 0 || widths.left > 0;
  const auto &radii = metrics.borderRadii;
  NSArray<NSNumber *> *corners = @[
    @(radii.topLeft.horizontal), @(radii.topRight.horizontal), @(radii.bottomRight.horizontal),
    @(radii.bottomLeft.horizontal)
  ];
  const bool rounded = radii.topLeft.horizontal > 0 || radii.topRight.horizontal > 0 ||
      radii.bottomRight.horizontal > 0 || radii.bottomLeft.horizontal > 0;
  if (!bordered && !rounded && props.outlineWidth == 0) {
    // Nothing React Native draws apart: the view's own layer says it all.
    [RRMobileRNRecorderBridge clearDrawnBoxOn:self];
    return;
  }
  [RRMobileRNRecorderBridge setDrawnBoxOn:self
                               background:self.backgroundColor
                             borderWidths:borderWidths
                             borderColors:borderColors
                                    radii:corners
                             outlineWidth:(CGFloat)props.outlineWidth
                             outlineColor:RCTUIColorFromSharedColor(props.outlineColor)
                            outlineOffset:(CGFloat)props.outlineOffset];
}

@end

@interface RRMobileRNBoxes : NSObject
@end

@implementation RRMobileRNBoxes

// React Native's method runs first, then the box is read. Done once, as the app loads.
+ (void)load
{
  static dispatch_once_t once;
  dispatch_once(&once, ^{
    Class type = [RCTViewComponentView class];
    Method original = class_getInstanceMethod(type, @selector(invalidateLayer));
    Method added = class_getInstanceMethod(type, @selector(rrmobile_invalidateLayer));
    if (original == nullptr || added == nullptr) {
      return;
    }
    method_exchangeImplementations(original, added);
  });
}

@end
