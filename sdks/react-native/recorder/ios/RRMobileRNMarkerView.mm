#import "RRMobileRNMarkerView.h"

#import "RRMobileRNSwift.h"

#import <react/renderer/components/RRMobileReactNativeRecorderSpec/ComponentDescriptors.h>
#import <react/renderer/components/RRMobileReactNativeRecorderSpec/Props.h>
#import <react/renderer/components/RRMobileReactNativeRecorderSpec/RCTComponentViewHelpers.h>

using namespace facebook::react;

@interface RRMobileRNMarkerView () <RCTRRMobileMarkerViewViewProtocol>
@end

// The image views inside `view`. A marker inside with an address of its own keeps its image views.
static void RRMobileRNCollectImageViews(UIView *view, NSMutableArray<UIImageView *> *found)
{
  for (UIView *child in view.subviews) {
    if ([child isKindOfClass:[UIImageView class]]) {
      [found addObject:(UIImageView *)child];
    } else if ([child isKindOfClass:[RRMobileRNMarkerView class]] && ((RRMobileRNMarkerView *)child).imageUrl != nil) {
      continue;
    } else {
      RRMobileRNCollectImageViews(child, found);
    }
  }
}

// The view carries a privacy marker as a UIKit view of the iOS SDK does: the word in rrClass, which
// holds for everything inside it (specs/platforms/react-native.md, "Markers", rule 2). The address of
// `<RRImageUrl>` goes to the image views inside it, with the iOS SDK's image URL marker ("Image
// URLs", rules 4 and 5).
@implementation RRMobileRNMarkerView {
  // The image views this view gave its address to.
  NSHashTable<UIImageView *> *_marked;
  BOOL _markLater;
}

+ (ComponentDescriptorProvider)componentDescriptorProvider
{
  return concreteComponentDescriptorProvider<RRMobileMarkerViewComponentDescriptor>();
}

- (instancetype)initWithFrame:(CGRect)frame
{
  if (self = [super initWithFrame:frame]) {
    static const auto defaultProps = std::make_shared<const RRMobileMarkerViewProps>();
    _props = defaultProps;
    _marked = [NSHashTable weakObjectsHashTable];
  }
  return self;
}

- (void)updateProps:(const Props::Shared &)props oldProps:(const Props::Shared &)oldProps
{
  const auto &newProps = *std::static_pointer_cast<const RRMobileMarkerViewProps>(props);
  NSString *marker = [NSString stringWithUTF8String:newProps.marker.c_str()];
  [RRMobileRNRecorderBridge setMarker:marker onView:self];
  NSString *imageUrl = newProps.imageUrl.empty() ? nil : [NSString stringWithUTF8String:newProps.imageUrl.c_str()];
  [super updateProps:props oldProps:oldProps];
  if (imageUrl != _imageUrl && ![imageUrl isEqualToString:_imageUrl]) {
    _imageUrl = [imageUrl copy];
    [self markImages];
  }
}

- (void)mountChildComponentView:(UIView<RCTComponentViewProtocol> *)childComponentView index:(NSInteger)index
{
  [super mountChildComponentView:childComponentView index:index];
  [self imagesChanged];
}

- (void)unmountChildComponentView:(UIView<RCTComponentViewProtocol> *)childComponentView index:(NSInteger)index
{
  [super unmountChildComponentView:childComponentView index:index];
  [self imagesChanged];
}

- (void)prepareForRecycle
{
  [super prepareForRecycle];
  [RRMobileRNRecorderBridge setMarker:nil onView:self];
  _imageUrl = nil;
  [self markImages];
}

// A view of this view's own came or went. The image views are marked now, and once more after React
// Native has mounted the rest of what it is mounting, which may put views inside the new one.
- (void)imagesChanged
{
  if (_imageUrl == nil && _marked.count == 0) {
    return;
  }
  [self markImages];
  if (_markLater) {
    return;
  }
  _markLater = YES;
  __weak RRMobileRNMarkerView *weakSelf = self;
  dispatch_async(dispatch_get_main_queue(), ^{
    RRMobileRNMarkerView *strongSelf = weakSelf;
    if (strongSelf != nil) {
      strongSelf->_markLater = NO;
      [strongSelf markImages];
    }
  });
}

// Gives the address to every image view inside, and takes it off those that left or lost it.
- (void)markImages
{
  NSMutableArray<UIImageView *> *found = [NSMutableArray array];
  if (_imageUrl != nil) {
    RRMobileRNCollectImageViews(self, found);
  }
  for (UIImageView *image in _marked.allObjects) {
    if (![found containsObject:image]) {
      [RRMobileRNRecorderBridge setMarkerImageUrl:nil onImageView:image];
      [_marked removeObject:image];
    }
  }
  for (UIImageView *image in found) {
    [RRMobileRNRecorderBridge setMarkerImageUrl:_imageUrl onImageView:image];
    [_marked addObject:image];
  }
}

@end
