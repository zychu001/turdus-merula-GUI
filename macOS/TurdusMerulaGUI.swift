import AppKit
import SwiftUI
import UniformTypeIdentifiers

@main
struct TurdusMerulaGUIApp: App {
    @StateObject private var model = RestoreModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(model)
                .environment(\.locale, Locale(identifier: model.language.localeCode))
                .frame(minWidth: 920, minHeight: 820)
        }
        .windowStyle(.titleBar)
    }
}

enum ChipFamily: String, CaseIterable, Identifiable {
    case a9 = "A9 / A9X"
    case a10 = "A10 / A10X"
    var id: String { rawValue }
}

enum RestoreMode: String, CaseIterable, Identifiable {
    case tethered = "Tethered"
    case blobs = "Z zapisanym SHSH"
    var id: String { rawValue }
}

enum LogDisplayMode: String, CaseIterable, Identifiable {
    case simple = "Prosty"
    case verbose = "Verbose"
    var id: String { rawValue }
}

enum AppearanceMode: String, CaseIterable, Identifiable {
    case system = "Systemowy"
    case light = "Jasny"
    case dark = "Ciemny"
    var id: String { rawValue }
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

enum GUIEra: String, CaseIterable, Identifiable {
    case old = "Old"
    case new = "New"
    var id: String { rawValue }
    var cardRadius: CGFloat { self == .old ? 14 : 24 }
    var cardPadding: CGFloat { self == .old ? 15 : 19 }
    var cardShadow: Double { self == .old ? 0 : 0.075 }
}

enum IOSStylePreset: String, CaseIterable, Identifiable {
    case ios15 = "iOS 15"
    case ios16 = "iOS 16"
    case ios17 = "iOS 17"
    case ios18 = "iOS 18"
    case ios26 = "iOS 26"
    var id: String { rawValue }
    var accent: Color {
        switch self {
        case .ios15: return Color(red: 0.00, green: 0.48, blue: 1.00)
        case .ios16: return Color(red: 0.10, green: 0.43, blue: 0.94)
        case .ios17: return Color(red: 0.15, green: 0.52, blue: 0.92)
        case .ios18: return Color(red: 0.30, green: 0.38, blue: 0.94)
        case .ios26: return Color(red: 0.35, green: 0.42, blue: 0.98)
        }
    }
    var cardRadius: CGFloat {
        switch self {
        case .ios15: return 14
        case .ios16: return 16
        case .ios17: return 18
        case .ios18: return 21
        case .ios26: return 25
        }
    }
}

enum SettingsSection: String, CaseIterable, Identifiable {
    case general = "Ogólne"
    case advanced = "Zaawansowane"
    var id: String { rawValue }
}

enum AppLanguage: String, CaseIterable, Identifiable {
    case polish = "Polski"
    case english = "English"
    case german = "Deutsch"
    case russian = "Русский"
    case spanish = "Español"
    case french = "Français"
    case italian = "Italiano"
    case portuguese = "Português"
    case japanese = "日本語"
    case chinese = "中文"

    var id: String { rawValue }
    var localeCode: String {
        switch self {
        case .polish: return "pl"
        case .english: return "en"
        case .german: return "de"
        case .russian: return "ru"
        case .spanish: return "es"
        case .french: return "fr"
        case .italian: return "it"
        case .portuguese: return "pt"
        case .japanese: return "ja"
        case .chinese: return "zh-Hans"
        }
    }
}

enum AppText {
    static func value(_ key: String, language: AppLanguage) -> String {
        guard let path = Bundle.main.path(forResource: language.localeCode, ofType: "lproj"),
              let bundle = Bundle(path: path) else { return key }
        return bundle.localizedString(forKey: key, value: key, table: nil)
    }
}

@MainActor
final class RestoreModel: ObservableObject {
    @Published var toolFolder = "" {
        didSet { savePreference(toolFolder, key: "toolFolder") }
    }
    @Published var ipswPath = "" { didSet { savePreference(ipswPath, key: "ipswPath") } }
    @Published var shshPath = "" { didSet { savePreference(shshPath, key: "shshPath") } }
    @Published var shcPath = "" { didSet { savePreference(shcPath, key: "shcPath") } }
    @Published var generator = "" { didSet { savePreference(generator, key: "generator") } }
    @Published var ibootPath = "" { didSet { savePreference(ibootPath, key: "boot.iboot") } }
    @Published var signedSEPPath = "" { didSet { savePreference(signedSEPPath, key: "boot.signedSEP") } }
    @Published var targetSEPPath = "" { didSet { savePreference(targetSEPPath, key: "boot.targetSEP") } }
    @Published var chip = ChipFamily.a10 { didSet { savePreference(chip.rawValue, key: "chip") } }
    @Published var mode = RestoreMode.tethered { didSet { savePreference(mode.rawValue, key: "mode") } }
    @Published var logDisplayMode = LogDisplayMode.simple { didSet { savePreference(logDisplayMode.rawValue, key: "logDisplayMode") } }
    @Published var appearance = AppearanceMode.system { didSet { savePreference(appearance.rawValue, key: "appearance") } }
    @Published var guiEra = GUIEra.new { didSet { savePreference(guiEra.rawValue, key: "guiEra") } }
    @Published var iosStylePreset = IOSStylePreset.ios15 { didSet { savePreference(iosStylePreset.rawValue, key: "iosStylePreset") } }
    @Published var settingsSection = SettingsSection.general
    @Published var ecid = "" { didSet { savePreference(ecid, key: "ecid") } }
    @Published var cachePath = "" { didSet { savePreference(cachePath, key: "cachePath") } }
    @Published var firmwareVariant = "" { didSet { savePreference(firmwareVariant, key: "firmwareVariant") } }
    @Published var allowUnsupported = false { didSet { savePreference(allowUnsupported, key: "allowUnsupported") } }
    @Published var enableSerial = false { didSet { savePreference(enableSerial, key: "enableSerial") } }
    @Published var language: AppLanguage = .english {
        didSet { UserDefaults.standard.set(language.rawValue, forKey: "turdusMerula.language") }
    }
    @Published var log = ""
    @Published var inputLine = ""
    @Published var running = false
    @Published var statusKey = "Gotowy"
    @Published var statusSuffix = ""
    @Published private var progressTitleKey = "Gotowe do rozpoczęcia"
    @Published private var progressStep: Int?
    @Published var progressValue = 0.0
    @Published var hasDeterminateProgress = false
    @Published var showDetailsInSimple = false
    @Published var needsInput = false

