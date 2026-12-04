import XCTest

// AI assistance: docs/ai-assistance/2026-11-18-kush-arora-t24-ui-flows.md
// and docs/ai-assistance/2026-11-19-kush-arora-t24-test-integration.md.
// T-27: docs/ai-assistance/2026-11-19-kush-arora-t27-final-time-banner.md.
// T-27: docs/ai-assistance/2026-11-19-kush-arora-t27-add-to-calendar.md.
// T-25a: docs/ai-assistance/2026-11-29-vincent-zhou-t25a-calendar-import.md.
final class SessionFlowUITests: XCTestCase {
  override func setUpWithError() throws {
    continueAfterFailure = false
  }

  @MainActor
  private func launch(_ extraArguments: [String] = []) -> XCUIApplication {
    addUIInterruptionMonitor(withDescription: "Password AutoFill") { alert in
      let notNow = alert.buttons["Not Now"]
      guard alert.buttons["Save"].exists, notNow.exists else { return false }
      notNow.tap()
      return true
    }
    let app = XCUIApplication()
    // T-35: -skipNamePrompt skips the first-time name prompt. AI assistance: Claude (Claude Opus 5.5);
    // see docs/ai-assistance/2026-12-03-arsalan-ahmad-t35-friends.md.
    app.launchArguments =
      [
        "-useFakeServices", "-uiTestSession", "-skipNamePrompt", "-AppleLanguages", "(en)",
        "-AppleLocale",
        "en_US",
      ] + extraArguments
    app.launch()
    XCTAssertTrue(app.textFields.firstMatch.waitForExistence(timeout: 20))
    return app
  }

  @MainActor
  private func dismissPasswordPrompt(in app: XCUIApplication, timeout: TimeInterval = 0) {
    let applications = [app, XCUIApplication(bundleIdentifier: "com.apple.springboard")]
    for application in applications {
      // Password AutoFill can present a custom sheet rather than an XCUI Alert.
      let notNow = application.buttons["Not Now"]
      let exists = timeout > 0 ? notNow.waitForExistence(timeout: timeout) : notNow.exists
      if exists, application.buttons["Save"].exists {
        notNow.tap()
        return
      }
    }
  }

  @MainActor
  private func tap(_ element: XCUIElement, in app: XCUIApplication) {
    dismissPasswordPrompt(in: app)
    XCTAssertTrue(element.waitForExistence(timeout: 15))
    // Wait for sheet/navigation transitions before attempting to scroll an offscreen control.
    let ready = XCTNSPredicateExpectation(
      predicate: NSPredicate(format: "hittable == true"), object: element)
    if XCTWaiter.wait(for: [ready], timeout: 3) != .completed {
      for _ in 0..<4 {
        if element.isHittable { break }
        app.swipeUp()
      }
    }
    if !element.isHittable {
      let screenshot = XCTAttachment(screenshot: app.screenshot())
      screenshot.lifetime = .keepAlways
      add(screenshot)
      print(app.debugDescription)
      print(XCUIApplication(bundleIdentifier: "com.apple.springboard").debugDescription)
      let hierarchy = XCTAttachment(string: app.debugDescription)
      hierarchy.lifetime = .keepAlways
      add(hierarchy)
    }
    XCTAssertTrue(element.isHittable)
    element.tap()
  }

  @MainActor
  private func homeStart(in app: XCUIApplication) -> XCUIElement {
    app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Start session")).firstMatch
  }

  @MainActor
  private func signUp(in app: XCUIApplication, expectGuide: Bool = true) {
    tap(app.buttons["login.signUp"], in: app)
    let email = app.textFields["login.email"]
    email.tap()
    email.typeText("ui-\(UUID().uuidString.lowercased())@example.com")
    tap(app.buttons["login.passwordVisibility"], in: app)
    let password = app.textFields["login.password"]
    password.tap()
    password.typeText("Schedule42!")
    tap(app.buttons["login.createAccount"], in: app)
    dismissPasswordPrompt(in: app, timeout: 3)
    if expectGuide {
      tap(app.buttons["Skip"], in: app)
      XCTAssertTrue(homeStart(in: app).waitForExistence(timeout: 15))
    }
  }

