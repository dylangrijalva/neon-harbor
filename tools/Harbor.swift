// The app launches the installed GameMaker runner. Only the compiled game,
// the Rust server and original artwork are copied into the bundle.
import AppKit
import Darwin
import SystemConfiguration

let environment = ProcessInfo.processInfo.environment
let files = FileManager.default
let smoke = CommandLine.arguments.contains("--smoke")
let port = environment["PORT"] ?? environment["NH_TEST_PORT"] ?? "8787"
let runtime = URL(fileURLWithPath: environment["GM_RUNTIME"]
    ?? "/Users/Shared/GameMakerStudio2-LTS2026/Cache/runtimes/runtime-2026.1.1.30")
let runner = runtime.appendingPathComponent("mac/YoYo Runner.app/Contents/MacOS/Mac_Runner")
let resources = Bundle.main.resourceURL ?? Bundle.main.bundleURL
let game = resources.appendingPathComponent("NeonHarbor.vm.zip")
let server = resources.appendingPathComponent("harbor-server")

func workingDirectory() throws -> URL {
    let dist = Bundle.main.bundleURL.deletingLastPathComponent()
    let root = dist.deletingLastPathComponent()
    if dist.lastPathComponent == "dist" && files.fileExists(atPath: root.appendingPathComponent("Eastward-Multiplayer.yyp").path) {
        return root
    }
    let support = try files.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                appropriateFor: nil, create: true)
    let destination = support.appendingPathComponent("Neon Harbor", isDirectory: true)
    try files.createDirectory(at: destination, withIntermediateDirectories: true)
    return destination
}

// Mirrors the host:port encoding understood by nh_endpoint / network_socket_ws.
func address(_ raw: String) -> String? {
    let parts = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        .lowercased().split(separator: ":", omittingEmptySubsequences: false)
    guard parts.count == 1 || parts.count == 2, let host = parts.first, !host.isEmpty,
          host.count <= 90, host.utf8.allSatisfy({ (97...122).contains($0) || (48...57).contains($0) || $0 == 45 || $0 == 46 }),
          !host.split(separator: ".", omittingEmptySubsequences: false).contains(where: {
              $0.isEmpty || $0.first == "-" || $0.last == "-" || $0.count > 63
          }) else { return nil }
    let number = parts.count == 2 ? String(parts[1]) : "8787"
    guard let value = UInt16(number), value > 0, number.count <= 5, number.allSatisfy({ $0.isNumber }) else { return nil }
    if host.allSatisfy({ $0.isNumber || $0 == "." }) {
        let bytes = host.split(separator: ".")
        guard bytes.count == 4, bytes.allSatisfy({ UInt8($0) != nil }) else { return nil }
    }
    return "\(host):\(value)"
}

// Prefer the Mac's active Wi-Fi or Ethernet interface, even if a VPN also
// supplies a route. Loopback, virtual tunnels and link-local addresses are not
// useful as invitations to the other Macs on a home network.
func lanAddress() -> String? {
    let primary = (SCDynamicStoreCopyValue(nil, "State:/Network/Global/IPv4" as CFString)
                   as? [String:Any])?["PrimaryInterface"] as? String
    var list: UnsafeMutablePointer<ifaddrs>?
    guard getifaddrs(&list) == 0, let first = list else { return nil }
    defer { freeifaddrs(first) }
    var fallback: String?
    var current: UnsafeMutablePointer<ifaddrs>? = first
    while let pointer = current {
        let item = pointer.pointee
        current = item.ifa_next
        let name = String(cString: item.ifa_name)
        guard name.hasPrefix("en") || name.hasPrefix("bridge"),
              (Int32(item.ifa_flags) & IFF_UP) != 0, (Int32(item.ifa_flags) & IFF_RUNNING) != 0,
              let sa = item.ifa_addr, sa.pointee.sa_family == AF_INET else { continue }
        var buffer = [CChar](repeating: 0, count: Int(NI_MAXHOST))
        guard getnameinfo(sa, socklen_t(sa.pointee.sa_len), &buffer, socklen_t(buffer.count),
                          nil, 0, NI_NUMERICHOST) == 0 else { continue }
        let ip = String(cString: buffer)
        if ip.hasPrefix("169.254.") || ip.hasPrefix("127.") { continue }
        if name == primary { return "\(ip):\(port)" }
        if fallback == nil { fallback = "\(ip):\(port)" }
    }
    return fallback
}

