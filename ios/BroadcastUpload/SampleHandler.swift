//
//  SampleHandler.swift
//  Broadcast Extension
//
//  Created by Alex-Dan Bumbu on 04.06.2021.
//
//  Расширение трансляции экрана в звонке (docs/plans/27-screen-share.md).
//  Скопировано из примера livekit_client 2.14.0 (example/ios/LiveKit Broadcast
//  Extension, Apache-2.0). Отличия от образца: App Group, имя логгера, подписка
//  на `iOS_BroadcastRequestStop` — по запросу приложения трансляция
//  заканчивается без ошибки, а не держится до разрыва сокета, — и таймер
//  подключения к сокету гаснет с концом трансляции.
//

import ReplayKit
import OSLog

let broadcastLogger = OSLog(subsystem: "net.iperon.messenger", category: "Broadcast")
private enum Constants {
    // App Group приложения и его расширений (Runner.entitlements, NotificationService.entitlements).
    static let appGroupIdentifier = "group.net.iperon.messenger"
}

class SampleHandler: RPBroadcastSampleHandler {

    private var clientConnection: SocketConnection?
    private var uploader: SampleUploader?

    /// Приложение попросило закончить трансляцию: разрыв сокета после этого — не ошибка.
    private var stopRequested = false

    /// Пробует подключиться к сокету приложения, пока не получится (см. [openConnection]).
    private var connectTimer: DispatchSourceTimer?

    var socketFilePath: String {
        let sharedContainer = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: Constants.appGroupIdentifier)
        return sharedContainer?.appendingPathComponent("rtc_SSFD").path ?? ""
    }

    override init() {
        super.init()
        if let connection = SocketConnection(filePath: socketFilePath) {
            clientConnection = connection
            setupConnection()

            uploader = SampleUploader(connection: connection)
        }
        os_log(.debug, log: broadcastLogger, "%{public}s", socketFilePath)
        observeRequestStop()
    }

    deinit {
        let center = CFNotificationCenterGetDarwinNotifyCenter()
        CFNotificationCenterRemoveObserver(center, Unmanaged.passUnretained(self).toOpaque(), CFNotificationName(DarwinNotification.broadcastRequestStop.rawValue as CFString), nil)
    }

    override func broadcastStarted(withSetupInfo setupInfo: [String: NSObject]?) {
        // User has requested to start the broadcast. Setup info from the UI extension can be supplied but optional.
        DarwinNotificationCenter.shared.postNotification(.broadcastStarted)
        openConnection()
    }

    override func broadcastPaused() {
        // User has requested to pause the broadcast. Samples will stop being delivered.
    }

    override func broadcastResumed() {
        // User has requested to resume the broadcast. Samples delivery will resume.
    }

    override func broadcastFinished() {
        // User has requested to finish the broadcast.
        DarwinNotificationCenter.shared.postNotification(.broadcastStopped)
        connectTimer?.cancel()
        connectTimer = nil
        clientConnection?.close()
    }

    override func processSampleBuffer(_ sampleBuffer: CMSampleBuffer, with sampleBufferType: RPSampleBufferType) {
        switch sampleBufferType {
        case RPSampleBufferType.video:
            uploader?.send(sample: sampleBuffer)
        default:
            break
        }
    }
}

private extension SampleHandler {

    func setupConnection() {
        clientConnection?.didClose = { [weak self] error in
            os_log(.debug, log: broadcastLogger, "client connection did close \(String(describing: error))")

            guard let self else { return }
            if self.stopRequested {
                // Трансляцию уже закончили по запросу приложения — без сообщения об ошибке.
                return
            }

            if let error = error {
                self.finishBroadcastWithError(error)
            } else {
                // the displayed failure message is more user friendly when using NSError instead of Error
                let screenSharingStopped = 10001
                let customError = NSError(domain: RPRecordingErrorDomain, code: screenSharingStopped, userInfo: [NSLocalizedDescriptionKey: "Screen sharing stopped"])
                self.finishBroadcastWithError(customError)
            }
        }
    }

    func openConnection() {
        // Приложение открывает сокет не сразу — ждём. Таймер держим в свойстве и
        // гасим с концом трансляции: иначе попытки шли бы до завершения процесса.
        connectTimer?.cancel()
        let queue = DispatchQueue(label: "broadcast.connectTimer")
        let timer = DispatchSource.makeTimerSource(queue: queue)
        connectTimer = timer
        timer.schedule(deadline: .now(), repeating: .milliseconds(100), leeway: .milliseconds(500))
        timer.setEventHandler { [weak self] in
            guard self?.clientConnection?.open() == true else {
                return
            }

            timer.cancel()
        }

        timer.resume()
    }

    /// Запрос приложения закончить трансляцию (`BroadcastManager.requestStop` в livekit_client).
    func observeRequestStop() {
        let center = CFNotificationCenterGetDarwinNotifyCenter()
        CFNotificationCenterAddObserver(center, Unmanaged.passUnretained(self).toOpaque(), { _, observer, _, _, _ in
            guard let observer else { return }
            SampleHandler.requestStop(Unmanaged<SampleHandler>.fromOpaque(observer).takeUnretainedValue())
        }, DarwinNotification.broadcastRequestStop.rawValue as CFString, nil, .deliverImmediately)
    }

    /// Заканчивает трансляцию. Останов шлём и сами: приложение должно увидеть
    /// `iOS_BroadcastStopped`, иначе трансляция считалась бы идущей (повтор из
    /// `broadcastFinished` безвреден — дорожки уже нет).
    private static func requestStop(_ handler: SampleHandler) {
        guard !handler.stopRequested else { return }
        handler.stopRequested = true
        DarwinNotificationCenter.shared.postNotification(.broadcastStopped)
        handler.connectTimer?.cancel()
        handler.connectTimer = nil
        handler.clientConnection?.close()
        finishBroadcastWithoutError(handler)
    }
}
