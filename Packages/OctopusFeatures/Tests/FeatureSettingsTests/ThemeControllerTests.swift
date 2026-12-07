import XCTest
import SwiftUI
// `@testable` değil: ThemeController'ın tamamı public API ve farklı bir
// paketten geliyor. Testler onu uygulamanın gördüğü yüzeyden kullanmalı.
import OctopusDesignSystem

/// Vurgu rengi: gömülü mavi ürün kimliği ve kalıcı kullanıcı tonu.
@MainActor
final class ThemeControllerTests: XCTestCase {

    private var store: UserDefaults!
    private let suiteName = "theme.tests"

    override func setUp() {
        super.setUp()
        UserDefaults().removePersistentDomain(forName: suiteName)
        store = UserDefaults(suiteName: suiteName)
    }

    override func tearDown() {
        UserDefaults().removePersistentDomain(forName: suiteName)
        super.tearDown()
    }

    // MARK: - Kontrast

    func test_brightAccentsUseDarkButtonText() {
        for selection in Theme.BrandColor.allCases {
            XCTAssertEqual(Theme.contentColor(on: selection.color), Color.black)
        }
    }

    func test_darkSurfaceUsesLightButtonText() {
        XCTAssertEqual(Theme.contentColor(on: Theme.Palette.surface), Color.white)
    }

    // MARK: - Seçim

    func test_defaultsToProductBlueWhenNothingSelected() {
        let controller = ThemeController(store: store)
        XCTAssertEqual(controller.selection, .default)
        XCTAssertEqual(controller.accent, Theme.Palette.accent)
    }

    func test_userSelectionChangesAccent() {
        let controller = ThemeController(store: store)
        controller.select(.purple)

        XCTAssertEqual(controller.accent, Theme.BrandColor.purple.color)
    }

    func test_returningToDefaultRestoresProductBlue() {
        let controller = ThemeController(store: store)
        controller.select(.orange)
        controller.select(.default)

        XCTAssertEqual(controller.accent, Theme.Palette.accent)
    }

    // MARK: - Kalıcılık

    func test_userSelectionSurvivesRelaunch() {
        let first = ThemeController(store: store)
        first.select(.green)

        let second = ThemeController(store: store)
        XCTAssertEqual(second.selection, .green)
        XCTAssertEqual(second.accent, Theme.BrandColor.green.color)
    }
}
