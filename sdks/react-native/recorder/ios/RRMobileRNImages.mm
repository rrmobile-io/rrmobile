// The address of each React Native image, for the iOS SDK (feature spec 010, rule 19).
//
// React Native's image component view keeps the source it loads in its C++ state, which the iOS
// SDK, in Swift, cannot read. Each time React Native gives the view a new state, this reads the
// source's address and puts it on the view's UIImageView with the iOS SDK's image URL marker, which
// records the picture by its URL. When React Native puts the view aside for another image, the
// marker comes off.

#import <objc/runtime.h>

#import <React/RCTImageComponentView.h>
#import <react/renderer/components/image/ImageShadowNode.h>

#import "RRMobileRNSwift.h"

using namespace facebook::react;

// The address of the image `view` shows, from its state, or nil. The state is the view's own ivar,
// found by its name and read with this build's own headers of React Native.
static NSString *RRMobileRNImageAddress(RCTImageComponentView *view)
{
  static Ivar stateIvar = class_getInstanceVariable([RCTImageComponentView class], "_state");
  if (stateIvar == nullptr) {
    return nil;
  }
  const auto &state = *reinterpret_cast<const ImageShadowNode::ConcreteState::Shared *>(
      reinterpret_cast<const char *>((__bridge const void *)view) + ivar_getOffset(stateIvar));
  if (!state) {
    return nil;
  }
  const auto &uri = state->getData().getImageSource().uri;
  return uri.empty() ? nil : [NSString stringWithUTF8String:uri.c_str()];
}

@implementation RCTImageComponentView (RRMobileImageAddress)

- (void)rrmobile_updateState:(const State::Shared &)state oldState:(const State::Shared &)oldState
{
  [self rrmobile_updateState:state oldState:oldState];
  [RRMobileRNRecorderBridge setImageUrl:RRMobileRNImageAddress(self) onImageView:_imageView];
}

- (void)rrmobile_prepareForRecycle
{
  [self rrmobile_prepareForRecycle];
  [RRMobileRNRecorderBridge setImageUrl:nil onImageView:_imageView];
}

@end

@interface RRMobileRNImages : NSObject
@end

@implementation RRMobileRNImages

// Each method runs React Native's own first, then reads the address. Done once, as the app loads,
// so that the images on the first screen have their address too.
+ (void)load
{
  static dispatch_once_t once;
  dispatch_once(&once, ^{
    Class type = [RCTImageComponentView class];
    const SEL pairs[][2] = {
        {@selector(updateState:oldState:), @selector(rrmobile_updateState:oldState:)},
        {@selector(prepareForRecycle), @selector(rrmobile_prepareForRecycle)},
    };
    for (const auto &pair : pairs) {
      Method original = class_getInstanceMethod(type, pair[0]);
      Method added = class_getInstanceMethod(type, pair[1]);
      if (original == nullptr || added == nullptr) {
        continue;
      }
      // A method the class only inherits is added to it first, so that the swap changes this class alone.
      if (class_addMethod(type, pair[0], method_getImplementation(added), method_getTypeEncoding(added))) {
        class_replaceMethod(type, pair[1], method_getImplementation(original), method_getTypeEncoding(original));
      } else {
        method_exchangeImplementations(original, added);
      }
    }
  });
}

@end