enum Mode: Int { case local, lan, join }

final class Session {
    var child: Process?
    var host: Process?
    var starting = false
    var ending = false
    var running: () -> Void = {}
    var finished: (Int32) -> Void = { _ in }
    var error: (String) -> Void = { _ in }
    private var output: Pipe?
    private var directory: URL?
    private var signals: [DispatchSourceSignal] = []

    func start(_ mode: Mode, endpoint: String) {
        guard !starting, child == nil, host == nil else { return }
        guard files.isExecutableFile(atPath: runner.path) else {
            error("GameMaker LTS 2026 runtime 2026.1.1.30 is missing. Install it or set GM_RUNTIME to its directory.")
            return
        }
        guard files.fileExists(atPath: game.path) else {
            error("The compiled game is missing from this copy of Neon Harbor.")
            return
        }
        do { directory = try workingDirectory() }
        catch { self.error("Cannot open the save folder. " + error.localizedDescription); return }
        ending = false
        starting = true
        if mode == .join {
            openGame(endpoint)
            return
        }
        guard let p = UInt16(port), p > 0, p != 443 else {
            fail("Set PORT to an available non-TLS port, for example 8787.")
            return
        }
        let process = Process()
        let stream = Pipe()
        output = stream
        host = process
        process.executableURL = server
        process.currentDirectoryURL = directory
        var env = environment
        env["PORT"] = String(p)
        env["HOST"] = mode == .lan ? "0.0.0.0" : "127.0.0.1"
        env["DB_PATH"] = smoke ? ":memory:" : ".local/neon-harbor.sqlite"
        process.environment = env
        process.standardOutput = stream
        process.standardError = FileHandle.standardError
        // Wait for this child to bind successfully. A different process might
        // already be serving a valid /health endpoint on the same port.
        stream.fileHandleForReading.readabilityHandler = { [weak self, weak process] reader in
            let bytes = reader.availableData
            guard !bytes.isEmpty else { reader.readabilityHandler = nil; return }
            FileHandle.standardOutput.write(bytes)
            let line = String(decoding: bytes, as: UTF8.self)
            DispatchQueue.main.async {
                guard let self, let process, self.host === process, self.starting, process.isRunning else { return }
                self.banner += line
                if self.banner.contains("Neon Harbor listening on ") && self.banner.contains("\n") {
                    self.openGame("127.0.0.1:\(p)", advertise: mode == .lan ? endpoint : nil)
                }
            }
        }
        process.terminationHandler = { [weak self] stopped in
            DispatchQueue.main.async {
                guard let self, self.host === stopped, !self.ending else { return }
                self.fail("The server stopped. Check that port \(p) is available and the save folder is writable.")
            }
        }
        do {
            banner = ""
            try process.run()
            watchSignals()
            DispatchQueue.main.asyncAfter(deadline: .now() + 10) { [weak self, weak process] in
                guard let self, let process, self.host === process, self.starting else { return }
                self.fail("The server did not start in time. Try another port or check the save folder.")
            }
        } catch { fail("Could not start the bundled server. " + error.localizedDescription) }
    }

