#import <Foundation/Foundation.h>
#import <InttegroSpec/InttegroSpec.h>

NS_ASSUME_NONNULL_BEGIN

@interface InttegroModule : NativeInttegroSpecBase <NativeInttegroSpec>
/// Forward app or scene returns here before forwarding them to React Native Linking.
+ (BOOL)handleStripeReturn:(NSURL *)url;
@end

NS_ASSUME_NONNULL_END
