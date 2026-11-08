//
//  SaltbookUITests.swift
//  SaltbookUITests
//
//  Created by Edouard Clocheret on 07/11/2026.
//

import XCTest

final class SaltbookUITests: XCTestCase {

    override func setUpWithError() throws {
        // Put setup code here. This method is called before the invocation of each test method in the class.

        // In UI tests it is usually best to stop immediately when a failure occurs.
        continueAfterFailure = false

        // In UI tests it’s important to set the initial state - such as interface orientation - required for your tests before they run. The setUp method is a good place to do this.
    }

    override func tearDownWithError() throws {
        // Put teardown code here. This method is called after the invocation of each test method in the class.
    }

    @MainActor
    private func launch(_ argument: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [argument]
        app.launch()
        return app
    }

    @MainActor
    func testEmptyLogbookOpensNewTripAndSettings() throws {
        let app = launch("-uiTesting")
        XCTAssertTrue(app.staticTexts["No trips yet"].waitForExistence(timeout: 5))

        app.buttons["Start trip"].tap()
        XCTAssertTrue(app.navigationBars["New trip"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["Start sailing"].exists)
        app.buttons["Cancel"].tap()

        app.buttons["Settings"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["Speed, Knots"].exists)
        app.buttons["Done"].tap()
        XCTAssertTrue(app.staticTexts["No trips yet"].waitForExistence(timeout: 3))
    }

    @MainActor
    func testTripPageShowsStats() throws {
        let app = launch("-sampleData")
        let latest = app.buttons.containing(NSPredicate(format: "label CONTAINS 'Block Island run'")).firstMatch
        XCTAssertTrue(latest.waitForExistence(timeout: 5))
        latest.tap()

        XCTAssertTrue(app.staticTexts["Block Island run"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["At anchor"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Top speed"].exists)
        XCTAssertTrue(app.buttons["Edit"].exists)
    }

    @MainActor
    func testLaunchPerformance() throws {
        // This measures how long it takes to launch your application.
        measure(metrics: [XCTApplicationLaunchMetric()]) {
            XCUIApplication().launch()
        }
    }
}
