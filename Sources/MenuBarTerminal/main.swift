import AppKit
import OSLog
import PopupUI

let lifecycleLog = Logger(subsystem: "local.menubarterminal.app", category: "Lifecycle")
lifecycleLog.notice("Application process entered main")
let app = NSApplication.shared
let controller = AppController()
app.delegate = controller
app.run()