    private var runningProcess: Process?
    private var outputPipe: Pipe?
    private var inputPipe: Pipe?

    private func savePreference(_ value: Any, key: String) {
        UserDefaults.standard.set(value, forKey: "turdusMerula.\(key)")
    }

    private static func migrateSavedPreferencesIfNeeded() {
        let defaults = UserDefaults.standard
        let migrationKey = "turdusMerula.savedPreferencesMigrated"
        guard !defaults.bool(forKey: migrationKey) else { return }
        let legacyNamespace = String(UnicodeScalar(0x63)!) + "odex"
        let previousDomain = ["net", legacyNamespace, "turdusmerula", "gui"].joined(separator: ".")
        let previousValues = defaults.persistentDomain(forName: previousDomain) ?? [:]
        for (key, value) in previousValues where key.hasPrefix("turdusMerula.") {
            defaults.set(value, forKey: key)
        }
        defaults.set(true, forKey: migrationKey)
    }

    private static let fallbackToolFolder = (NSHomeDirectory() as NSString).appendingPathComponent("Downloads/turdus_m3rula_v1.3_1fc7203b_macosx")

    private static func hasRequiredTools(at path: String) -> Bool {
        let root = URL(fileURLWithPath: path, isDirectory: true)
        return FileManager.default.isExecutableFile(atPath: root.appendingPathComponent("bin/turdus_merula").path)
            && FileManager.default.isExecutableFile(atPath: root.appendingPathComponent("bin/turdusra1n").path)
    }

    private static func prepareBundledTools() -> String {
        guard let bundled = Bundle.main.resourceURL?.appendingPathComponent("TurdusTools", isDirectory: true),
              hasRequiredTools(at: bundled.path),
              let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            return fallbackToolFolder
        }

        var target = support
            .appendingPathComponent("Turdus Merula GUI", isDirectory: true)
            .appendingPathComponent("TurdusTools", isDirectory: true)
        if hasRequiredTools(at: target.path) { return target.path }
        if FileManager.default.fileExists(atPath: target.path) {
            target = target.deletingLastPathComponent().appendingPathComponent("TurdusTools-1.3", isDirectory: true)
            if hasRequiredTools(at: target.path) { return target.path }
        }

        do {
            try FileManager.default.createDirectory(at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
            guard !FileManager.default.fileExists(atPath: target.path) else { return fallbackToolFolder }
            try FileManager.default.copyItem(at: bundled, to: target)
            return hasRequiredTools(at: target.path) ? target.path : fallbackToolFolder
        } catch {
            return fallbackToolFolder
        }
    }

    init() {
        Self.migrateSavedPreferencesIfNeeded()
        let defaults = UserDefaults.standard
        if let savedFolder = defaults.string(forKey: "turdusMerula.toolFolder"), Self.hasRequiredTools(at: savedFolder) {
            toolFolder = savedFolder
        } else {
            toolFolder = Self.prepareBundledTools()
        }
        ipswPath = defaults.string(forKey: "turdusMerula.ipswPath") ?? ipswPath
        shshPath = defaults.string(forKey: "turdusMerula.shshPath") ?? shshPath
        shcPath = defaults.string(forKey: "turdusMerula.shcPath") ?? shcPath
        generator = defaults.string(forKey: "turdusMerula.generator") ?? generator
        ibootPath = defaults.string(forKey: "turdusMerula.boot.iboot") ?? ibootPath
        signedSEPPath = defaults.string(forKey: "turdusMerula.boot.signedSEP") ?? signedSEPPath
        targetSEPPath = defaults.string(forKey: "turdusMerula.boot.targetSEP") ?? targetSEPPath
        if let raw = defaults.string(forKey: "turdusMerula.chip") { chip = ChipFamily(rawValue: raw) ?? .a10 }
        if let raw = defaults.string(forKey: "turdusMerula.mode") { mode = RestoreMode(rawValue: raw) ?? .tethered }
        if let raw = defaults.string(forKey: "turdusMerula.logDisplayMode") { logDisplayMode = LogDisplayMode(rawValue: raw) ?? .simple }
        if let raw = defaults.string(forKey: "turdusMerula.appearance") { appearance = AppearanceMode(rawValue: raw) ?? .system }
        if let raw = defaults.string(forKey: "turdusMerula.guiEra") { guiEra = GUIEra(rawValue: raw) ?? .new }
        if let raw = defaults.string(forKey: "turdusMerula.iosStylePreset") { iosStylePreset = IOSStylePreset(rawValue: raw) ?? .ios26 }
        ecid = defaults.string(forKey: "turdusMerula.ecid") ?? ecid
        cachePath = defaults.string(forKey: "turdusMerula.cachePath") ?? cachePath
        firmwareVariant = defaults.string(forKey: "turdusMerula.firmwareVariant") ?? firmwareVariant
        allowUnsupported = defaults.object(forKey: "turdusMerula.allowUnsupported") as? Bool ?? allowUnsupported
        enableSerial = defaults.object(forKey: "turdusMerula.enableSerial") as? Bool ?? enableSerial
        if let saved = UserDefaults.standard.string(forKey: "turdusMerula.language"),
           let language = AppLanguage(rawValue: saved) {
            self.language = language
        }
        self.log = AppText.value("Gotowe. Wybierz IPSW i sprawdź ustawienia przed rozpoczęciem.", language: self.language) + "\n"
        if !FileManager.default.fileExists(atPath: signedSEPPath) { discoverSignedSEP() }
    }

    var statusText: String { AppText.value(statusKey, language: language) + statusSuffix }
    var progressTitle: String {
        AppText.value(progressTitleKey, language: language) + (progressStep.map { " \($0)" } ?? "")
    }

