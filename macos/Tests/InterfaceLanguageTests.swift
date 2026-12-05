import AppKit
import Foundation

// Run with one case name: pickerChoices, choiceWritesOwnDomain,
// existingValueIsShown, restartNoticeFollowsChoice, relaunchWaitsThenOpens.
@main
struct InterfaceLanguageTests {
    static var failures = 0

    static func expect(_ condition: Bool, _ message: String) {
        if !condition {
            print("FAIL \(message)")
            failures += 1
        }
    }

    static func main() {
        vietkey_init(0)
        switch CommandLine.arguments.dropFirst().first {
        case "pickerChoices": pickerChoices()
        case "choiceWritesOwnDomain": choiceWritesOwnDomain()
        case "existingValueIsShown": existingValueIsShown()
        case "restartNoticeFollowsChoice": restartNoticeFollowsChoice()
        case "relaunchWaitsThenOpens": relaunchWaitsThenOpens()
        case "all":
            pickerChoices()
            choiceWritesOwnDomain()
            existingValueIsShown()
            restartNoticeFollowsChoice()
            relaunchWaitsThenOpens()
        default:
            print("usage: interface-language-tests <case>|all")
            exit(2)
        }
        if failures > 0 {
            exit(1)
        }
        print("interface language tests: all cases pass")
    }

    /// A throwaway preferences domain standing in for `dev.rustkey.app`.
    static func withDomain(_ body: (String) -> Void) {
        let domain = "dev.rustkey.language-tests.\(UUID().uuidString)"
        UserDefaults.standard.removePersistentDomain(forName: domain)
        body(domain)
        UserDefaults.standard.removePersistentDomain(forName: domain)
    }

    static func makeState(domain: String, running: String = "en") -> AppState {
        let suite = "dev.rustkey.language-tests.settings.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        return AppState(defaults: defaults, languageDomain: domain, runningLanguage: running)
    }

    static func storedLanguages(_ domain: String) -> Any? {
        UserDefaults.standard.persistentDomain(forName: domain)?["AppleLanguages"]
    }

    static func globalLanguages() -> [String]? {
        UserDefaults.standard.persistentDomain(forName: UserDefaults.globalDomain)?["AppleLanguages"] as? [String]
    }

    static func pickerChoices() {
        expect(InterfaceLanguage.allCases == [.system, .vietnamese, .english], "choices: \(InterfaceLanguage.allCases)")
        expect(InterfaceLanguage.vietnamese.title == "Tiếng Việt", "Vietnamese title: \(InterfaceLanguage.vietnamese.title)")
        expect(InterfaceLanguage.english.title == "English", "English title: \(InterfaceLanguage.english.title)")
        expect(InterfaceLanguage.system.title == "Follow macOS", "system title: \(InterfaceLanguage.system.title)")
        withDomain { domain in
            let state = makeState(domain: domain)
            expect(state.interfaceLanguage == .system, "nothing set reads as \(state.interfaceLanguage)")
        }
    }

    static func choiceWritesOwnDomain() {
        let global = globalLanguages()
        withDomain { domain in
            let state = makeState(domain: domain)
            state.setInterfaceLanguage(.vietnamese)
            expect(storedLanguages(domain) as? [String] == ["vi"], "Tiếng Việt stored \(String(describing: storedLanguages(domain)))")
            expect(state.interfaceLanguage == .vietnamese, "state after Tiếng Việt: \(state.interfaceLanguage)")
            state.setInterfaceLanguage(.english)
            expect(storedLanguages(domain) as? [String] == ["en"], "English stored \(String(describing: storedLanguages(domain)))")
            UserDefaults.standard.setPersistentDomain(
                ["AppleLanguages": ["en"], "other": "kept"], forName: domain
            )
            state.setInterfaceLanguage(.system)
            expect(storedLanguages(domain) == nil, "Follow macOS left \(String(describing: storedLanguages(domain)))")
            expect(UserDefaults.standard.persistentDomain(forName: domain)?["other"] as? String == "kept",
                   "Follow macOS dropped the domain's other keys")
            expect(state.interfaceLanguage == .system, "state after Follow macOS: \(state.interfaceLanguage)")
        }
        expect(globalLanguages() == global, "the global AppleLanguages changed: \(String(describing: globalLanguages()))")
        // No domain (a build without a bundle ID) writes nothing anywhere.
        let suite = "dev.rustkey.language-tests.settings.\(UUID().uuidString)"
        let state = AppState(defaults: UserDefaults(suiteName: suite)!, languageDomain: nil, runningLanguage: "en")
        state.setInterfaceLanguage(.vietnamese)
        expect(globalLanguages() == global, "a nil domain changed the global AppleLanguages")
        UserDefaults.standard.removePersistentDomain(forName: suite)
    }

