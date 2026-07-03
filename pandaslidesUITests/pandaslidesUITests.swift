//
//  pandaslidesUITests.swift
//  pandaslidesUITests
//
//  Created by panda on 7/3/26.
//

import XCTest

final class pandaslidesUITests: XCTestCase {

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
    func testOperatorWorkspaceLoadsDemoProject() throws {
        let app = XCUIApplication()
        app.launch()

        XCTAssertTrue(app.staticTexts["Rundown"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Inspector"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.buttons["Go Live"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.buttons["Monitor"].exists)
        XCTAssertTrue(app.buttons["Display"].exists)
    }

    @MainActor
    func testMonitorWindowTogglesOpen() throws {
        let app = XCUIApplication()
        app.launch()

        XCTAssertTrue(app.buttons["Monitor"].waitForExistence(timeout: 5))
        app.buttons["Monitor"].click()

        XCTAssertTrue(app.windows["PandaSlides Stage"].waitForExistence(timeout: 3))
    }

    @MainActor
    func testLaunchPerformance() throws {
        if #available(macOS 10.15, iOS 13.0, tvOS 13.0, watchOS 7.0, *) {
            // This measures how long it takes to launch your application.
            measure(metrics: [XCTApplicationLaunchMetric()]) {
                XCUIApplication().launch()
            }
        }
    }
}