  @MainActor
  private func replaceCode(_ value: String, in app: XCUIApplication) {
    let field = app.textFields["join.code"]
    XCTAssertTrue(field.waitForExistence(timeout: 15))
    field.tap()
    let existing = field.value as? String ?? ""
    field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: existing.count))
    field.typeText(value)
  }

  @MainActor
  func testSignUpReachesHome() {
    let app = launch()
    signUp(in: app)
    XCTAssertTrue(homeStart(in: app).exists)
  }

  @MainActor
  func testStartShowsCodeAndOpensCreatedSession() {
    let app = launch()
    signUp(in: app)
    tap(homeStart(in: app), in: app)
    let name = app.textFields["start.name"]
    XCTAssertTrue(name.waitForExistence(timeout: 15))
    name.tap()
    name.typeText("Project planning")
    tap(app.buttons["start.create"], in: app)
    let code = app.staticTexts["start.code"]
    XCTAssertTrue(code.waitForExistence(timeout: 15))
    let compactCode = code.label.replacingOccurrences(of: " ", with: "")
    XCTAssertEqual(compactCode.count, 6)
    XCTAssertTrue(app.buttons["start.copy"].exists)
    XCTAssertTrue(app.buttons["start.invite"].exists)
    tap(app.buttons["start.open"], in: app)
    let title = app.staticTexts["session.name"]
    XCTAssertTrue(title.waitForExistence(timeout: 15))
    XCTAssertEqual(title.label, "Project planning")
    tap(app.buttons["session.home"], in: app)
    XCTAssertTrue(homeStart(in: app).waitForExistence(timeout: 15))
    // T-22: Home lists the new session from the session service.
    let row = app.buttons.matching(
      NSPredicate(
        format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "home.row.", "Project planning")
    ).firstMatch
    XCTAssertTrue(row.waitForExistence(timeout: 15))
    XCTAssertTrue(row.label.contains("Host"))
  }

  @MainActor
  func testHostConfirmsFinalTimeAndSeesItOnHome() {
    let app = launch()
    signUp(in: app)
    tap(homeStart(in: app), in: app)
    let name = app.textFields["start.name"]
    XCTAssertTrue(name.waitForExistence(timeout: 15))
    name.tap()
    name.typeText("Final time check")
    tap(app.buttons["start.create"], in: app)
    tap(app.buttons["start.open"], in: app)
    tap(app.buttons["session.mode.group"], in: app)
    // Tomorrow's first half-hour remains in the future regardless of today's clock.
    let slot = app.buttons["session.cell.28"]
    tap(slot, in: app)
    // Compact popovers omit the Cancel row on iOS 26; tapping outside cancels.
    if app.buttons["Cancel"].exists {
      tap(app.buttons["Cancel"], in: app)
    } else {
      app.coordinate(withNormalizedOffset: CGVector(dx: 0.05, dy: 0.2)).tap()
    }
    XCTAssertFalse(app.staticTexts["session.final"].exists)
    tap(slot, in: app)
    // SwiftUI exposes nested buttons for a tagged alert action on iOS 26.
    let confirmations = app.alerts.buttons.matching(identifier: "session.final.set")
    XCTAssertTrue(confirmations.firstMatch.waitForExistence(timeout: 10))
    let confirm = confirmations.allElementsBoundByIndex.last!
    XCTAssertTrue(confirm.isHittable)
    confirm.tap()
    let banner = app.staticTexts["session.final"]
    XCTAssertTrue(banner.waitForExistence(timeout: 10))
    XCTAssertTrue(banner.label.contains("8:00"))
    tap(app.buttons["session.home"], in: app)
    let row = app.buttons.matching(
      NSPredicate(
        format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "home.row.", "Final time check"
      )
    ).firstMatch
    XCTAssertTrue(row.waitForExistence(timeout: 15))
    XCTAssertTrue(row.label.contains("8:00"))
    tap(row, in: app)
    XCTAssertTrue(app.staticTexts["session.final"].waitForExistence(timeout: 10))
    tap(app.buttons["session.addToCalendar"], in: app)
    XCTAssertTrue(app.navigationBars["New Event"].waitForExistence(timeout: 15))
    XCTAssertTrue(
      app.textFields.matching(NSPredicate(format: "value == %@", "Final time check")).firstMatch
        .exists)
    tap(app.buttons["Cancel"], in: app)
    XCTAssertTrue(app.staticTexts["session.final"].waitForExistence(timeout: 10))
  }

  @MainActor
  func testJoinRejectsInvalidCodesThenOpensSharedSession() {
    let app = launch()
    signUp(in: app)
    let join = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Join session"))
      .firstMatch
    tap(join, in: app)
    for code in ["O0O0O0", "234567"] {
      replaceCode(code, in: app)
      tap(app.buttons["join.submit"], in: app)
      XCTAssertTrue(app.staticTexts["join.error"].waitForExistence(timeout: 15))
      XCTAssertFalse(app.staticTexts["session.name"].exists)
    }
    replaceCode("k7m-q2x", in: app)
    tap(app.buttons["join.submit"], in: app)
    let title = app.staticTexts["session.name"]
    XCTAssertTrue(title.waitForExistence(timeout: 15))
    XCTAssertEqual(title.label, "Study group")
    // T-22: the joined session is on Home, and its row opens it again.
    tap(app.buttons["session.home"], in: app)
    let row = app.buttons["home.row.ui-test-session"]
    XCTAssertTrue(row.waitForExistence(timeout: 15))
    XCTAssertTrue(row.label.contains("Study group"))
    XCTAssertFalse(row.label.contains("Host"))
    tap(row, in: app)
    XCTAssertTrue(app.staticTexts["session.name"].waitForExistence(timeout: 15))
  }

  @MainActor
  func testInviteWaitsForSignUpAndExplicitJoin() {
    let app = launch()
    app.open(URL(string: "overlap://join?code=k7m-q2x")!)
    signUp(in: app, expectGuide: false)
    let code = app.textFields["join.code"]
    XCTAssertTrue(code.waitForExistence(timeout: 15))
    XCTAssertEqual(code.value as? String, "K7MQ2X")
    XCTAssertFalse(app.staticTexts["session.name"].exists)
    tap(app.buttons["join.submit"], in: app)
    let title = app.staticTexts["session.name"]
    XCTAssertTrue(title.waitForExistence(timeout: 15))
    XCTAssertEqual(title.label, "Study group")
  }

  // T-22; AI assistance: docs/ai-assistance/2026-11-19-vincent-zhou-t22-session-screen.md.
  @MainActor
  func testToggleAndConfirmShowsTheGroupCount() {
    let app = launch()
    signUp(in: app)
    let join = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Join session"))
      .firstMatch
    tap(join, in: app)
    replaceCode("K7MQ2X", in: app)
    tap(app.buttons["join.submit"], in: app)

    let status = app.staticTexts["session.status"]
    XCTAssertTrue(status.waitForExistence(timeout: 15))
    XCTAssertEqual(status.label, "Not confirmed yet")
    XCTAssertTrue(app.buttons["session.confirm"].isEnabled)

    // Slot 0 is 8:00 AM on the fixture's first day, which is today, so it starts on screen.
    let cell = app.buttons["session.cell.0"]
    tap(cell, in: app)
    XCTAssertTrue(cell.label.hasSuffix(", available"))
    XCTAssertTrue(cell.isSelected)
    tap(cell, in: app)
    XCTAssertTrue(cell.label.hasSuffix(", not available"))
    tap(cell, in: app)

    tap(app.buttons["session.confirm"], in: app)
    // Confirm switches to Group: the fixture host hasn't responded, so 1 of 2 are free. Slot 0
    // may already have started today, which adds ", already started" after the count (T-29).
    let groupCell = app.descendants(matching: .any)["session.cell.0"]
    let counted = XCTNSPredicateExpectation(
      predicate: NSPredicate(format: "label CONTAINS %@", ", 1 of 2 free"), object: groupCell)
    XCTAssertEqual(XCTWaiter.wait(for: [counted], timeout: 10), .completed)
    XCTAssertEqual(status.label, "Saved")
    XCTAssertEqual(app.staticTexts["session.responded"].label, "1 of 2 responded")
    XCTAssertFalse(app.buttons["session.confirm"].exists)

    // Recreate the screen through Home to verify the confirmed selection loads again.
    tap(app.buttons["session.home"], in: app)
    tap(app.buttons["home.row.ui-test-session"], in: app)
    // Confirmed sessions reopen in Group mode; return to My Times to edit.
    tap(app.buttons["session.mode.mine"], in: app)
    let restored = app.buttons["session.cell.0"]
    XCTAssertTrue(restored.waitForExistence(timeout: 15))
    XCTAssertTrue(restored.isSelected)
    XCTAssertEqual(status.label, "Saved")
    XCTAssertFalse(app.buttons["session.confirm"].isEnabled)

    // Removing the last mark must also be confirmable; an empty response is valid.
    tap(restored, in: app)
    XCTAssertFalse(restored.isSelected)
    XCTAssertEqual(status.label, "Unconfirmed changes")
    tap(app.buttons["session.confirm"], in: app)
    let cleared = XCTNSPredicateExpectation(
      predicate: NSPredicate(format: "label CONTAINS %@", ", 0 of 2 free"),
      object: app.descendants(matching: .any)["session.cell.0"])
    XCTAssertEqual(XCTWaiter.wait(for: [cleared], timeout: 10), .completed)
    XCTAssertEqual(status.label, "Saved")
    XCTAssertEqual(app.staticTexts["session.responded"].label, "1 of 2 responded")
  }

  /// Taps an alert button. iOS nests a copy of each alert button inside itself; only the
  /// innermost one is hittable, as in the T-27 final-time test.
  @MainActor
  private func tapAlertButton(_ identifier: String, in app: XCUIApplication) {
    let matches = app.alerts.buttons.matching(identifier: identifier)
    XCTAssertTrue(matches.firstMatch.waitForExistence(timeout: 10))
    tap(matches.allElementsBoundByIndex.last!, in: app)
  }

  /// Signs up and joins the fixture session, which starts in My Times with an empty draft.
  @MainActor
  private func joinFixtureSession(in app: XCUIApplication) {
    signUp(in: app)
    let join = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Join session"))
      .firstMatch
    tap(join, in: app)
    replaceCode("K7MQ2X", in: app)
    tap(app.buttons["join.submit"], in: app)
    XCTAssertTrue(app.staticTexts["session.status"].waitForExistence(timeout: 15))
  }

  /// T-25a (AC-17): the fake calendar is busy from 8:00 to 9:00 AM on the fixture's first day,
  /// so an import marks slots 0 and 1 unavailable and the rest available.
  @MainActor
  func testImportFromCalendarAsksBeforeReplacingThenFillsTheGrid() {
    let app = launch()
    joinFixtureSession(in: app)
    let busyCell = app.buttons["session.cell.0"]
    tap(busyCell, in: app)
    XCTAssertTrue(busyCell.isSelected)

    tap(app.buttons["session.import"], in: app)
    // The draft isn't empty, so the app asks first; keeping it changes nothing.
    tapAlertButton("session.import.keep", in: app)
    XCTAssertTrue(busyCell.isSelected)
    XCTAssertFalse(app.buttons["session.cell.2"].isSelected)

    tap(app.buttons["session.import"], in: app)
    tapAlertButton("session.import.replace", in: app)
    XCTAssertTrue(busyCell.label.hasSuffix(", not available"))
    XCTAssertFalse(app.buttons["session.cell.1"].isSelected)
    XCTAssertTrue(app.buttons["session.cell.2"].isSelected)
    XCTAssertEqual(app.staticTexts["session.status"].label, "Not confirmed yet")
    XCTAssertFalse(app.descendants(matching: .any)["session.calendarNote"].exists)
  }

  /// T-25a (AC-17): with calendar access off, a plain note appears and hand marking still works.
  @MainActor
  func testDeniedCalendarAccessShowsANoteAndKeepsHandMarking() {
    let app = launch(["-fakeCalendarDenied"])
    joinFixtureSession(in: app)

    tap(app.buttons["session.import"], in: app)
    let note = app.descendants(matching: .any)["session.calendarNote"]
    XCTAssertTrue(note.waitForExistence(timeout: 10))
    XCTAssertFalse(app.alerts.firstMatch.exists)
    XCTAssertFalse(app.descendants(matching: .any)["session.error"].exists)

    let cell = app.buttons["session.cell.0"]
    tap(cell, in: app)
    XCTAssertTrue(cell.isSelected)
    tap(app.buttons["session.confirm"], in: app)
    XCTAssertEqual(app.staticTexts["session.status"].label, "Saved")
  }
}
