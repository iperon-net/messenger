//
//  BroadcastFinish.m
//  Broadcast Extension
//
//  Демонстрация экрана в звонке (docs/plans/27-screen-share.md).
//

#import "BroadcastFinish.h"

void FinishBroadcastWithoutError(RPBroadcastSampleHandler *handler) {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wnonnull"
  [handler finishBroadcastWithError:nil];
#pragma clang diagnostic pop
}
