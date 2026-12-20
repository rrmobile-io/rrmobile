// Catalog row PLC-01: a UILabel of the app's own, used from TypeScript as DemoNativeLabel. Its
// props come from the C++ types codegen wrote from src/native/DemoNativeLabelNativeComponent.ts.

#import <React/RCTConversions.h>
#import <React/RCTViewComponentView.h>
#import <react/renderer/components/RRMobileDemoSpec/ComponentDescriptors.h>
#import <react/renderer/components/RRMobileDemoSpec/Props.h>

using namespace facebook::react;

@interface DemoNativeLabelComponentView : RCTViewComponentView
@end

@implementation DemoNativeLabelComponentView {
  UILabel *_label;
}

+ (ComponentDescriptorProvider)componentDescriptorProvider
{
  return concreteComponentDescriptorProvider<DemoNativeLabelComponentDescriptor>();
}

- (instancetype)initWithFrame:(CGRect)frame
{
  if (self = [super initWithFrame:frame]) {
    static const auto defaultProps = std::make_shared<const DemoNativeLabelProps>();
    _props = defaultProps;
    _label = [UILabel new];
    _label.numberOfLines = 2;
    _label.font = [UIFont systemFontOfSize:16];
    self.contentView = _label;
  }
  return self;
}

- (void)updateProps:(const Props::Shared &)props oldProps:(const Props::Shared &)oldProps
{
  const auto &newProps = *std::static_pointer_cast<const DemoNativeLabelProps>(props);
  _label.text = [NSString stringWithUTF8String:newProps.text.c_str()];
  _label.textColor = RCTUIColorFromSharedColor(newProps.textColor) ?: UIColor.labelColor;
  _label.font = [UIFont systemFontOfSize:newProps.fontSize > 0 ? newProps.fontSize : 16];
  [super updateProps:props oldProps:oldProps];
}

@end
