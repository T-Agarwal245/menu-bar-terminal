import AppKit
import OSLog
import PopupUI
import Sparkle

let lifecycleLog = Logger(subsystem: "local.menubarterminal.app", category: "Lifecycle")
lifecycleLog.notice("Application process entered main")
let app = NSApplication.shared
let controller = AppController()
// Release builds carry the feed URL and the public signing key in Info.plist.
// Development builds without a public key skip the updater instead of showing errors.
let updater: SPUStandardUpdaterController?
if let key = Bundle.main.object(forInfoDictionaryKey: "SUPublicEDKey") as? String, !key.isEmpty,
   Bundle.main.object(forInfoDictionaryKey: "SUFeedURL") != nil {
    let standard = SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)
    updater = standard
    controller.checkForUpdates = { standard.checkForUpdates(nil) }
} else {
    updater = nil
    lifecycleLog.notice("Updates are off: this build has no Sparkle public key")
}
app.delegate = controller
app.run()
