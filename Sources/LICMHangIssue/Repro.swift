import Foundation
#if canImport(UIKit)
import UIKit
#endif

@globalActor
public actor MyGlobalActor {
    public static let shared = MyGlobalActor()
}

/// MainActor-isolated class constructed across actor boundaries from MyGlobalActor.
@MainActor
public final class Waiter {
    public let names: [Notification.Name]
    public init(names: [Notification.Name]) {
        self.names = names
    }
    public func wait() async -> Result<Void, WaitError> {
        .success(())
    }
}

public enum WaitError: Error, Sendable {
    case taskCancelled
}

@MyGlobalActor
public final class LICMRepro {
    public enum State: Sendable { case foreground, background }
    private var state: State = .foreground

    public init() {}

    /// Release builds on Xcode 26.4 hang forever in the SIL LICM pass
    /// when the `[Notification.Name]` array literal sits inside the `while true` body.
    /// Hoisting the array out of the loop (see `startFixed()`) makes the compile finish.
    public func startHanging() {
#if canImport(UIKit)
        Task { @MyGlobalActor in
            while true {
                let waiter = await Waiter(names: [
                    UIScene.willEnterForegroundNotification,
                    UIScene.didEnterBackgroundNotification,
                    UIApplication.willEnterForegroundNotification,
                    UIApplication.didEnterBackgroundNotification,
                ])
                state = await UIApplication.shared.applicationState == .background ? .background : .foreground
                switch await waiter.wait() {
                case .failure(.taskCancelled): break
                case .success:
                    state = await UIApplication.shared.applicationState == .background ? .background : .foreground
                }
            }
        }
#endif
    }

    /// Same logic, but the array literal is hoisted out of the loop.
    /// Release builds succeed on Xcode 26.4.
    public func startFixed() {
#if canImport(UIKit)
        Task { @MyGlobalActor in
            let names: [Notification.Name] = [
                UIScene.willEnterForegroundNotification,
                UIScene.didEnterBackgroundNotification,
                UIApplication.willEnterForegroundNotification,
                UIApplication.didEnterBackgroundNotification,
            ]
            while true {
                let waiter = await Waiter(names: names)
                state = await UIApplication.shared.applicationState == .background ? .background : .foreground
                switch await waiter.wait() {
                case .failure(.taskCancelled): break
                case .success:
                    state = await UIApplication.shared.applicationState == .background ? .background : .foreground
                }
            }
        }
#endif
    }
}