    var turdusPath: String { URL(fileURLWithPath: toolFolder).appendingPathComponent("bin/turdus_merula").path }
    var ra1nPath: String { URL(fileURLWithPath: toolFolder).appendingPathComponent("bin/turdusra1n").path }
    var toolReady: Bool {
        FileManager.default.isExecutableFile(atPath: turdusPath) &&
        FileManager.default.isExecutableFile(atPath: ra1nPath)
    }
    var ipswReady: Bool { FileManager.default.fileExists(atPath: ipswPath) && ipswPath.lowercased().hasSuffix(".ipsw") }
    var shshReady: Bool { FileManager.default.fileExists(atPath: shshPath) }
    var shcReady: Bool { FileManager.default.fileExists(atPath: shcPath) }
    var canRestore: Bool {
        guard toolReady, ipswReady, !running else { return false }
        if mode == .blobs && (!shshReady || generator.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) { return false }
        if chip == .a9 && !shcReady { return false }
        return true
    }
    var canBootA10: Bool {
        toolReady && !running && chip == .a10 && mode == .tethered &&
        FileManager.default.fileExists(atPath: ibootPath) &&
        FileManager.default.fileExists(atPath: signedSEPPath) &&
        FileManager.default.fileExists(atPath: targetSEPPath)
    }

    func chooseToolFolder() {
        let panel = NSOpenPanel()
        panel.title = AppText.value("Wybierz folder Turdus Merula", language: language)
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url { toolFolder = url.path }
    }

    func chooseIPSW() { chooseFile(title: "Wybierz IPSW", types: [UTType(filenameExtension: "ipsw") ?? .item], currentPath: ipswPath) { self.ipswPath = $0 } }
    func chooseSHSH() { chooseFile(title: "Wybierz plik SHSH2", types: [UTType(filenameExtension: "shsh2") ?? .item, UTType(filenameExtension: "shsh") ?? .item], currentPath: shshPath) { self.shshPath = $0 } }
    func chooseSHC() { chooseFile(title: "Wybierz blok SHC", types: [.item], currentPath: shcPath) { self.shcPath = $0 } }
    func chooseIBoot() { chooseFile(title: "Wybierz iBoot.img4", types: [.item], currentPath: ibootPath) { self.ibootPath = $0 } }
    func chooseSignedSEP() { chooseFile(title: "Wybierz signed-SEP.img4", types: [.item], currentPath: signedSEPPath) { self.signedSEPPath = $0 } }
    func chooseTargetSEP() { chooseFile(title: "Wybierz SEP.im4p dla docelowego iOS", types: [.item], currentPath: targetSEPPath) { self.targetSEPPath = $0 } }

    func chooseCacheFolder() {
        let panel = NSOpenPanel()
        panel.title = AppText.value("Wybierz folder cache", language: language)
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url { cachePath = url.path }
    }

    func saveLog() {
        let panel = NSSavePanel()
        panel.title = AppText.value("Zapisz log", language: language)
        panel.nameFieldStringValue = "turdus-merula.log"
        panel.allowedContentTypes = [.plainText]
        if panel.runModal() == .OK, let url = panel.url {
            do { try log.write(to: url, atomically: true, encoding: .utf8) }
            catch { append("\n\(AppText.value("Nie udało się zapisać logu:", language: language)) \(error.localizedDescription)\n") }
        }
    }

    private func chooseFile(title: String, types: [UTType], currentPath: String = "", completion: @escaping (String) -> Void) {
        let panel = NSOpenPanel()
        panel.title = AppText.value(title, language: language)
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowsMultipleSelection = false
        panel.allowedContentTypes = types
        if !currentPath.isEmpty {
            panel.directoryURL = URL(fileURLWithPath: currentPath).deletingLastPathComponent()
        }
        if panel.runModal() == .OK, let url = panel.url { completion(url.path) }
    }

    func prepareDFU() {
        guard validateTools() else { return }
        var args = ["-D"]
        // A9 SHC capture is done before setting the blob nonce; after the block
        // exists, running this step again applies the selected generator.
        let needsNonce = mode == .blobs && !(chip == .a9 && !shcReady)
        if needsNonce {
            let value = generator.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !value.isEmpty else { append("\n\(AppText.value("Brakuje generatora nonce.", language: language))\n"); return }
            args += ["-b", value]
        }
        if logDisplayMode == .verbose { args.append("-v") }
        run(executable: ra1nPath, args: args, stage: "Przygotowanie trybu DFU")
    }

    func getA9SHCBlock() {
        guard validateTools(), chip == .a9, ipswReady else {
            append("\n\(AppText.value("Dla A9/A9X wybierz prawidłowy IPSW i folder narzędzia.", language: language))\n")
            return
        }
        var args = ["--get-shcblock", ipswPath]
        if logDisplayMode == .verbose { args.insert("-d", at: 0) }
        run(executable: turdusPath, args: args, stage: "Pobieranie bloku SHC")
    }

    func restore() {
        guard validateTools(), ipswReady else { return }
        var args: [String] = []
        if mode == .tethered {
            args.append("-o")
        } else {
            guard shshReady, !generator.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                append("\n\(AppText.value("Wybierz SHSH2 i wpisz generator nonce.", language: language))\n")
                return
            }
            args += ["-w", "--load-shsh", shshPath]
        }
        if chip == .a9 {
            guard shcReady else { append("\n\(AppText.value("Dla A9/A9X najpierw pobierz i wskaż blok SHC.", language: language))\n"); return }
            args += ["--load-shcblock", shcPath]
        }
        let ecidValue = ecid.trimmingCharacters(in: .whitespacesAndNewlines)
        if !ecidValue.isEmpty { args += ["--ecid", ecidValue] }
        let cacheValue = cachePath.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cacheValue.isEmpty { args += ["--cache-path", cacheValue] }
        let variantValue = firmwareVariant.trimmingCharacters(in: .whitespacesAndNewlines)
        if !variantValue.isEmpty { args += ["--variant", variantValue] }
        if enableSerial { args.append("--enable-serial") }
        if allowUnsupported { args.append("--allow-unsupport") }
        if logDisplayMode == .simple { args.append("--plain-progress") }
        else { args.append("--debug") }
        args.append(ipswPath)
        run(executable: turdusPath, args: args, stage: "Przywracanie iPhone’a")
    }

    func tetheredBootA10() {
        guard canBootA10 else { append("\n\(AppText.value("Uzupełnij pliki iBoot, signed SEP oraz SEP dla docelowego systemu.", language: language))\n"); return }
        var args = ["-t", ibootPath, "-i", signedSEPPath, "-p", targetSEPPath]
        if logDisplayMode == .verbose { args.append("-v") }
        run(executable: ra1nPath, args: args, stage: "Tethered boot")
    }

