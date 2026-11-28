import XCTest

final class CatinderUITests: XCTestCase {
    func testStarterApplicationLaunches() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
    }

    func testFavoriteIsIdempotentAndCanBeRemoved() {
        let app = XCUIApplication()
        app.launchEnvironment["CATINDER_RESET"] = "1"
        app.launchEnvironment["CATINDER_SCENARIO"] = "success"
        app.launch()

        let name = app.staticTexts["cat.name"]
        XCTAssertTrue(name.waitForExistence(timeout: 4))
        app.buttons["cat.favorite"].tap()
        app.buttons["cat.favorite"].tap()
        app.buttons["nav.favorites"].tap()

        let milo = app.staticTexts["favorite.milo"]
        XCTAssertTrue(milo.waitForExistence(timeout: 2))
        XCTAssertEqual(app.staticTexts.matching(identifier: "favorite.milo").count, 1)
        app.buttons["favorite.remove.milo"].tap()
        XCTAssertTrue(app.staticTexts["favorites.empty"].waitForExistence(timeout: 2))
    }

    func testTabbyFilterShowsMiloFirst() {
        let app = XCUIApplication()
        app.launchEnvironment["CATINDER_RESET"] = "1"
        app.launchEnvironment["CATINDER_SCENARIO"] = "success"
        app.launch()

        XCTAssertTrue(app.staticTexts["cat.name"].waitForExistence(timeout: 4))
        app.buttons["breed.selection"].tap()
        let tabby = app.buttons["breed.tabby"]
        XCTAssertTrue(tabby.waitForExistence(timeout: 2))
        tabby.tap()
        XCTAssertTrue(app.staticTexts["cat.name"].waitForExistence(timeout: 4))
        XCTAssertEqual(app.staticTexts["cat.name"].value as? String, "milo")
        XCTAssertEqual(app.buttons["breed.selection"].value as? String, "tabby")
    }
}
