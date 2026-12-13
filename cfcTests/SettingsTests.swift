import Foundation
import SwiftUI
import Testing
@testable import cfc

@MainActor
struct SettingsTests {
    @Test
    func systemPreferencesFollowChangesAndExplicitChoicesPersist() throws {
        let suite = "cfc.settings.tests.\(UUID().uuidString)"
        let store = try #require(UserDefaults(suiteName: suite))
        defer { store.removePersistentDomain(forName: suite) }

        let theme = AppStorage(wrappedValue: AppTheme.system, "theme", store: store)
        let language = AppStorage(wrappedValue: AppLanguage.system, "language", store: store)
        #expect(theme.wrappedValue.colorScheme == nil)
        for system in [Locale(identifier: "en-US"), Locale(identifier: "zh-Hant-TW")] {
            #expect(language.wrappedValue.locale(system: system) == system)
        }

        theme.wrappedValue = .dark
        language.wrappedValue = .brazilianPortuguese
        let savedTheme = AppStorage(wrappedValue: AppTheme.system, "theme", store: store)
        let savedLanguage = AppStorage(wrappedValue: AppLanguage.system, "language", store: store)
        #expect(savedTheme.wrappedValue.colorScheme == .dark)
        #expect(savedLanguage.wrappedValue.locale(system: .current).identifier == "pt-BR")
        #expect(AppTheme.light.colorScheme == .light)
    }

    @Test
    func languageChoicesKeepRegionAndScriptVariantsDistinct() {
        let choices = AppLanguage.allCases
        #expect(choices.first == .system)
        #expect(Set(choices.compactMap(\.nativeName)).count == 28)
        #expect(AppLanguage.traditionalChinese.locale(system: .current).language.script == "Hant")
        #expect(AppLanguage.arabic.locale(system: .current).language.characterDirection == .rightToLeft)
        #expect(AppLanguage.latinAmericanSpanish.rawValue == "es-419")
        #expect(AppLanguage.portuguese.rawValue != AppLanguage.brazilianPortuguese.rawValue)
    }

    @Test
    func edgeSwipeDismissesOnlyForLongOrFastInwardMotion() {
        #expect(!SwipeBack.shouldReturn(width: 402, distance: 70, vertical: 0, projected: 100))
        #expect(!SwipeBack.shouldReturn(width: 402, distance: 100, vertical: -200, projected: 400))
        #expect(!SwipeBack.shouldReturn(width: 402, distance: -260, vertical: 0, projected: -300))
        #expect(SwipeBack.shouldReturn(width: 402, distance: 201, vertical: 5, projected: 201))
        #expect(SwipeBack.shouldReturn(width: 375, distance: 80, vertical: 4, projected: 290))
    }

    @Test(arguments: [false, true])
    func settingsCannotInterruptReceptionOrPause(paused: Bool) {
        var scanner = ScannerState()
        let progress = TransferProgress(id: 3, received: 5, total: 20)
        scanner.handle(.progress(.micro, progress))
        if paused { scanner.togglePause() }
        let feedID = scanner.feed.id
        scanner.openSettings()
        #expect(!scanner.showingSettings)
        #expect(scanner.feed.id == feedID)
        #expect(scanner.mode == .micro)
        #expect(!scanner.canSwitchMode)
        #expect(scanner.reception.progress == progress)
        #expect(scanner.reception.isPaused == paused)
        #expect(scanner.request(active: true) == (paused ? .preview : .scan(feedID)))
    }

    @Test
    func settingsFollowModeAvailabilityAfterResumeAndCancellation() {
        var scanner = ScannerState()
        scanner.handle(.progress(.mini, .init(id: 8, received: 2, total: 3)))
        scanner.togglePause()
        scanner.togglePause()
        scanner.openSettings()
        #expect(!scanner.showingSettings)
        scanner.togglePause()
        scanner.cancelReception()
        scanner.openSettings()
        #expect(scanner.showingSettings)
        #expect(scanner.request(active: true) == .suspend)
        scanner.closeSettings()
        #expect(scanner.request(active: true) == .scan(scanner.feed.id))
    }

    @Test
    func pendingFileWaitsForSettingsToCloseAndLocksBothActionsUntilExportFinishes() {
        var scanner = ScannerState()
        scanner.openSettings()
        #expect(scanner.showingSettings)
        let file = ReceivedFile(name: "file.bin", data: Data([4]))
        scanner.handle(.received(8, .mini, file))
        #expect(!scanner.exporting)
        scanner.closeSettings()
        #expect(scanner.exporting)
        #expect(scanner.received?.data == file.data)
        scanner.openSettings()
        #expect(!scanner.showingSettings)
        #expect(!scanner.canSwitchMode)
        scanner.finishExport()
        scanner.openSettings()
        #expect(scanner.showingSettings)
        #expect(scanner.canSwitchMode)
    }
}