    func sendInput() {
        guard running, let pipe = inputPipe else { return }
        let value = inputLine + "\n"
        if let data = value.data(using: .utf8) { pipe.fileHandleForWriting.write(data) }
        append("> " + inputLine + "\n")
        inputLine = ""
        needsInput = false
    }

    func clearLog() { log = "" }

    func forgetRememberedFiles() {
        ipswPath = ""
        shshPath = ""
        shcPath = ""
        ibootPath = ""
        signedSEPPath = ""
        targetSEPPath = ""
        generator = ""
    }

    private func signedSEPFiles(in directory: URL) -> [URL] {
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: [.contentModificationDateKey],
            options: [.skipsHiddenFiles]
        ) else { return [] }
        return files.filter { $0.lastPathComponent.lowercased().hasSuffix("signed-sep.img4") }.sorted {
            let firstDate = (try? $0.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
            let secondDate = (try? $1.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
            return firstDate > secondDate
        }
    }

    private func discoverSignedSEP() {
        let directory = URL(fileURLWithPath: toolFolder, isDirectory: true).appendingPathComponent("image4", isDirectory: true)
        if let latest = signedSEPFiles(in: directory).first { signedSEPPath = latest.path }
    }

    func copyBundledSignedSEPToImage4() {
        let image4Directory = URL(fileURLWithPath: toolFolder, isDirectory: true).appendingPathComponent("image4", isDirectory: true)
        if let available = signedSEPFiles(in: image4Directory).first {
            signedSEPPath = available.path
            append("\n\(AppText.value("Znaleziono signed SEP w image4:", language: language)) \(available.lastPathComponent)\n")
            return
        }

        guard let bundledDirectory = Bundle.main.resourceURL?
            .appendingPathComponent("TurdusTools", isDirectory: true)
            .appendingPathComponent("image4", isDirectory: true),
              let bundledFile = signedSEPFiles(in: bundledDirectory).first else {
            append("\n\(AppText.value("Nie znaleziono signed-SEP.img4. Wykonaj restore — plik powinien pojawić się w folderze image4.", language: language))\n")
            return
        }

        do {
            try FileManager.default.createDirectory(at: image4Directory, withIntermediateDirectories: true)
            let destination = image4Directory.appendingPathComponent(bundledFile.lastPathComponent)
            if !FileManager.default.fileExists(atPath: destination.path) {
                try FileManager.default.copyItem(at: bundledFile, to: destination)
            }
            signedSEPPath = destination.path
            append("\n\(AppText.value("Skopiowano signed SEP do image4:", language: language)) \(destination.path)\n")
        } catch {
            append("\n\(AppText.value("Nie udało się skopiować signed SEP:", language: language)) \(error.localizedDescription)\n")
        }
    }

    private func validateTools() -> Bool {
        guard toolReady else {
            append("\n\(AppText.value("Nie znaleziono wykonywalnych binariów. Wskaż folder zawierający bin/turdus_merula i bin/turdusra1n.", language: language))\n")
            statusKey = "Brak narzędzi"
            return false
        }
        return true
    }

    private func run(executable: String, args: [String], stage: String) {
        guard !running else { return }
        let task = Process()
        let out = Pipe()
        let input = Pipe()
        task.executableURL = URL(fileURLWithPath: executable)
        task.arguments = args
        task.currentDirectoryURL = URL(fileURLWithPath: toolFolder, isDirectory: true)
        task.standardOutput = out
        task.standardError = out
        task.standardInput = input
        runningProcess = task
        outputPipe = out
        inputPipe = input
        running = true
        statusKey = "Działa…"
        statusSuffix = ""
        progressTitleKey = stage
        progressStep = nil
        progressValue = 0
        hasDeterminateProgress = false
        needsInput = false
        append("\n$ \(URL(fileURLWithPath: executable).lastPathComponent) \(args.map(quoteForDisplay).joined(separator: " "))\n")

        out.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            guard !data.isEmpty else { handle.readabilityHandler = nil; return }
            let text = String(decoding: data, as: UTF8.self)
            Task { @MainActor [weak self] in self?.consumeOutput(text) }
        }
        task.terminationHandler = { [weak self] process in
            out.fileHandleForReading.readabilityHandler = nil
            let remainder = out.fileHandleForReading.readDataToEndOfFile()
            let finalText = String(decoding: remainder, as: UTF8.self)
            let code = process.terminationStatus
            Task { @MainActor [weak self] in
                guard let self else { return }
                if !finalText.isEmpty { self.consumeOutput(finalText) }
                self.append("\n\(AppText.value("Proces zakończony, kod:", language: self.language)) \(code).\n")
                self.statusKey = code == 0 ? "Zakończono" : "Błąd"
                self.statusSuffix = code == 0 ? "" : " (\(code))"
                self.progressTitleKey = code == 0 ? "Zakończono pomyślnie" : "Proces zakończony z błędem"
                self.progressStep = nil
                if code == 0 { self.progressValue = 1; self.hasDeterminateProgress = true }
                self.running = false
                self.needsInput = false
                self.runningProcess = nil
                self.inputPipe = nil
                self.outputPipe = nil
                self.discoverSHCBlock()
                self.discoverSignedSEP()
            }
        }
        do {
            try task.run()
        } catch {
            running = false
            runningProcess = nil
            inputPipe = nil
            statusKey = "Nie udało się uruchomić"
            append("\n\(AppText.value("Nie udało się uruchomić procesu:", language: language)) \(error.localizedDescription)\n")
        }
    }

