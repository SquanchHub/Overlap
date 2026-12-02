import XCTest

// AI assistance: docs/ai-assistance/2026-11-18-kush-arora-t24-ui-target.md.
final class OverlapLaunchUITests: XCTestCase {
  override func setUpWithError() throws {
    continueAfterFailure = false
  }

  @MainActor
  func testLaunchShowsSignIn() {
    let app = XCUIApplication()
    app.launchArguments = ["-useFakeServices", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
    app.launch()
    XCTAssertTrue(app.staticTexts["Overlap"].waitForExistence(timeout: 15))
    XCTAssertTrue(app.textFields.firstMatch.exists)
    XCTAssertTrue(app.secureTextFields.firstMatch.exists)
  }
  @MainActor
  func testRegistrationShowsTheSharedFormAndCanReturnToSignIn() {
    let app = XCUIApplication()
    app.launchArguments = ["-useFakeServices", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
    app.launch()
    let switchMode = app.buttons["login.signUp"]
    XCTAssertTrue(switchMode.waitForExistence(timeout: 15))
    switchMode.tap()
    XCTAssertTrue(app.staticTexts["Create your account"].exists)
    XCTAssertTrue(app.textFields["login.email"].exists)
    XCTAssertTrue(app.secureTextFields["login.password"].exists)
    XCTAssertFalse(app.buttons["login.createAccount"].isEnabled)
    switchMode.tap()
    XCTAssertTrue(app.buttons["login.signIn"].exists)
  }

}