    static func existingValueIsShown() {
        let cases: [(Any?, InterfaceLanguage)] = [
            (["vi"], .vietnamese),
            (["vi-VN"], .vietnamese),
            (["en-GB"], .english),
            (["en", "vi"], .english),
            (["fr"], .system),
            ([String](), .system),
            ("vi", .system),
            (nil, .system),
        ]
        for (stored, expected) in cases {
            withDomain { domain in
                if let stored {
                    UserDefaults.standard.setPersistentDomain(["AppleLanguages": stored], forName: domain)
                }
                let state = makeState(domain: domain)
                expect(state.interfaceLanguage == expected,
                       "\(String(describing: stored)) reads as \(state.interfaceLanguage), not \(expected)")
            }
        }
        expect(InterfaceLanguage(appleLanguages: ["vi"]) == .vietnamese, "the parser reads [\"vi\"] wrong")
    }

    static func restartNoticeFollowsChoice() {
        withDomain { domain in
            let state = makeState(domain: domain, running: "en")
            expect(!state.interfaceRestartNeeded(systemLanguages: ["en-US"]), "a restart is asked for with nothing changed")
            state.setInterfaceLanguage(.vietnamese)
            expect(state.interfaceRestartNeeded(systemLanguages: ["en-US"]), "Tiếng Việt on an English run asks no restart")
            state.setInterfaceLanguage(.english)
            expect(!state.interfaceRestartNeeded(systemLanguages: ["en-US"]), "back to English still asks a restart")
            state.setInterfaceLanguage(.system)
            expect(!state.interfaceRestartNeeded(systemLanguages: ["en-US"]), "Follow macOS on an English Mac asks a restart")
            expect(state.interfaceRestartNeeded(systemLanguages: ["vi-VN", "en-US"]), "Follow macOS on a Vietnamese Mac asks no restart")
            expect(state.interfaceRestartNeeded(systemLanguages: ["fr-FR"]) == false, "French falls back to English, needing no restart")
        }
        withDomain { domain in
            let state = makeState(domain: domain, running: "vi")
            state.setInterfaceLanguage(.vietnamese)
            expect(!state.interfaceRestartNeeded(systemLanguages: ["en-US"]), "Tiếng Việt on a Vietnamese run asks a restart")
            state.setInterfaceLanguage(.english)
            expect(state.interfaceRestartNeeded(systemLanguages: ["en-US"]), "English on a Vietnamese run asks no restart")
        }
        expect(RestartCopy.footer == "Restart Rustkey to change its language.", "footer: \(RestartCopy.footer)")
        expect(RestartCopy.button == "Restart Now", "button: \(RestartCopy.button)")
    }

    static func relaunchWaitsThenOpens() {
        let command = Relaunch.command(pid: 4242, bundlePath: "/Applications/Rust key's \"app\".app")
        expect(command.executable == "/bin/sh", "executable: \(command.executable)")
        expect(command.arguments.first == "-c", "arguments: \(command.arguments)")
        expect(command.arguments.suffix(2) == ["4242", "/Applications/Rust key's \"app\".app"],
               "the PID and path are not the last arguments: \(command.arguments)")
        expect(command.arguments.count == 5, "argument count: \(command.arguments)")
        expect(!command.arguments[1].contains("Rust key"), "the path is spliced into the script")

        // Run it for real: it waits for a live process, then "opens" a path with a quote and a space.
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("rustkey-relaunch-\(UUID().uuidString)", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let target = dir.appendingPathComponent("Rust key's \"app\".app").path
        let sleeper = Process()
        sleeper.executableURL = URL(fileURLWithPath: "/bin/sleep")
        sleeper.arguments = ["1"]
        do {
            try sleeper.run()
        } catch {
            expect(false, "could not start sleep: \(error)")
            return
        }
        let run = Relaunch.command(pid: sleeper.processIdentifier, bundlePath: target, opener: "/usr/bin/touch")
        let relaunch = Process()
        relaunch.executableURL = URL(fileURLWithPath: run.executable)
        relaunch.arguments = run.arguments
        do {
            try relaunch.run()
        } catch {
            expect(false, "could not start the relaunch command: \(error)")
            return
        }
        Thread.sleep(forTimeInterval: 0.3)
        expect(sleeper.isRunning, "sleep ended too early for the check")
        expect(!FileManager.default.fileExists(atPath: target), "opened before the process exited")
        sleeper.waitUntilExit()
        relaunch.waitUntilExit()
        expect(relaunch.terminationStatus == 0, "relaunch exit \(relaunch.terminationStatus)")
        expect(FileManager.default.fileExists(atPath: target), "the path with a quote and a space was not opened")

        // Restart Now runs the command, then quits; a launch failure keeps Rustkey running.
        var launched: (String, [String])?
        var quit = false
        Relaunch.restart(pid: 7, bundlePath: "/Applications/Rustkey.app", run: { launched = ($0, $1) }, quit: { quit = true })
        expect(launched?.0 == "/bin/sh" && launched?.1.last == "/Applications/Rustkey.app", "restart ran \(String(describing: launched))")
        expect(quit, "restart did not quit")
        quit = false
        struct Refused: Error {}
        Relaunch.restart(pid: 7, bundlePath: "/Applications/Rustkey.app", run: { _, _ in throw Refused() }, quit: { quit = true })
        expect(!quit, "a failed launch still quit")
    }
}