    private func discoverSHCBlock() {
        guard chip == .a9 else { return }
        let folder = URL(fileURLWithPath: toolFolder).appendingPathComponent("block", isDirectory: true)
        guard let files = try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.contentModificationDateKey]) else { return }
        if let latest = files.filter({ $0.pathExtension.lowercased() == "bin" }).sorted(by: {
            let d1 = (try? $0.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
            let d2 = (try? $1.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
            return d1 > d2
        }).first { shcPath = latest.path }
    }

    private func append(_ text: String) {
        log += text
        if log.count > 120_000 { log = String(log.suffix(100_000)) }
    }

    private func consumeOutput(_ rawText: String) {
        let cleanText = stripANSI(rawText)
        append(cleanText)
        for rawLine in cleanText.split(whereSeparator: \.isNewline) {
            let line = String(rawLine).trimmingCharacters(in: .whitespacesAndNewlines)
            parseProgress(line)
            let lowered = line.lowercased()
            if lowered.contains("[y/n]") || lowered.contains("(y/n)") ||
                (lowered.hasSuffix("?") && (lowered.contains("continue") || lowered.contains("proceed") || lowered.contains("restore"))) {
                needsInput = true
            }
        }
    }

    private func parseProgress(_ line: String) {
        if line.hasPrefix("progress:") {
            let values = line.replacingOccurrences(of: "progress:", with: "").split(whereSeparator: \.isWhitespace)
            if values.count >= 2, let step = Int(values[0]), let fraction = Double(values[1]) {
                progressTitleKey = "Etap restore’u"
                progressStep = step
                progressValue = min(1, max(0, fraction))
                hasDeterminateProgress = true
            }
            return
        }
        guard let colon = line.lastIndex(of: ":") else { return }
        let label = String(line[..<colon]).trimmingCharacters(in: .whitespaces)
        let valueText = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "%", with: "")
        guard let value = Double(valueText), !label.isEmpty else { return }
        progressTitleKey = label
        progressStep = nil
        progressValue = min(1, max(0, value > 1 ? value / 100 : value))
        hasDeterminateProgress = true
    }

    private func quoteForDisplay(_ value: String) -> String {
        if value.rangeOfCharacter(from: .whitespacesAndNewlines) == nil { return value }
        return "'" + value.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    private func stripANSI(_ text: String) -> String {
        text.replacingOccurrences(of: "\u{001B}\\[[0-9;?]*[ -/]*[@-~]", with: "", options: .regularExpression)
    }
}

struct ContentView: View {
    @EnvironmentObject private var model: RestoreModel
    @State private var showRestoreConfirmation = false
    @State private var activePage = false

    private var accent: Color { model.iosStylePreset.accent }

