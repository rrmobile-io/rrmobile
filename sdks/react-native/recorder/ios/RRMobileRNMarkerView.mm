#import "RRMobileRNMarkerView.h"

#import "RRMobileRNSwift.h"

#import <react/renderer/components/RRMobileReactNativeRecorderSpec/ComponentDescriptors.h>
#import <react/renderer/components/RRMobileReactNativeRecorderSpec/Props.h>
#import <react/renderer/components/RRMobileReactNativeRecorderSpec/RCTComponentViewHelpers.h>

using namespace facebook::react;

@interface RRMobileRNMarkerView () <RCTRRMobileMarkerViewViewProtocol>
@end

// The view carries its marker as a UIKit view of the iOS SDK does: the word in rrClass, which holds
// for everything inside it (specs/platforms/react-native.md, "Markers", rule 2).
@implementation RRMobileRNMarkerView

+ (ComponentDescriptorProvider)componentDescriptorProvider
{
  return concreteComponentDescriptorProvider<RRMobileMarkerViewComponentDescriptor>();
}

- (instancetype)initWithFrame:(CGRect)frame
{
  if (self = [super initWithFrame:frame]) {
    static const auto defaultProps = std::make_shared<const RRMobileMarkerViewProps>();
    _props = defaultProps;
  }
  return self;
}

- (void)updateProps:(const Props::Shared &)props oldProps:(const Props::Shared &)oldProps
{
  const auto &newProps = *std::static_pointer_cast<const RRMobileMarkerViewProps>(props);
  NSString *marker = [NSString stringWithUTF8String:newProps.marker.c_str()];
  [RRMobileRNRecorderBridge setMarker:marker onView:self];
  [super updateProps:props oldProps:oldProps];
}

- (void)prepareForRecycle
{
  [super prepareForRecycle];
  [RRMobileRNRecorderBridge setMarker:nil onView:self];
}

@end
