import BackgroundTasks
import Foundation
import WidgetKit

/// Schedules periodic widget timeline reloads while the app is not in the foreground.
enum WidgetBackgroundRefresh {
    static let taskIdentifier = "com.peblarcontrol.app.widget-timeline-refresh"
    private static let refreshInterval: TimeInterval = 15 * 60

    static func register() {
        BGTaskScheduler.shared.register(forTaskWithIdentifier: taskIdentifier, using: nil) { task in
            handle(task: task as! BGAppRefreshTask)
        }
    }

    static func schedule() {
        let request = BGAppRefreshTaskRequest(identifier: taskIdentifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: refreshInterval)
        do {
            try BGTaskScheduler.shared.submit(request)
        } catch {
            // Already scheduled or denied — ignore.
        }
    }

    private static func handle(task: BGAppRefreshTask) {
        schedule()
        let lock = NSLock()
        var completed = false
        func complete(success: Bool) {
            lock.lock()
            defer { lock.unlock() }
            guard !completed else { return }
            completed = true
            task.setTaskCompleted(success: success)
        }
        task.expirationHandler = {
            complete(success: false)
        }
        WidgetCenter.shared.reloadAllTimelines()
        complete(success: true)
    }
}