    var body: some View {
        VStack(spacing: 0) {
            header
            if activePage {
                settingsPage
                    .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .opacity))
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        warningCard
                        toolCard
                        configurationCard
                        actionCards
                    }
                    .padding(24)
                    .frame(maxWidth: 1100, alignment: .leading)
                    .frame(maxWidth: .infinity)
                }
                Divider()
                if model.logDisplayMode == .verbose || model.showDetailsInSimple {
                    console
                } else {
                    simpleProgress
                }
            }
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Text("By zychu_1")
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 5)
                .background(Color(nsColor: .windowBackgroundColor))
        }
        .preferredColorScheme(model.appearance.colorScheme)
        .animation(.easeInOut(duration: 0.22), value: activePage)
        .alert("Restore może skasować dane", isPresented: $showRestoreConfirmation) {
            Button("Anuluj", role: .cancel) { }
            Button("Rozpocznij restore", role: .destructive) { model.restore() }
        } message: {
            Text(LocalizedStringKey(model.allowUnsupported
                 ? "Turdus Merula może bezpowrotnie wymazać dane. Włączono też tryb wymuszający restore nieobsługiwanej wersji, który może skończyć się błędem lub niedziałającym telefonem. Kontynuować?"
                 : "Turdus Merula może bezpowrotnie wymazać zawartość iPhone’a. Upewnij się, że masz kopię zapasową i właściwy IPSW dla tego urządzenia. Kontynuować?"))
        }
    }

    private var header: some View {
        HStack(spacing: 14) {
            Image(systemName: "arrow.down.to.line.compact")
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 52, height: 52)
                .background(LinearGradient(colors: [accent, Color(red: 0.35, green: 0.68, blue: 0.88)], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 16))
            VStack(alignment: .leading, spacing: 4) {
                Text("Turdus Merula")
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                Text("GUI do restore i downgrade’u iPhone’a")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            HStack(spacing: 10) {
                HStack(spacing: 7) {
                    Circle().fill(model.running ? .orange : .green).frame(width: 8, height: 8)
                    Text(model.statusText).font(.caption.weight(.medium)).foregroundStyle(.secondary)
                }
                .padding(.horizontal, 12).padding(.vertical, 8)
                .background(Color(nsColor: .controlBackgroundColor), in: Capsule())
                Button {
                    activePage.toggle()
                } label: {
                    Image(systemName: activePage ? "arrow.left" : "gearshape.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .frame(width: 38, height: 38)
                        .background(Color(nsColor: .controlBackgroundColor), in: Circle())
                }
                .buttonStyle(.plain)
                .help(LocalizedStringKey(activePage ? "Wróć do restore’u" : "Ustawienia"))
                .accessibilityLabel(LocalizedStringKey(activePage ? "Wróć do restore’u" : "Ustawienia"))
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 18)
        .padding(.bottom, 12)
    }

    private var warningCard: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange).font(.title3)
            VStack(alignment: .leading, spacing: 5) {
                Text("Przeczytaj przed startem").font(.subheadline.weight(.semibold))
                Text("Restore może wymazać wszystkie dane. Tethered downgrade wymaga tego Maca przy każdym uruchomieniu telefonu. Zrób kopię zapasową i upewnij się, że IPSW pasuje do modelu.")
                    .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .background(Color.orange.opacity(0.10), in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.orange.opacity(0.22), lineWidth: 1))
    }

    private var toolCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                sectionTitle("Folder narzędzia", subtitle: "Wskaż rozpakowany folder z bin/ i image4/.")
                HStack(spacing: 10) {
                    Image(systemName: model.toolReady ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .foregroundStyle(model.toolReady ? .green : .secondary)
                    TextField("Ścieżka folderu Turdus Merula", text: $model.toolFolder)
                        .textFieldStyle(.roundedBorder)
                        .font(.system(.callout, design: .monospaced))
                    Button("Wybierz…") { model.chooseToolFolder() }
                }
                if !model.toolReady {
                    Text("Folder powinien zawierać bin/turdus_merula oraz bin/turdusra1n.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
        }
    }

    private var configurationCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 16) {
                sectionTitle("Konfiguracja restore’u", subtitle: "Wybierz generację urządzenia i metodę downgrade’u.")
                HStack(alignment: .top, spacing: 24) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Urządzenie").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                        Picker("Urządzenie", selection: $model.chip) {
                            ForEach(ChipFamily.allCases) { chip in Text(LocalizedStringKey(chip.rawValue)).tag(chip) }
                        }
                        .pickerStyle(.segmented)
                        Text(LocalizedStringKey(model.chip == .a10 ? "iPhone 7 / 7 Plus oraz urządzenia A10(X)." : "iPhone 6s / 6s Plus / SE (1. gen.) oraz urządzenia A9(X). Wymagany blok SHC."))
                            .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Metoda").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                        Picker("Metoda", selection: $model.mode) {
                            ForEach(RestoreMode.allCases) { mode in Text(LocalizedStringKey(mode.rawValue)).tag(mode) }
                        }
                        .pickerStyle(.segmented)
                        Text(LocalizedStringKey(model.mode == .tethered ? "Bez blobów. Każdy boot po restore wymaga komputera." : "Wymaga SHSH2 i generatora nonce zgodnych z urządzeniem."))
                            .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                }
                FileRow(title: "Firmware IPSW", detail: model.ipswPath, button: "Wybierz IPSW…", action: model.chooseIPSW)
                if model.mode == .blobs {
                    FileRow(title: "Plik SHSH2", detail: model.shshPath, button: "Wybierz SHSH2…", action: model.chooseSHSH)
                    HStack {
                        Text("Generator nonce").font(.subheadline.weight(.medium)).frame(width: 150, alignment: .leading)
                        TextField("np. 0x1111111111111111", text: $model.generator)
                            .textFieldStyle(.roundedBorder).font(.system(.callout, design: .monospaced))
                    }
                }
                if model.chip == .a9 {
                    FileRow(title: "Blok SHC", detail: model.shcPath, button: "Wybierz blok…", action: model.chooseSHC)
                    HStack {
                        Button { model.getA9SHCBlock() } label: { Label("Pobierz blok SHC", systemImage: "square.and.arrow.down") }
                            .disabled(model.running || !model.toolReady || !model.ipswReady)
                        Text("Najpierw wejdź w pwned DFU. Zapisany blok pojawi się w folderze block/.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private var actionCards: some View {
        VStack(spacing: 16) {
            Card {
                HStack(alignment: .center, spacing: 16) {
                    StepBadge(number: "1")
                    VStack(alignment: .leading, spacing: 5) {
                        Text("Przygotuj urządzenie").font(.headline)
                        Text("Podłącz iPhone’a, wejdź w recovery, a potem postępuj według komunikatów i wejdź w DFU.")
                            .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 8)
                    Button { model.prepareDFU() } label: { Label("Uruchom DFU", systemImage: "cable.connector") }
                        .buttonStyle(.borderedProminent).tint(accent)
                        .disabled(model.running || !model.toolReady || (model.mode == .blobs && model.generator.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty))
                }
            }
            Card {
                HStack(alignment: .center, spacing: 16) {
                    StepBadge(number: "2")
                    VStack(alignment: .leading, spacing: 5) {
                        Text("Przywróć iPhone’a").font(.headline)
                        Text("GUI uruchomi Turdus Merula z wybraną metodą. Potwierdzenie restore’u pojawi się przed startem.")
                            .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 8)
                    Button { showRestoreConfirmation = true } label: { Label("Restore…", systemImage: "arrow.down.to.line") }
                        .buttonStyle(.borderedProminent).tint(accent)
                        .disabled(!model.canRestore)
                }
            }
            if model.mode == .tethered {
                if model.chip == .a10 {
                    Card {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 12) {
                                StepBadge(number: "3")
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Uruchom tethered po restore").font(.headline)
                                    Text("Po restore pliki trafiają do image4/. Użyj wbudowanego signed SEP albo wybierz plik z tego folderu.")
                                        .font(.callout).foregroundStyle(.secondary)
                                }
                            }
                            FileRow(title: "iBoot.img4", detail: model.ibootPath, button: "Wybierz…", action: model.chooseIBoot)
                            FileRow(title: "signed-SEP.img4", detail: model.signedSEPPath, button: "Wybierz…", action: model.chooseSignedSEP)
                            HStack {
                                Text("Możesz skopiować dostępny plik signed SEP do image4 folderu narzędzia.")
                                    .font(.caption).foregroundStyle(.secondary)
                                Spacer()
                                Button("Skopiuj signed SEP do image4") { model.copyBundledSignedSEPToImage4() }
                                    .buttonStyle(.bordered)
                            }
                            FileRow(title: "Docelowy SEP.im4p", detail: model.targetSEPPath, button: "Wybierz…", action: model.chooseTargetSEP)
                            HStack {
                                Spacer()
                                Button { model.tetheredBootA10() } label: { Label("Uruchom tethered", systemImage: "power") }
                                    .buttonStyle(.borderedProminent).tint(accent).disabled(!model.canBootA10)
                            }
                        }
                    }
                } else {
                    Card {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: "info.circle.fill").foregroundStyle(accent).font(.title3)
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Tethered boot dla A9/A9X").font(.headline)
                                Text("Po restore A9 wymaga dodatkowego pobrania SHC i utworzenia PTE block przed bootem. Użyj oficjalnego przewodnika, aby wykonać te kroki zgodnie z modelem i wersją iOS.")
                                    .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                                Link("Otwórz przewodnik A9/A9X", destination: URL(string: "https://ios.cfw.guide/turdusmerula-tethered-macos/")!)
                                    .font(.callout.weight(.medium))
                            }
                        }
                    }
                }
            }
        }
    }

    private var settingsPage: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("Ustawienia").font(.system(size: 28, weight: .bold, design: .rounded))
                    Text("Dopasuj widok i ustawienia restore’u.").font(.subheadline).foregroundStyle(.secondary)
                }
                Picker("Sekcja ustawień", selection: $model.settingsSection) {
                    ForEach(SettingsSection.allCases) { section in Text(LocalizedStringKey(section.rawValue)).tag(section) }
                }
                .pickerStyle(.segmented)
                if model.settingsSection == .general {
                    generalSettings
                        .transition(.opacity.combined(with: .move(edge: .leading)))
                } else {
                    advancedSettings
                        .transition(.opacity.combined(with: .move(edge: .trailing)))
                }
            }
            .padding(24)
            .frame(maxWidth: 850, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .animation(.easeInOut(duration: 0.18), value: model.settingsSection)
    }

    private var generalSettings: some View {
        VStack(spacing: 16) {
            Card {
                VStack(alignment: .leading, spacing: 14) {
                    sectionTitle("Widok postępu", subtitle: "W każdej chwili możesz zmienić ten tryb.")
                    HStack {
                        Text("Język aplikacji").font(.subheadline.weight(.medium)).frame(width: 150, alignment: .leading)
                        Picker("Język aplikacji", selection: $model.language) {
                            ForEach(AppLanguage.allCases) { language in Text(language.rawValue).tag(language) }
                        }
                        .pickerStyle(.menu)
                        Spacer()
                    }
                    HStack(spacing: 12) {
                        modeTile(
                            title: "Prosty",
                            subtitle: "Pasek postępu i aktualny etap",
                            icon: "chart.bar.fill",
                            selected: model.logDisplayMode == .simple
                        ) { model.logDisplayMode = .simple; model.showDetailsInSimple = false }
                        modeTile(
                            title: "Verbose",
                            subtitle: "Pełny terminal i szczegółowy log",
                            icon: "terminal.fill",
                            selected: model.logDisplayMode == .verbose
                        ) { model.logDisplayMode = .verbose }
                    }
                    Text(LocalizedStringKey(model.logDisplayMode == .simple
                         ? "Restore użyje natywnego plain-progress. Pasek pokazuje postęp bieżącego etapu, a nie szacowany czas całej operacji."
                         : "Pokazuje terminal na żywo i włącza debugowanie właściwą flagą dla danego narzędzia (-v / --debug)."))
                        .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
            }
            Card {
                VStack(alignment: .leading, spacing: 14) {
                    sectionTitle("Wygląd", subtitle: "Użyj motywu systemowego albo wybierz własny.")
                    sectionTitle("Styl GUI", subtitle: "Old jest bardziej klasyczny, New ma miękkie karty i szkło.")
                    HStack(spacing: 12) {
                        modeTile(
                            title: "Old",
                            subtitle: "Classic • iOS 15",
                            icon: "rectangle.3.group",
                            selected: model.guiEra == .old
                        ) { model.guiEra = .old; model.iosStylePreset = .ios15 }
                        modeTile(
                            title: "New",
                            subtitle: "Liquid Glass • iOS 26",
                            icon: "square.stack.3d.up.fill",
                            selected: model.guiEra == .new
                        ) { model.guiEra = .new; model.iosStylePreset = .ios26 }
                    }
                    HStack {
                        Text("Wersja wyglądu").font(.subheadline.weight(.medium)).frame(width: 150, alignment: .leading)
                        Picker("Wersja wyglądu", selection: $model.iosStylePreset) {
                            ForEach(IOSStylePreset.allCases) { preset in Text(preset.rawValue).tag(preset) }
                        }
                        .pickerStyle(.menu)
                        Spacer()
                    }
                    Divider()
                    Picker("Motyw aplikacji", selection: $model.appearance) {
                        ForEach(AppearanceMode.allCases) { appearance in Text(LocalizedStringKey(appearance.rawValue)).tag(appearance) }
                    }
                    .pickerStyle(.segmented)
                }
            }
            Card {
                HStack(spacing: 12) {
                    Image(systemName: "keyboard").font(.title3).foregroundStyle(accent)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Szczegóły procesu").font(.subheadline.weight(.semibold))
                        Text("W trybie Prostym możesz w dowolnym momencie rozwinąć konsolę przyciskiem „Pokaż log”.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private var advancedSettings: some View {
        VStack(spacing: 16) {
            Card {
                VStack(alignment: .leading, spacing: 12) {
                    sectionTitle("Wybór urządzenia", subtitle: "Przydatne, gdy podłączonych jest kilka urządzeń.")
                    HStack {
                        Text("ECID").font(.subheadline.weight(.medium)).frame(width: 150, alignment: .leading)
                        TextField("Automatycznie wykryj", text: $model.ecid)
                            .textFieldStyle(.roundedBorder).font(.system(.callout, design: .monospaced))
                    }
                    Text("Puste pole oznacza automatyczny wybór podłączonego urządzenia.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            Card {
                VStack(alignment: .leading, spacing: 12) {
                    sectionTitle("Zapamiętane pliki", subtitle: "Ostatni IPSW, SHSH i pliki tethered boot wrócą po następnym uruchomieniu.")
                    HStack {
                        Label("iBoot, signed SEP i docelowy SEP są zapamiętywane na tym Macu.", systemImage: "externaldrive.fill")
                            .font(.caption).foregroundStyle(.secondary)
                        Spacer()
                        Button("Zapomnij pliki") { model.forgetRememberedFiles() }
                            .buttonStyle(.bordered)
                    }
                }
            }
            Card {
                VStack(alignment: .leading, spacing: 12) {
                    sectionTitle("Restore", subtitle: "Dodatkowe parametry przekazywane do turdus_merula.")
                    HStack {
                        Text("Wariant firmware’u").font(.subheadline.weight(.medium)).frame(width: 150, alignment: .leading)
                        TextField("Domyślny wariant", text: $model.firmwareVariant)
                            .textFieldStyle(.roundedBorder)
                    }
                    HStack(spacing: 10) {
                        Text("Folder cache").font(.subheadline.weight(.medium)).frame(width: 150, alignment: .leading)
                        TextField("Domyślna lokalizacja narzędzia", text: $model.cachePath)
                            .textFieldStyle(.roundedBorder).font(.system(.caption, design: .monospaced))
                        Button("Wybierz…") { model.chooseCacheFolder() }
                    }
                    Toggle("Włącz wyjście serial", isOn: $model.enableSerial)
                    Text("Pozwala narzędziu przesyłać serial output podczas restore’u.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            Card {
                VStack(alignment: .leading, spacing: 10) {
                    Toggle("Pozwól na nieobsługiwany firmware", isOn: $model.allowUnsupported)
                        .font(.subheadline.weight(.semibold))
                    Label("Eksperymentalne. Pomija część kontroli zgodności; błędna kombinacja może zakończyć się nieudanym restore’em lub systemem, który się nie uruchomi.", systemImage: "exclamationmark.triangle.fill")
                        .font(.caption).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
                }
            }
            Card {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: "lock.shield.fill").foregroundStyle(accent).font(.title3)
                    VStack(alignment: .leading, spacing: 5) {
                        Text("Kontrola bezpieczeństwa").font(.subheadline.weight(.semibold))
                        Text("Aplikacja nie używa trybu --no-input. Opcje zaawansowane trafiają do procesu tylko wtedy, gdy są jawnie włączone lub uzupełnione.")
                            .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }

    private func modeTile(title: String, subtitle: String, icon: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Image(systemName: icon).font(.title3).foregroundStyle(selected ? accent : .secondary)
                    Spacer()
                    if selected { Image(systemName: "checkmark.circle.fill").foregroundStyle(accent) }
                }
                Text(LocalizedStringKey(title)).font(.headline)
                Text(LocalizedStringKey(subtitle)).font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, minHeight: 98, alignment: .leading)
            .padding(14)
            .background(selected ? accent.opacity(0.09) : Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(selected ? accent.opacity(0.50) : Color.primary.opacity(0.07), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private var simpleProgress: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Image(systemName: model.running ? "arrow.trianglehead.2.clockwise.rotate.90" : "checkmark.circle.fill")
                    .font(.title3).foregroundStyle(model.running ? accent : .green)
                    .frame(width: 40, height: 40)
                    .background(accent.opacity(0.09), in: RoundedRectangle(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 3) {
                    Text(model.progressTitle).font(.subheadline.weight(.semibold))
                    HStack(spacing: 4) {
                        Text(LocalizedStringKey(model.running ? "Proces aktywny" : "Logi ukryte"))
                        Text("· \(model.statusText)")
                    }
                    .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                if model.hasDeterminateProgress {
                    Text("\(Int(model.progressValue * 100))%")
                        .font(.system(.title3, design: .rounded).weight(.bold)).monospacedDigit()
                } else if model.running {
                    ProgressView().controlSize(.small)
                }
                Button("Pokaż log") { withAnimation(.easeInOut(duration: 0.18)) { model.showDetailsInSimple = true } }
                    .buttonStyle(.bordered)
            }
            if model.hasDeterminateProgress {
                ProgressView(value: model.progressValue)
                    .tint(accent)
                    .animation(.easeInOut(duration: 0.22), value: model.progressValue)
            } else {
                ProgressView().tint(accent).opacity(model.running ? 1 : 0.18)
            }
            if model.needsInput {
                HStack(spacing: 8) {
                    Text("Proces czeka na odpowiedź:").font(.caption.weight(.medium))
                    TextField("Wpisz odpowiedź", text: $model.inputLine).textFieldStyle(.roundedBorder).onSubmit { model.sendInput() }
                    Button("Wyślij") { model.sendInput() }.disabled(model.inputLine.isEmpty)
                }
                .padding(.top, 4)
            }
        }
        .padding(.horizontal, 24).padding(.vertical, 16)
        .frame(maxWidth: 1100)
        .frame(maxWidth: .infinity)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var console: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Konsola", systemImage: "terminal")
                    .font(.caption.weight(.semibold))
                Spacer()
                if model.logDisplayMode == .simple {
                    Button("Ukryj log") { withAnimation(.easeInOut(duration: 0.18)) { model.showDetailsInSimple = false } }.font(.caption)
                }
                Button("Zapisz log…") { model.saveLog() }.font(.caption)
                Button("Wyczyść") { model.clearLog() }.font(.caption)
            }
            ScrollViewReader { proxy in
                ScrollView {
                    Text(model.log)
                        .font(.system(size: 11, design: .monospaced))
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(8)
                        .id("console-tail")
                }
                .frame(height: 170)
                .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 10))
                .onChange(of: model.log) { _ in withAnimation(.easeOut(duration: 0.12)) { proxy.scrollTo("console-tail", anchor: .bottom) } }
                .onAppear { proxy.scrollTo("console-tail", anchor: .bottom) }
            }
            HStack(spacing: 8) {
                TextField("Odpowiedź dla procesu, jeśli ją poprosi…", text: $model.inputLine)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit { model.sendInput() }
                    .disabled(!model.running)
                Button("Wyślij") { model.sendInput() }.disabled(!model.running || model.inputLine.isEmpty)
            }
        }
        .padding(.horizontal, 24).padding(.top, 12).padding(.bottom, 16)
        .frame(maxWidth: 1100)
        .frame(maxWidth: .infinity)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private func sectionTitle(_ title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(LocalizedStringKey(title)).font(.headline)
            Text(LocalizedStringKey(subtitle)).font(.caption).foregroundStyle(.secondary)
        }
    }
}

struct Card<Content: View>: View {
    @EnvironmentObject private var model: RestoreModel
    @ViewBuilder var content: Content
    var body: some View {
        content
            .padding(model.guiEra.cardPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                model.guiEra == .new
                    ? Color(nsColor: .controlBackgroundColor).opacity(0.88)
                    : Color(nsColor: .controlBackgroundColor),
                in: RoundedRectangle(cornerRadius: model.guiEra == .old ? model.guiEra.cardRadius : model.iosStylePreset.cardRadius)
            )
            .overlay {
                RoundedRectangle(cornerRadius: model.guiEra == .old ? model.guiEra.cardRadius : model.iosStylePreset.cardRadius)
                    .stroke(Color.primary.opacity(model.guiEra == .old ? 0.10 : 0.055), lineWidth: 1)
            }
            .shadow(color: .black.opacity(model.guiEra == .new ? model.guiEra.cardShadow : 0), radius: 18, x: 0, y: 7)
    }
}

struct FileRow: View {
    let title: String
    let detail: String
    let button: String
    let action: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Text(LocalizedStringKey(title)).font(.subheadline.weight(.medium)).frame(width: 150, alignment: .leading)
            Group {
                if detail.isEmpty { Text("Nie wybrano") }
                else { Text(detail) }
            }
            .font(.system(.caption, design: .monospaced))
            .foregroundStyle(detail.isEmpty ? Color.secondary : Color.primary.opacity(0.8))
            .lineLimit(1).truncationMode(.middle)
            .frame(maxWidth: .infinity, alignment: .leading)
            Button(LocalizedStringKey(button), action: action)
        }
    }
}

struct StepBadge: View {
    let number: String
    var body: some View {
        Text(number)
            .font(.system(.callout, design: .rounded).weight(.bold))
            .foregroundStyle(Color(red: 0.20, green: 0.39, blue: 0.78))
            .frame(width: 34, height: 34)
            .background(Color.blue.opacity(0.11), in: Circle())
    }
}
