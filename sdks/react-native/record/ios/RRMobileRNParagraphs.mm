// How each React Native <Text> lays out its text, for the iOS SDK (feature spec 010, rule 9).
//
// The iOS SDK reads a paragraph's text and its attributes from the view, and lays the text out again.
// The lines the text may take, where it is cut short and whether it shrinks to fit are props of the
// paragraph, in C++, which the iOS SDK, in Swift, cannot read. Each time React Native gives the view
// new props, this reads them and gives them to the view through the iOS SDK's `DrawnParagraph`.

#import <objc/runtime.h>

#import <React/RCTParagraphComponentView.h>
#import <react/renderer/components/text/ParagraphProps.h>

#import "RRMobileRNSwift.h"

using namespace facebook::react;

@implementation RCTParagraphComponentView (RRMobileDrawnParagraph)

- (void)rrmobile_updateProps:(const Props::Shared &)props oldProps:(const Props::Shared &)oldProps
{
  [self rrmobile_updateProps:props oldProps:oldProps];
  if (!props) {
    [RRMobileRNRecordBridge clearDrawnParagraphOn:self];
    return;
  }
  const auto &attributes = static_cast<const ParagraphProps &>(*props).paragraphAttributes;
  NSLineBreakMode truncation = NSLineBreakByClipping;
  switch (attributes.ellipsizeMode) {
    case EllipsizeMode::Clip:
      truncation = NSLineBreakByClipping;
      break;
    case EllipsizeMode::Head:
      truncation = NSLineBreakByTruncatingHead;
      break;
    case EllipsizeMode::Tail:
      truncation = NSLineBreakByTruncatingTail;
      break;
    case EllipsizeMode::Middle:
      truncation = NSLineBreakByTruncatingMiddle;
      break;
  }
  // A size or a scale the app did not set is no number.
  [RRMobileRNRecordBridge setDrawnParagraphOn:self
                                    lineLimit:attributes.maximumNumberOfLines
                                   truncation:truncation
                                 shrinksToFit:attributes.adjustsFontSizeToFit
                              minimumFontSize:(CGFloat)attributes.minimumFontSize
                             minimumFontScale:(CGFloat)attributes.minimumFontScale];
}

@end

@interface RRMobileRNParagraphs : NSObject
@end

@implementation RRMobileRNParagraphs

// React Native's method runs first, then the props are read. Done once, as the app loads.
+ (void)load
{
  static dispatch_once_t once;
  dispatch_once(&once, ^{
    Class type = [RCTParagraphComponentView class];
    SEL name = @selector(updateProps:oldProps:);
    Method original = class_getInstanceMethod(type, name);
    Method added = class_getInstanceMethod(type, @selector(rrmobile_updateProps:oldProps:));
    if (original == nullptr || added == nullptr) {
      return;
    }
    // A method the class only inherits is added to it first, so that the swap changes this class alone.
    if (class_addMethod(type, name, method_getImplementation(added), method_getTypeEncoding(added))) {
      class_replaceMethod(
          type,
          @selector(rrmobile_updateProps:oldProps:),
          method_getImplementation(original),
          method_getTypeEncoding(original));
    } else {
      method_exchangeImplementations(original, added);
    }
  });
}

@end
