import XCTest

// AI assistance: docs/ai-assistance/2026-11-19-kush-arora-t24-live-verification.md.
final class LiveFirebaseFlowUITests: XCTestCase {
  @MainActor
  private func tap(_ element: XCUIElement, in app: XCUIApplication) {
    dismissPasswordPrompt(in: app)
    XCTAssertTrue(element.waitForExistence(timeout: 30))
    for _ in 0..<6 {
      if element.isHittable { break }
      app.swipeUp()
    }
    XCTAssertTrue(element.isHittable)
    element.tap()
  }

  @MainActor
  private func dismissPasswordPrompt(in app: XCUIApplication, wait: Bool = false) {
    for application in [app, XCUIApplication(bundleIdentifier: "com.apple.springboard")] {
      let notNow = application.buttons["Not Now"]
      if wait ? notNow.waitForExistence(timeout: 2) : notNow.exists,
        application.buttons["Save"].exists
      {
        notNow.tap()
        return
      }
    }
  }

  @MainActor
  private func authenticate(
    email: String, password: String, creating: Bool, in app: XCUIApplication
  ) {
    let field = app.textFields.firstMatch
    XCTAssertTrue(field.waitForExistence(timeout: 30))
    field.tap()
    field.typeText(email)
    app.secureTextFields.firstMatch.tap()
    app.secureTextFields.firstMatch.typeText(password)
    if creating { tap(app.buttons["Create account"], in: app) }
    tap(app.buttons[creating ? "Create account" : "Sign in"], in: app)
    dismissPasswordPrompt(in: app, wait: true)
    if creating { tap(app.buttons["Skip"], in: app) }
  }

  @MainActor
  private func signOut(in app: XCUIApplication) {
    tap(app.buttons["Account"], in: app)
    tap(app.buttons["Sign out"], in: app)
    XCTAssertTrue(app.textFields.firstMatch.waitForExistence(timeout: 30))
  }