    private var banner = ""
    private func openGame(_ endpoint: String, advertise: String? = nil) {
        starting = false
        let gameProcess = Process()
        child = gameProcess
        gameProcess.executableURL = runner
        gameProcess.currentDirectoryURL = directory
        var args = ["-game", game.path, "--server=" + endpoint]
        if let advertised = advertise {
            // Keep the host's local profile on loopback but give invited peers
            // the reachable Wi-Fi or Ethernet address.
            args.append("--advertise=" + advertised)
            if smoke { FileHandle.standardOutput.write(Data("LAN \(advertised)\n".utf8)) }
        }
        if smoke {
            args.append(CommandLine.arguments.first(where: { $0.hasPrefix("--probe=") }) ?? "--probe=Tour")
        }
        gameProcess.arguments = args
        gameProcess.terminationHandler = { [weak self] process in
            DispatchQueue.main.async {
                guard let self, self.child === process, !self.ending else { return }
                self.stop()
                if process.terminationStatus != 0 && !smoke {
                    self.error("The GameMaker runner exited with status \(process.terminationStatus). Check the installed runtime.")
                } else {
                    self.finished(process.terminationStatus)
                }
            }
        }
        do {
            try gameProcess.run()
            watchSignals()
            running()
        } catch { fail("Could not start GameMaker. " + error.localizedDescription) }
    }

    private func fail(_ message: String) {
        stop()
        error(message)
    }

    private func watchSignals() {
        guard signals.isEmpty else { return }
        for code in [SIGINT, SIGTERM, SIGHUP] {
            signal(code, SIG_IGN)
            let source = DispatchSource.makeSignalSource(signal: code, queue: .main)
            source.setEventHandler { [weak self] in
                self?.stop()
                exit(128+code)
            }
            source.resume()
            signals.append(source)
        }
    }

    func stop() {
        ending = true
        starting = false
        for process in [child, host].compactMap({ $0 }) where process.isRunning {
            process.terminate()
            let deadline = Date().addingTimeInterval(2.0)
            while process.isRunning && Date() < deadline { Thread.sleep(forTimeInterval: 0.025) }
            if process.isRunning { kill(process.processIdentifier, SIGKILL) }
        }
        output?.fileHandleForReading.readabilityHandler = nil
        output = nil
        host = nil
        child = nil
    }
}

// The native window uses the same ink, enamel and raised lettering as the
// in-game title. Keep the AppKit controls for keyboard and VoiceOver access.
private func swatch(_ rgb: Int) -> NSColor {
    NSColor(srgbRed: CGFloat(rgb >> 16) / 255, green: CGFloat((rgb >> 8) & 255) / 255,
            blue: CGFloat(rgb & 255) / 255, alpha: 1)
}
let background = swatch(0x0c0e25)
let amber = swatch(0xfec367)
let sea = swatch(0x86e3b6)
let cream = swatch(0xfff6cb)

private let steel = swatch(0x2d4463)
private let navy = swatch(0x17254c)

private func face(_ rect: NSRect, _ color: NSColor, step: CGFloat = 4) {
    color.setFill()
    rect.insetBy(dx: step, dy: 0).fill()
    rect.insetBy(dx: 0, dy: step).fill()
    rect.insetBy(dx: step / 2, dy: step / 2).fill()
}

// Use native control tracking, shortcuts, focus rings and accessibility,
// with stepped enamel edges, brass screws and a pressed key position.
private func keycap(_ rect: NSRect, title: String, selected: Bool, pressed: Bool, enabled: Bool) {
    let trim = enabled ? (selected ? sea : amber) : steel
    let ink = selected && enabled ? background : (enabled ? cream : swatch(0x8ea4bc))
    let r = rect.integral.insetBy(dx: 2, dy: 2)
    face(r, steel)
    let active = r.offsetBy(dx: 0, dy: pressed ? 2 : 0).insetBy(dx: 1, dy: 2)
    face(active, trim)
    face(active.insetBy(dx: 1, dy: 1), selected && enabled ? (pressed ? swatch(0x6dafa3) : sea) : (pressed ? steel : navy))
    for x in [active.minX + 6, active.maxX - 9] {
        ink.setFill()
        NSRect(x: x, y: floor(active.midY)-1, width: 3, height: 3).fill()
    }
    let type: [NSAttributedString.Key:Any] = [.font: NSFont.monospacedSystemFont(ofSize: rect.height > 42 ? 15 : 12, weight: .semibold), .foregroundColor: ink]
    let text = title as NSString
    let size = text.size(withAttributes: type)
    text.draw(at: NSPoint(x: floor(active.midX - size.width / 2), y: floor(active.midY - size.height / 2)), withAttributes: type)
}

