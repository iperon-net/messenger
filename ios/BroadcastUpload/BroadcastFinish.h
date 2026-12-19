//
//  BroadcastFinish.h
//  Broadcast Extension
//
//  Демонстрация экрана в звонке (docs/plans/27-screen-share.md). Образец —
//  LKObjCHelpers.finishBroadcastWithoutError из client-sdk-swift (LiveKit,
//  Apache-2.0); так же делает Telegram.
//

#import <Foundation/Foundation.h>
#import <ReplayKit/ReplayKit.h>

NS_ASSUME_NONNULL_BEGIN

/// Заканчивает трансляцию без сообщения об ошибке. У RPBroadcastSampleHandler
/// единственный способ закончить трансляцию самому — finishBroadcastWithError:,
/// и он показывает пользователю ошибку; с nil трансляция заканчивается тихо.
/// Поведение не документировано, но так делает client-sdk-swift (LiveKit):
/// https://stackoverflow.com/a/63402492
///
/// RPBroadcastSampleHandler с SDK iOS 27 объявлен устаревшим («No longer
/// supported», замена — ScreenCaptureKit, которой во flutter_webrtc 1.6.3 для
/// iOS нет): расширение продолжает работать, предупреждение компилятора снято.
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
void FinishBroadcastWithoutError(RPBroadcastSampleHandler *handler) NS_SWIFT_NAME(finishBroadcastWithoutError(_:));
#pragma clang diagnostic pop

NS_ASSUME_NONNULL_END
