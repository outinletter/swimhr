import XCTest

/// Captures App Store screenshots of the watch app in demo mode.
final class WatchScreenshotTests: XCTestCase {
    func testScreenshots() throws {
        for (page, name) in [(1, "1-Metrics"), (2, "2-HeartRange"), (0, "3-Controls")] {
            let app = XCUIApplication()
            app.launchArguments = ["-SwimHRDemo", "-SwimHRDemoPage", "\(page)"]
            app.launch()
            sleep(3)
            let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            shot.name = name
            shot.lifetime = .keepAlways
            add(shot)
            app.terminate()
        }
    }
}
