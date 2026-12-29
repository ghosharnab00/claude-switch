// Claude Switch: a menu bar button for changing the Claude desktop account.
// cc-same does the work: it keeps each account's sign-in, keeps the Code sessions identical
// across accounts, and restarts Claude on the chosen one. Claude.app is never modified.
import AppKit

let home = FileManager.default.homeDirectoryForCurrentUser
let ccSame: URL = {
    let places = [".local/bin/cc-same", ".cargo/bin/cc-same"].map { home.appendingPathComponent($0).path }
        + ["/opt/homebrew/bin/cc-same", "/usr/local/bin/cc-same"]
    let found = places.first { FileManager.default.isExecutableFile(atPath: $0) }
    return URL(fileURLWithPath: found ?? places[0])
}()

struct Account: Decodable {
    let number: Int
    let email: String
    let alias: String?
    let signedIn: Bool
    let switchable: Bool
    let stale: Bool

    var label: String { alias ?? email }
    /// Short name for the menu bar: the alias, else the mail domain, such as "gmail".
    var short: String { alias ?? String(email.split(separator: "@").last?.split(separator: ".").first ?? "") }

    /// What clicking this account runs. nil = already on it.
    var action: [String]? {
        if signedIn { return nil }
        if switchable && !stale { return ["switch", String(number)] }
        return ["add"]  // no kept sign-in yet: Claude reopens signed out, you sign in once
    }
}

struct AccountList: Decodable { let accounts: [Account] }

/// Runs cc-same with a clean environment and returns its exit code and output.
func run(_ arguments: [String]) -> (code: Int32, out: Data, err: String) {
    let p = Process()
    p.executableURL = ccSame
    p.arguments = arguments
    let env = ProcessInfo.processInfo.environment
    p.environment = env.filter { ["HOME", "USER", "LOGNAME", "PATH", "TMPDIR", "LANG"].contains($0.key) }
    p.standardInput = FileHandle.nullDevice
    let out = Pipe(), err = Pipe()
    p.standardOutput = out
    p.standardError = err
    do { try p.run() } catch { return (-1, Data(), error.localizedDescription) }
    let o = out.fileHandleForReading.readDataToEndOfFile()
    let e = err.fileHandleForReading.readDataToEndOfFile()
    p.waitUntilExit()
    return (p.terminationStatus, o, String(decoding: e, as: UTF8.self))
}

func loadAccounts() -> [Account]? {
    let r = run(["accounts", "--json"])
    guard r.code == 0 else { return nil }
    return (try? JSONDecoder().decode(AccountList.self, from: r.out))?.accounts
}

// MARK: - Menu bar

final class Switcher: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    var accounts: [Account] = []
    var answering = true
    var busy = false

    func applicationDidFinishLaunching(_ n: Notification) {
        item.button?.image = NSImage(systemSymbolName: "person.2.circle", accessibilityDescription: "Claude accounts")
        item.button?.imagePosition = .imageLeading
        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu
        refreshTitle()
        Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in self?.refreshTitle() }
    }

    func refreshTitle() {
        let loaded = loadAccounts()
        answering = loaded != nil
        accounts = loaded ?? []
        let current = accounts.first(where: { $0.signedIn })
        item.button?.title = busy ? " switching…" : current.map { " " + $0.short } ?? ""
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        refreshTitle()
        menu.removeAllItems()
        if accounts.isEmpty {
            menu.addItem(NSMenuItem(title: answering ? "No account yet: sign in to Claude" : "cc-same is not answering", action: nil, keyEquivalent: ""))
        }
        for (i, a) in accounts.enumerated() {
            let hint = a.signedIn || a.action?.first == "switch" ? "" : "  (sign in once)"
            let m = entry(a.label + hint, busy || a.signedIn ? nil : #selector(pick(_:)), i, key: i < 9 ? "\(i + 1)" : "")
            m.state = a.signedIn ? .on : .off
            menu.addItem(m)
        }
        menu.addItem(.separator())
        menu.addItem(entry("Add another account…", busy ? nil : #selector(addAccount), 0))
        menu.addItem(.separator())
        menu.addItem(entry("Quit Claude Switch", #selector(quit), 0))
    }

    func entry(_ title: String, _ action: Selector?, _ tag: Int, key: String = "") -> NSMenuItem {
        let m = NSMenuItem(title: title, action: action, keyEquivalent: key)
        m.keyEquivalentModifierMask = []
        m.target = self
        m.tag = tag
        return m
    }

    @objc func pick(_ sender: NSMenuItem) {
        let a = accounts[sender.tag]
        guard let action = a.action else { return }
        if action.first == "add" {
            start(action, "Sign in to \(a.label)",
                  "Claude will close and reopen signed out. Sign in as \(a.email) once; after that this button switches straight to it.")
        } else {
            start(action, "Switch to \(a.label)?", "Claude will close and reopen on this account.")
        }
    }

    @objc func addAccount() {
        start(["add"], "Add another account", "Claude will close and reopen signed out. Your current account is kept.")
    }

    func start(_ arguments: [String], _ title: String, _ text: String) {
        NSApp.activate(ignoringOtherApps: true)
        let a = NSAlert()
        a.messageText = title
        a.informativeText = text + "\n\nAnything still running in Claude will stop."
        a.addButton(withTitle: "Continue")
        a.addButton(withTitle: "Cancel")
        guard a.runModal() == .alertFirstButtonReturn else { return }
        busy = true
        item.button?.title = " switching…"
        DispatchQueue.global().async {
            let r = run(arguments)
            DispatchQueue.main.async {
                self.busy = false
                self.refreshTitle()
                if r.code != 0 {
                    self.alert("That did not work", r.err.isEmpty ? String(decoding: r.out, as: UTF8.self) : r.err)
                }
            }
        }
    }

    @objc func quit() { NSApp.terminate(nil) }

    func alert(_ title: String, _ text: String) {
        NSApp.activate(ignoringOtherApps: true)
        let a = NSAlert()
        a.messageText = title
        a.informativeText = text
        a.runModal()
    }
}

// MARK: - Entry point
// --list shows the accounts and what a click would run, without running it.

if CommandLine.arguments.dropFirst().first == "--list" {
    guard let accounts = loadAccounts() else { print("cc-same is not answering"); exit(1) }
    for a in accounts {
        let click = a.action.map { "click runs: cc-same " + $0.joined(separator: " ") } ?? "current account"
        print("\(a.number)\t\(a.label)\t\(a.short)\t\(click)")
    }
    exit(0)
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = Switcher()
app.delegate = delegate
app.run()