  @MainActor
  private func homeRow(in app: XCUIApplication) -> XCUIElement {
    app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "home.row.")).firstMatch
  }

  @MainActor
  private func expectLabel(_ label: String, on element: XCUIElement) {
    XCTAssertTrue(element.waitForExistence(timeout: 30))
    let expected = XCTNSPredicateExpectation(
      predicate: NSPredicate(format: "label == %@", label), object: element)
    XCTAssertEqual(XCTWaiter.wait(for: [expected], timeout: 20), .completed)
  }

  @MainActor
  private func expectGroup(_ count: Int, in app: XCUIApplication) {
    let cell = app.descendants(matching: .any)["session.cell.0"]
    let expected = XCTNSPredicateExpectation(
      predicate: NSPredicate(format: "label CONTAINS %@", ", \(count) of 2 free"), object: cell)
    XCTAssertEqual(XCTWaiter.wait(for: [expected], timeout: 20), .completed)
    expectLabel("Saved", on: app.staticTexts["session.status"])
  }

  @MainActor
  func testLiveAccountsSessionsAndCalendarSurviveRelaunch() throws {
    try XCTSkipUnless(ProcessInfo.processInfo.environment["OVERLAP_FIREBASE_UI_CHECKS"] == "1")
    continueAfterFailure = false
    let manifest = URL.documentsDirectory.appending(path: "LiveFirebaseUIVerification.json")
    XCTAssertFalse(
      FileManager.default.fileExists(atPath: manifest.path), "Clean up the prior live run first")
    let id = UUID().uuidString.lowercased()
    let emails = ["overlap-ui-host-\(id)@example.com", "overlap-ui-guest-\(id)@example.com"]
    try JSONEncoder().encode(emails).write(to: manifest, options: .atomic)
    let password = UUID().uuidString + "aA7!"
    let app = XCUIApplication()
    // T-35: -skipNamePrompt skips the first-time name prompt. AI assistance: Claude (Claude Opus 5.5);
    // see docs/ai-assistance/2026-12-03-arsalan-ahmad-t35-friends.md.
    app.launchArguments = ["-skipNamePrompt", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
    app.launch()
    if app.buttons["home.start"].waitForExistence(timeout: 3) { signOut(in: app) }
    authenticate(email: emails[0], password: password, creating: true, in: app)
    tap(app.buttons["home.start"], in: app)
    let name = app.textFields["start.name"]
    XCTAssertTrue(name.waitForExistence(timeout: 30))
    name.tap()
    name.typeText("UI verification")
    tap(app.buttons["start.create"], in: app)
    let codeText = app.staticTexts["start.code"]
    XCTAssertTrue(codeText.waitForExistence(timeout: 30))
    let code = codeText.label.replacingOccurrences(of: " ", with: "")
    XCTAssertEqual(code.count, 6)
    tap(app.buttons["start.invite"], in: app)
    // A native activity sheet must appear, then return to the created session.
    XCTAssertTrue(app.otherElements["ActivityListView"].waitForExistence(timeout: 15))
    // Copy is a local share action; it exercises the sheet without sending an invitation.
    tap(app.staticTexts["Copy"].firstMatch, in: app)
    tap(app.buttons["start.open"], in: app)
    expectLabel("UI verification", on: app.staticTexts["session.name"])
    tap(app.buttons["session.cell.0"], in: app)
    tap(app.buttons["session.confirm"], in: app)
    expectLabel("Saved", on: app.staticTexts["session.status"])
    tap(app.buttons["session.home"], in: app)
    XCTAssertTrue(homeRow(in: app).waitForExistence(timeout: 30))
    signOut(in: app)

    authenticate(email: emails[1], password: password, creating: true, in: app)
    tap(app.buttons["home.join"], in: app)
    let codeField = app.textFields["join.code"]
    XCTAssertTrue(codeField.waitForExistence(timeout: 30))
    codeField.tap()
    codeField.typeText(String(code.prefix(3)).lowercased() + "-" + code.suffix(3))
    tap(app.buttons["join.submit"], in: app)
    expectLabel("UI verification", on: app.staticTexts["session.name"])
    tap(app.buttons["session.cell.0"], in: app)
    tap(app.buttons["session.confirm"], in: app)
    expectGroup(2, in: app)
    app.terminate()
    app.launch()
    tap(homeRow(in: app), in: app)
    expectGroup(2, in: app)
    tap(app.buttons["session.home"], in: app)
    signOut(in: app)

    // Bad credentials stay on Login; retry with the host's real temporary credentials.
    authenticate(email: emails[0], password: "IncorrectPassword42!", creating: false, in: app)
    XCTAssertTrue(app.staticTexts["Email or password is incorrect."].waitForExistence(timeout: 30))
    XCTAssertFalse(app.buttons["home.start"].exists)
    app.terminate()
    app.launch()
    authenticate(email: emails[0], password: password, creating: false, in: app)
    tap(homeRow(in: app), in: app)
    expectGroup(2, in: app)
    tap(app.buttons["session.home"], in: app)

    tap(app.tabBars.buttons["Sessions"], in: app)
    tap(homeRow(in: app), in: app)
    expectGroup(2, in: app)
    tap(app.buttons["session.home"], in: app)
    tap(app.tabBars.buttons["Friends"], in: app)
    XCTAssertTrue(app.staticTexts["No friends yet"].waitForExistence(timeout: 15))

    // Use next month so the personal Calendar slot is always in the future.
    tap(app.tabBars.buttons["Calendar"], in: app)
    tap(app.buttons["calendar.next"], in: app)
    let calendarCell = app.buttons["calendar.slot.540"]
    tap(calendarCell, in: app)
    XCTAssertTrue(calendarCell.isSelected)
    XCTAssertTrue(
      app.staticTexts.matching(
        NSPredicate(format: "label BEGINSWITH %@", "Saved to your account.")
      ).firstMatch
        .waitForExistence(timeout: 30))
    app.terminate()
    app.launch()
    tap(app.tabBars.buttons["Calendar"], in: app)
    tap(app.buttons["calendar.next"], in: app)
    XCTAssertTrue(calendarCell.waitForExistence(timeout: 30))
    let selected = XCTNSPredicateExpectation(
      predicate: NSPredicate(format: "selected == true"), object: calendarCell)
    XCTAssertEqual(XCTWaiter.wait(for: [selected], timeout: 20), .completed)
    tap(app.tabBars.buttons["Home"], in: app)
    signOut(in: app)
  }
}
