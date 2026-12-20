// Catalog row PLC-01: the DemoCirclesView of NativeRows.swift, used from TypeScript as
// DemoNativeCircles. A tap on it sends onShift through the event emitter codegen wrote.

#import "NativeRows.h"

#import <React/RCTConversions.h>
#import <React/RCTViewComponentView.h>
#import <react/renderer/components/RRMobileDemoSpec/ComponentDescriptors.h>
#import <react/renderer/components/RRMobileDemoSpec/EventEmitters.h>
#import <react/renderer/components/RRMobileDemoSpec/Props.h>

using namespace facebook::react;

@interface DemoNativeCirclesComponentView : RCTViewComponentView
@end

@implementation DemoNativeCirclesComponentView {
  DemoCirclesView *_circles;
}

+ (ComponentDescriptorProvider)componentDescriptorProvider
{
  return concreteComponentDescriptorProvider<DemoNativeCirclesComponentDescriptor>();
}

- (instancetype)initWithFrame:(CGRect)frame
{
  if (self = [super initWithFrame:frame]) {
    static const auto defaultProps = std::make_shared<const DemoNativeCirclesProps>();
    _props = defaultProps;
    _circles = [[DemoCirclesView alloc] initWithFrame:self.bounds];
    __weak __typeof(self) weakSelf = self;
    _circles.onShift = ^(NSInteger shift) {
      [weakSelf sendShift:shift];
    };
    self.contentView = _circles;
  }
  return self;
}

- (void)sendShift:(NSInteger)shift
{
  if (!_eventEmitter) {
    return;
  }
  std::static_pointer_cast<const DemoNativeCirclesEventEmitter>(_eventEmitter)
      ->onShift(DemoNativeCirclesEventEmitter::OnShift{.shift = static_cast<int>(shift)});
}

- (void)updateProps:(const Props::Shared &)props oldProps:(const Props::Shared &)oldProps
{
  const auto &newProps = *std::static_pointer_cast<const DemoNativeCirclesProps>(props);
  NSMutableArray<UIColor *> *colors = [NSMutableArray new];
  for (const auto &color : newProps.colors) {
    UIColor *uiColor = RCTUIColorFromSharedColor(color);
    if (uiColor) {
      [colors addObject:uiColor];
    }
  }
  if (colors.count > 0) {
    _circles.colors = colors;
  }
  [super updateProps:props oldProps:oldProps];
}

- (void)prepareForRecycle
{
  [super prepareForRecycle];
  [_circles reset];
}

@end
