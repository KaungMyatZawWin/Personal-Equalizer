#import <Foundation/Foundation.h>
@interface Engine : NSObject
- (void)setBass:(float)bass treble:(float)treble woofer:(float)woofer;
- (int)start;
- (BOOL)routeChanged;
- (void)stop;
@end