final class TicketButton: NSButton {
    override func draw(_ dirtyRect: NSRect) {
        keycap(bounds, title: title, selected: keyEquivalent == "\r", pressed: isHighlighted, enabled: isEnabled)
    }
}

final class PlatformSelector: NSSegmentedControl {
    override func draw(_ dirtyRect: NSRect) {
        let w = bounds.width / CGFloat(segmentCount)
        for i in 0..<segmentCount {
            let x = floor(w * CGFloat(i))
            let r = NSRect(x: x, y: 0, width: floor(w * CGFloat(i+1))-x, height: bounds.height)
            keycap(r, title: label(forSegment: i) ?? "", selected: selectedSegment == i, pressed: isHighlighted && selectedSegment == i, enabled: isEnabled)
        }
    }
}

final class Banner: NSView {
    private let street = NSImage(contentsOf: resources.appendingPathComponent("station.png"))
    private let signs = NSImage(contentsOf: resources.appendingPathComponent("interface.png"))
    override var isFlipped: Bool { true }
    override func draw(_ dirtyRect: NSRect) {
        NSGraphicsContext.current?.imageInterpolation = .none
        background.setFill()
        bounds.fill()
        face(NSRect(x: 20, y: 0, width: 486, height: 181), steel)
        face(NSRect(x: 22, y: 0, width: 482, height: 178), amber)
        // A 1:1 slice of Central Station. The large arch is centered on the clock.
        street?.draw(in: NSRect(x: 23, y: 0, width: 480, height: 175),
                     from: NSRect(x: 360, y: 145, width: 480, height: 175),
                     operation: .copy, fraction: 1, respectFlipped: true, hints: nil)
        // The launcher clock shows the same departure time as the marquee.
        background.setFill()
        NSRect(x: 263, y: 53, width: 1, height: 12).fill()
        for j in 0..<9 {
            NSRect(x: 263+j, y: 64+j/2, width: 1, height: 1).fill()
        }
        for x in [151, 372] {
            background.setFill()
            NSRect(x: x, y: 0, width: 4, height: 132).fill()
            for i in stride(from: 3, to: 131, by: 9) {
                amber.setFill()
                NSRect(x: x, y: i, width: 3, height: 4).fill()
                steel.setFill()
                NSRect(x: x + 1, y: i+1, width: 1, height: 2).fill()
            }
        }
        signs?.draw(in: NSRect(x: 87, y: 94, width: 352, height: 118),
                    from: NSRect(x: 0, y: 202, width: 352, height: 118),
                    operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
    }
}

final class Launcher: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private let session = Session()
    private let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 526, height: 474),
                                  styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView],
                                  backing: .buffered, defer: false)
    private let modes = PlatformSelector(labels: ["Play locally", "Host on LAN", "Join a friend"],
                                           trackingMode: .selectOne, target: nil, action: nil)
    private let descriptionText = NSTextField(wrappingLabelWithString: "")
    private let message = NSTextField(wrappingLabelWithString: "")
    private let field = NSTextField()
    private let fieldPanel = NSView()
    private let copy = TicketButton(title: "Copy address", target: nil, action: nil)
    private let start = TicketButton(title: "Play locally", target: nil, action: nil)
    private var invited = ""

    private var mode: Mode { Mode(rawValue: modes.selectedSegment) ?? .local }
    private func label(_ text: String, size: CGFloat, color: NSColor, weight: NSFont.Weight) -> NSTextField {
        let label = NSTextField(labelWithString: text)
        label.font = .monospacedSystemFont(ofSize: size, weight: weight)
        label.textColor = color
        return label
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let menu = NSMenu()
        let appItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "Quit Neon Harbor", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu
        menu.addItem(appItem)
        let edit = NSMenuItem()
        let editMenu = NSMenu(title: "Edit")
        for (title, selector, key) in [("Cut","cut:","x"), ("Copy","copy:","c"),
                                       ("Paste","paste:","v"), ("Select All","selectAll:","a")] {
            editMenu.addItem(withTitle: title, action: Selector(selector), keyEquivalent: key)
        }
        edit.submenu = editMenu
        menu.addItem(edit)
        NSApp.mainMenu = menu
        window.delegate = self
        window.title = "Neon Harbor"
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.appearance = NSAppearance(named: .darkAqua)
        window.backgroundColor = background
        window.isMovableByWindowBackground = true
        guard let panel = window.contentView else { return }
        panel.wantsLayer = true
        panel.layer?.backgroundColor = background.cgColor

        func add(_ view: NSView, _ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) {
            view.frame = NSRect(x: x, y: y, width: width, height: height)
            panel.addSubview(view)
        }
        add(Banner(),0,262,526,212)
        let route = label("TIDELINE RAILWAY", size: 9, color: sea, weight: .semibold)
        route.alignment = .center
        route.setAccessibilityLabel("Neon Harbor, The Tideline Railway")
        add(route, 202, 276, 122, 14)
        modes.selectedSegment = 0
        modes.selectedSegmentBezelColor = sea
        modes.controlSize = .large
        modes.segmentDistribution = .fillEqually
        modes.target = self
        modes.action = #selector(changeMode)
        add(modes,25,229,476,38)
        descriptionText.font = .systemFont(ofSize: 14)
        descriptionText.textColor = cream
        add(descriptionText,31,168,463,47)
        field.font = .monospacedSystemFont(ofSize: 15, weight: .medium)
        field.textColor = cream
        field.backgroundColor = navy
        field.isBezeled = false
        field.drawsBackground = true
        fieldPanel.wantsLayer = true
        fieldPanel.layer?.backgroundColor = navy.cgColor
        fieldPanel.layer?.borderColor = steel.cgColor
        fieldPanel.layer?.borderWidth = 2
        field.placeholderString = "Address or hostname, e.g. 192.168.1.42:8787"
        field.setAccessibilityLabel("Server address")
        field.controlSize = .large
        add(fieldPanel,29,123,468,38)
        add(field,39,131,448,22)
        copy.target = self
        copy.action = #selector(copyInvitation)
        copy.controlSize = .large
        add(copy,358,122,140,40)
        start.controlSize = .large
        start.bezelColor = sea
        start.font = .systemFont(ofSize: 16, weight: .semibold)
        start.keyEquivalent = "\r"
        start.target = self
        start.action = #selector(launch)
        add(start,25,61,476,49)
        message.font = .systemFont(ofSize: 12)
        message.textColor = sea
        add(message,31,9,464,44)
        changeMode()
        session.error = { [weak self] detail in
            guard let self else { return }
            self.window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            self.modes.isEnabled = true
            self.start.isEnabled = true
            self.message.textColor = amber
            self.message.stringValue = detail
        }
        session.running = { [weak self] in self?.window.orderOut(nil) }
        session.finished = { _ in NSApp.terminate(nil) }
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        // Developer snapshot of this window's own view tree. No screen capture
        // permission, microphone or network access is involved.
        if let path = environment["NH_LAUNCHER_SNAPSHOT"], CommandLine.arguments.contains("--snapshot") {
            if CommandLine.arguments.contains("--join-view") { modes.selectedSegment = Mode.join.rawValue }
            if CommandLine.arguments.contains("--host-view") { modes.selectedSegment = Mode.lan.rawValue }
            changeMode()
            if mode == .lan { field.stringValue = "192.0.2.31:8787" }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                panel.layoutSubtreeIfNeeded()
                guard let bmp = panel.bitmapImageRepForCachingDisplay(in: panel.bounds) else { exit(2) }
                panel.cacheDisplay(in: panel.bounds, to: bmp)
                guard let data = bmp.representation(using: .png, properties: [:]) else { exit(3) }
                do { try data.write(to: URL(fileURLWithPath: path), options: .atomic) }
                catch { exit(4) }
                NSApp.terminate(nil)
            }
        }
    }

    @objc private func changeMode() {
        message.stringValue = ""
        message.textColor = sea
        copy.isHidden = mode != .lan
        field.isEditable = mode == .join
        field.isSelectable = true
        fieldPanel.frame.size.width = mode == .lan ? 319 : 468
        field.frame.size.width = fieldPanel.frame.width - 20
        fieldPanel.layer?.borderColor = (mode == .join ? amber : steel).cgColor
        start.isEnabled = true
        copy.title = "Copy address"
        switch mode {
        case .local:
            start.title = "Start local game"
            descriptionText.stringValue = "Explore on this Mac. The server listens only on your Mac and closes when you leave the game."
            field.stringValue = "127.0.0.1:\(port)"
            message.stringValue = "Choose your name and character in the game."
        case .lan:
            start.title = "Start LAN host"
            descriptionText.stringValue = "Share this address with friends on your trusted network. Hosting listens on all network interfaces until you quit."
            field.stringValue = lanAddress() ?? "No active LAN address"
            start.isEnabled = field.stringValue.contains(":")
            copy.isEnabled = start.isEnabled
            message.stringValue = start.isEnabled ? "Allow incoming connections if macOS asks." : "Connect to Wi-Fi or Ethernet, then select Host on LAN again."
        case .join:
            start.title = "Open game and join"
            descriptionText.stringValue = "Enter the host's address. You can join the public world or enter a private room code in the game."
            field.stringValue = invited
            message.stringValue = "The default port is 8787. Use port 443 for a TLS server."
            window.makeFirstResponder(field)
        }
    }

    @objc private func copyInvitation() {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(field.stringValue, forType: .string)
        copy.title = "Copied"
    }

    @objc private func launch() {
        if mode == .lan && lanAddress() != field.stringValue {
            changeMode()
            message.stringValue = "Your network changed. Check the address before hosting."
            return
        }
        guard let endpoint = address(field.stringValue) else {
            message.textColor = amber
            message.stringValue = "Use an IPv4 address or hostname and a port from 1 to 65535."
            return
        }
        if mode == .join { invited = endpoint }
        message.textColor = sea
        message.stringValue = mode == .join ? "Opening the game…" : "Starting your server…"
        modes.isEnabled = false
        start.isEnabled = false
        session.start(mode, endpoint: endpoint)
    }

    func windowWillClose(_ notification: Notification) { NSApp.terminate(nil) }
    func applicationWillTerminate(_ notification: Notification) { session.stop() }
}

if smoke {
    let launch = Session()
    launch.error = { message in
        FileHandle.standardError.write(Data((message+"\n").utf8))
        exit(1)
    }
    launch.finished = { code in exit(code) }
    let lan = CommandLine.arguments.contains("--smoke-lan")
    if let option = CommandLine.arguments.first(where: { $0.hasPrefix("--connect=") }) {
        guard !lan, let host = address(String(option.dropFirst("--connect=".count))) else {
            launch.error("Use --connect=host:port without --smoke-lan to join an existing server.")
            exit(1)
        }
        launch.start(.join, endpoint: host)
    } else if lan {
        guard let host = lanAddress() else {
            launch.error("No active LAN address. Connect to Wi-Fi or Ethernet first.")
            exit(1)
        }
        launch.start(.lan, endpoint: host)
    } else {
        launch.start(.local, endpoint: "127.0.0.1:\(port)")
    }
    withExtendedLifetime(launch) { dispatchMain() }
} else {
    let app = NSApplication.shared
    let delegate = Launcher()
    app.setActivationPolicy(.regular)
    app.delegate = delegate
    app.run()
}
