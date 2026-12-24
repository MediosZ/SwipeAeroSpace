import Foundation
import XCTest
@testable import ConfigurationSupport

final class ConfigurationTests: XCTestCase {
    private var directory: URL!
    private var defaults: UserDefaults!
    private var suite: String!
    private var file: URL { directory.appendingPathComponent("config.toml") }

    override func setUpWithError() throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        suite = "SwipeAeroSpaceTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suite)!
    }

    override func tearDownWithError() throws {
        defaults.removePersistentDomain(forName: suite)
        try FileManager.default.removeItem(at: directory)
    }

    private func load(_ text: String) throws -> Configuration {
        try text.write(to: file, atomically: true, encoding: .utf8)
        return Configuration(url: file)
    }

    func testMissingFileUsesSavedAndBuiltInValues() {
        let config = Configuration(url: file)
        XCTAssertNil(config.errorMessage)
        defaults.set(2.5, forKey: "threshold")
        let threshold = ConfigStorage(wrappedValue: 1.0, "threshold", store: defaults, configuration: config)
        XCTAssertEqual(threshold.wrappedValue, 2.5)
        threshold.projectedValue.wrappedValue = 3.0
        XCTAssertEqual(defaults.double(forKey: "threshold"), 3.0)
        XCTAssertEqual(ConfigStorage(wrappedValue: "Three", "fingers", store: defaults,
                                     configuration: config).wrappedValue, "Three")
    }

    func testOverridesPreserveSavedPreferencesAndUnspecifiedSettings() throws {
        defaults.set(2.5, forKey: "threshold")
        defaults.set(true, forKey: "wrap")
        let config = try load("threshold = 0.75\nnatural = false")
        XCTAssertNil(config.errorMessage)
        let threshold = ConfigStorage(wrappedValue: 1.0, "threshold", store: defaults, configuration: config)
        XCTAssertEqual(threshold.wrappedValue, 0.75)
        threshold.projectedValue.wrappedValue = 4.0
        XCTAssertEqual(threshold.wrappedValue, 0.75)
        XCTAssertEqual(defaults.double(forKey: "threshold"), 2.5)
        XCTAssertTrue(ConfigStorage(wrappedValue: false, "wrap", store: defaults,
                                    configuration: config).wrappedValue)
        XCTAssertFalse(ConfigStorage(wrappedValue: true, "natural", store: defaults,
                                     configuration: config).wrappedValue)
        try FileManager.default.removeItem(at: file)
        let nextLaunch = Configuration(url: file)
        XCTAssertEqual(ConfigStorage(wrappedValue: 1.0, "threshold", store: defaults,
                                     configuration: nextLaunch).wrappedValue, 2.5)
    }

    func testMinimumClampsSavedValuesAndWrites() throws {
        for invalid in [0.0, -2.0, Double.nan, Double.infinity] {
            defaults.set(invalid, forKey: "stepMultiplier")
            let config = Configuration(url: file)
            let storage = ConfigStorage(wrappedValue: 1.0, "stepMultiplier", minimum: 0.1,
                                        store: defaults, configuration: config)
            XCTAssertEqual(storage.wrappedValue, 0.1)

            storage.projectedValue.wrappedValue = -1
            XCTAssertEqual(defaults.double(forKey: "stepMultiplier"), 0.1)
            storage.projectedValue.wrappedValue = 2.5
            XCTAssertEqual(storage.wrappedValue, 2.5)
        }

        let config = try load("stepMultiplier = 0.05")
        let storage = ConfigStorage(wrappedValue: 1.0, "stepMultiplier", minimum: 0.1,
                                    store: defaults, configuration: config)
        XCTAssertEqual(storage.wrappedValue, 0.1)

        let unclamped = ConfigStorage(wrappedValue: 1.0, "stepMultiplier",
                                      store: defaults, configuration: config)
        XCTAssertEqual(unclamped.wrappedValue, 0.05)
    }

    func testAllSupportedKeysAndTOMLSyntax() throws {
        let values = try Configuration.parse("""
        # Quoted keys, literal strings, comments, and scientific notation are TOML.
        "threshold" = 1e0
        wrap = true # inline comment
        natural = false
        skip-empty = true
        fingers = 'Four'
        multiSwipe = false
        maxSteps = 9
        stepMultiplier = 5
        swipeUpOverview = false
        swipeUpFingers = "Three"
        show-empty-workspaces = true
        toggleOverviewShortcut = "cmd+shift+o"
        nextWorkspaceShortcut = "⌘⇧]"
        prevWorkspaceShortcut = "⌃⌥⇧["
        """)
        XCTAssertEqual(values.count, 14)
        XCTAssertEqual(values["threshold"] as? Double, 1.0)
        XCTAssertEqual(values["maxSteps"] as? Int, 9)
        XCTAssertEqual(values["stepMultiplier"] as? Double, 5.0)
        XCTAssertEqual(values["fingers"] as? String, "Four")
        XCTAssertEqual(
            values["toggleOverviewShortcut"] as? ShortcutSpec,
            ShortcutSpec(key: "o", modifiers: ["cmd", "shift"])
        )
        XCTAssertEqual(
            values["nextWorkspaceShortcut"] as? ShortcutSpec,
            ShortcutSpec(key: "]", modifiers: ["cmd", "shift"])
        )
        XCTAssertEqual(
            values["prevWorkspaceShortcut"] as? ShortcutSpec,
            ShortcutSpec(key: "[", modifiers: ["control", "option", "shift"])
        )
    }

    func testIntegerThreshold() throws {
        XCTAssertEqual(try Configuration.parse("threshold = 2")["threshold"] as? Double, 2.0)
    }

    func testShortcutParsing() throws {
        XCTAssertEqual(
            try ShortcutSpec.parse("cmd+shift+o"),
            ShortcutSpec(key: "o", modifiers: ["cmd", "shift"])
        )
        XCTAssertEqual(
            try ShortcutSpec.parse("⌘⇧O"),
            ShortcutSpec(key: "o", modifiers: ["cmd", "shift"])
        )
        XCTAssertEqual(
            try ShortcutSpec.parse("ctrl+alt+delete"),
            ShortcutSpec(key: "delete", modifiers: ["control", "option"])
        )
        XCTAssertEqual(
            try ShortcutSpec.parse("fn+f5"),
            ShortcutSpec(key: "f5", modifiers: ["fn"])
        )
        XCTAssertEqual(
            try ShortcutSpec.parse("return"),
            ShortcutSpec(key: "return", modifiers: [])
        )
        XCTAssertEqual(try ShortcutSpec.parse("cmd+space").key, "space")
        XCTAssertEqual(try ShortcutSpec.parse("↑").key, "up")
        XCTAssertEqual(try ShortcutSpec.parse("⌘⌫").key, "delete")
    }

    func testShortcutDisplayString() throws {
        XCTAssertEqual(try ShortcutSpec.parse("cmd+shift+o").displayString, "⇧⌘O")
        XCTAssertEqual(try ShortcutSpec.parse("ctrl+alt+delete").displayString, "⌃⌥⌫")
    }

    func testEmptyFileHasNoOverrides() throws {
        let config = try load("# No overrides\n")
        XCTAssertTrue(config.values.isEmpty)
        XCTAssertNil(config.errorMessage)
    }

    func testInvalidFilesAreRejectedAtomically() throws {
        for invalid in [
            "wrap =", "wrap = true\nwrap = false", "wrap = 'true'", "maxSteps = 2.5",
            "maxSteps = 1", "maxSteps = 10", "threshold = 0", "threshold = -1.0",
            "threshold = nan", "threshold = inf", "fingers = 'Five'", "swipeUpFingers = 3",
            "menuBarExtraIsInserted = false", "typo = true", "[unexpected]\nwrap = true",
            "toggleOverviewShortcut = ''", "toggleOverviewShortcut = 'bogus'",
            "toggleOverviewShortcut = 'cmd+'", "toggleOverviewShortcut = 'cmd+shift'",
            "nextWorkspaceShortcut = 'shift+'", "prevWorkspaceShortcut = 'foo+bar+o'",
        ] {
            let config = try load("natural = false\n" + invalid)
            XCTAssertNotNil(config.errorMessage, invalid)
            XCTAssertTrue(config.values.isEmpty, invalid)
        }
    }

    func testUnreadableFileReportsAnError() throws {
        try FileManager.default.createDirectory(at: file, withIntermediateDirectories: true)
        let config = Configuration(url: file)
        XCTAssertTrue(config.values.isEmpty)
        XCTAssertNotNil(config.errorMessage)
    }

    func testReloadUpdatesExistingBindingsAndRestoresRemovedKeys() throws {
        defaults.set(2.5, forKey: "threshold")
        let config = try load("threshold = 0.75")
        let threshold = ConfigStorage(wrappedValue: 1.0, "threshold", store: defaults, configuration: config)
        let binding = threshold.projectedValue
        XCTAssertEqual(binding.wrappedValue, 0.75)

        try "threshold = 1.5".write(to: file, atomically: true, encoding: .utf8)
        config.reload()
        XCTAssertEqual(binding.wrappedValue, 1.5)
        XCTAssertEqual(defaults.double(forKey: "threshold"), 2.5)

        try "wrap = true".write(to: file, atomically: true, encoding: .utf8)
        config.reload()
        XCTAssertEqual(binding.wrappedValue, 2.5)
        binding.wrappedValue = 3.0
        XCTAssertEqual(defaults.double(forKey: "threshold"), 3.0)
    }

    func testReloadInvalidFileThenRecoveryAndDeletion() throws {
        let config = try load("wrap = true")
        let wrap = ConfigStorage(wrappedValue: false, "wrap", store: defaults, configuration: config)
        XCTAssertTrue(wrap.wrappedValue)
        try "wrap =".write(to: file, atomically: true, encoding: .utf8)
        config.reload()
        XCTAssertNotNil(config.errorMessage)
        XCTAssertTrue(config.fileExists)
        XCTAssertFalse(wrap.wrappedValue)

        try "wrap = true".write(to: file, atomically: true, encoding: .utf8)
        config.reload()
        XCTAssertNil(config.errorMessage)
        XCTAssertTrue(wrap.wrappedValue)

        try FileManager.default.removeItem(at: file)
        config.reload()
        XCTAssertNil(config.errorMessage)
        XCTAssertFalse(config.fileExists)
        XCTAssertFalse(wrap.wrappedValue)
    }

    func testFilePresenceRefreshDetectsNewEmptyFile() throws {
        let config = Configuration(url: file)
        XCTAssertFalse(config.fileExists)
        try "".write(to: file, atomically: true, encoding: .utf8)
        config.refreshFilePresence()
        XCTAssertTrue(config.fileExists)
        config.reload()
        XCTAssertTrue(config.values.isEmpty)
        XCTAssertNil(config.errorMessage)
    }

    func testRequestedPath() {
        XCTAssertEqual(Configuration.fileURL.path,
                       FileManager.default.homeDirectoryForCurrentUser.path + "/.config/swipeareospace/config.toml")
    }
}
