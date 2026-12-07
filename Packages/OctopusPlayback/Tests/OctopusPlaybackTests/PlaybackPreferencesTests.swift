import XCTest
import Foundation
@testable import OctopusPlayback

@MainActor
final class PlaybackPreferencesTests: XCTestCase {

    func test_defaults_areSafeForFirstLaunch() {
        let (preferences, _, _) = makePreferences()

        XCTAssertEqual(preferences.videoFit, .fit)
        // Varsayılan **Kararlı**: takılan bir yayın, geç açılan yayından
        // daha kötü bir ilk izlenim bırakıyor.
        XCTAssertEqual(preferences.liveBuffer, .stable)
        XCTAssertTrue(preferences.autoReconnect)
        XCTAssertTrue(preferences.useFallbackEngine)
    }

    func test_allPlaybackSettingsPersist() {
        let (preferences, store, suite) = makePreferences()
        defer { store.removePersistentDomain(forName: suite) }

        preferences.videoFit = .fill
        preferences.liveBuffer = .stable
        preferences.autoReconnect = false
        preferences.useFallbackEngine = false

        let restored = PlaybackPreferences(store: store)

        XCTAssertEqual(restored.videoFit, .fill)
        XCTAssertEqual(restored.liveBuffer, .stable)
        XCTAssertFalse(restored.autoReconnect)
        XCTAssertFalse(restored.useFallbackEngine)
    }

    func test_controlsAutoHideDefaultsOnAndPersistsUserChoice() {
        let (preferences, store, suite) = makePreferences()
        defer { store.removePersistentDomain(forName: suite) }
        XCTAssertTrue(preferences.autoHidesControls, "Varsayılan iOS video davranışı: denetimler gizlenir")

        preferences.autoHidesControls = false

        XCTAssertFalse(PlaybackPreferences(store: store).autoHidesControls)
    }

    func test_controlsAutoHideReadsTextualBooleanFromLaunchArguments() {
        // `-playback.autoHidesControls NO` biçimindeki açılış argümanı
        // varsayılanlara metin olarak düşer; tercih bunu da okumalı.
        let (_, store, suite) = makePreferences()
        defer { store.removePersistentDomain(forName: suite) }
        store.set("NO", forKey: "playback.autoHidesControls")

        XCTAssertFalse(PlaybackPreferences(store: store).autoHidesControls)
    }

    private func makePreferences() -> (PlaybackPreferences, UserDefaults, String) {
        let suite = "PlaybackPreferencesTests.\(UUID().uuidString)"
        let store = UserDefaults(suiteName: suite) ?? .standard
        store.removePersistentDomain(forName: suite)
        return (PlaybackPreferences(store: store), store, suite)
    }
}
