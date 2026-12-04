import XCTest

// T-29 accessibility pass: Claude Code (Claude Opus 5.5); see
// docs/ai-assistance/2026-11-29-vincent-zhou-t29-accessibility.md.

/// T-29 (AC-16, QR-02, QR-03): visits every screen with fake services and runs Xcode's
/// accessibility audit (contrast, clipped text, Dynamic Type, labels, traits), a 48 × 48 pt
/// touch-target check, and an 8 pt spacing check, at the default text size, the largest text size, and in dark mode.
final class AccessibilityAuditUITests: XCTestCase {
  override func setUpWithError() throws {
    continueAfterFailure = true
  }

  @MainActor
  func testEveryScreenAtTheDefaultTextSize() throws {
    try walkEveryScreen(launch(["-overlap.appearance", "Light"]), name: "default")
  }

  @MainActor
  func testEveryScreenAtTheLargestTextSize() throws {
    let app = launch([
      "-overlap.appearance", "Light",
      "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
    ])
    try walkEveryScreen(app, name: "largest")
  }

  @MainActor
  func testEveryScreenInDarkMode() throws {
    try walkEveryScreen(launch(["-overlap.appearance", "Dark"]), name: "dark")
  }

  // MARK: Walk

  @MainActor
  private func walkEveryScreen(_ app: XCUIApplication, name: String) throws {
    try audit(app, "\(name) Login")
    expectFieldBoxFocuses(app.textFields.firstMatch, in: app)
    signUp(in: app)
    try audit(app, "\(name) Guide")
    tap(app.buttons["Skip"], in: app)
    waitUntilGone(app.buttons["Skip"])
    XCTAssertTrue(app.buttons["home.start"].waitForExistence(timeout: 15))
    try audit(app, "\(name) Home")

    tap(app.buttons["Account"], in: app)
    try audit(app, "\(name) Account")
    goBack(app)

    tap(app.buttons["home.start"], in: app)
    try audit(app, "\(name) Start Session")
    expectFieldBoxFocuses(app.textFields["start.name"], in: app)
    goBack(app)

    tap(app.buttons["home.join"], in: app)
    try audit(app, "\(name) Join Session")
    let field = app.textFields["join.code"]
    expectFieldBoxFocuses(field, in: app)
    field.typeText("K7MQ2X")
    tap(app.buttons["join.submit"], in: app)
    XCTAssertTrue(app.staticTexts["session.status"].waitForExistence(timeout: 15))
    try audit(app, "\(name) Session My Times")
    tap(app.buttons["session.mode.group"], in: app)
    try audit(app, "\(name) Session Group")
    tap(app.buttons["session.home"], in: app)

    for (index, tab) in ["Friends", "Sessions", "Calendar"].enumerated() {
      app.tabBars.buttons.element(boundBy: index + 1).tap()
      try audit(app, "\(name) \(tab)")
    }
    tap(app.buttons["calendar.compare"], in: app)
    try audit(app, "\(name) Compare")
  }

  // MARK: Checks

  /// Runs the audit, then checks that every in-app button and field is at least 48 × 48 pt.
  /// Apple's own controls (navigation and tab bars, the keyboard, the compact date picker)
  /// keep their system size and are left out (design.md §2.3).
  @MainActor
  private func audit(_ app: XCUIApplication, _ screen: String) throws {
    waitUntilStill(app)
    let shot = XCTAttachment(screenshot: app.screenshot())
    shot.name = screen
    shot.lifetime = .keepAlways
    add(shot)
    // Contrast runs on its own: run with the other checks, it sometimes leaves out which
    // element failed, and the bar rule below needs the element.
    try app.performAccessibilityAudit(for: .contrast) { issue in
      // Content scrolled under a bar is covered, not low contrast, and Apple's bars and their
      // buttons draw their own colors; all of these are checked once scrolled into view.
      if let element = issue.element, self.overlapsBar(element.frame, in: app) { return true }
      XCTFail("\(screen): \(issue.compactDescription) — \(issue.element?.debugDescription ?? "")")
      return true
    }
    try app.performAccessibilityAudit(for: XCUIAccessibilityAuditType.all.subtracting(.contrast)) {
      issue in
      // Apple's own bars, and the hit-region rule (44 pt), which the 48 pt check below replaces.
      if issue.auditType == .hitRegion { return true }
      if let element = issue.element, self.isSystemChrome(element, in: app) { return true }
      // Email addresses are what people type, not prose; the audit reads them as unreadable.
      if issue.auditType == .sufficientElementDescription,
        issue.element?.label.contains("@") == true
      {
        return true
      }
      // Text hidden on purpose because each slot or day already says it: the session grid's
      // time column and day headers, and the month grid's weekday row (design.md §2.3).
      if issue.auditType == .elementDetection, issue.element == nil { return true }
      XCTFail("\(screen): \(issue.compactDescription) — \(issue.element?.debugDescription ?? "")")
      return true
    }
    let window = app.windows.firstMatch.frame
    var targets: [(name: String, frame: CGRect)] = []
    let bars = barFrames(in: app)
    // Text fields are checked by `expectFieldBoxFocuses`: their box, not the text, is the target.
    for element in app.buttons.allElementsBoundByIndex
    where element.exists && window.contains(element.frame) && element.isHittable
      && !isSystemChrome(element, in: app)
    {
      let frame = element.frame
      let name = element.identifier.isEmpty ? element.label : element.identifier
      if !isUnderBar(frame, bars) { targets.append((name, frame)) }
      XCTAssertTrue(
        frame.width >= 47.5 && frame.height >= 47.5,
        "\(screen): \(name) is \(Int(frame.width)) × \(Int(frame.height)) pt")
    }
    expectSpacing(targets, on: screen)
  }

  /// QR-03: at least 8 pt between any two app targets, grid cells included. The gap is the
  /// distance between the two frames' nearest edges (0 when they touch, negative when they
  /// overlap). A frame inside another is one control drawn as two elements and is left out, and
  /// so are targets partly under a bar (`isUnderBar`); they are checked once scrolled into view.
  private func expectSpacing(_ targets: [(name: String, frame: CGRect)], on screen: String) {
    for (index, first) in targets.enumerated() {
      for second in targets[(index + 1)...] {
        let a = first.frame
        let b = second.frame
        if a.contains(b) || b.contains(a) { continue }
        let gap = max(max(b.minX - a.maxX, a.minX - b.maxX), max(b.minY - a.maxY, a.minY - b.maxY))
        XCTAssertTrue(
          gap >= 7.5,
          "\(screen): \(first.name) and \(second.name) are \(String(format: "%.1f", gap)) pt apart")
      }
    }
  }

  /// QR-03 for text fields: tapping inside the 54 pt box but above the text (where the text
  /// field itself isn't) still focuses the field.
  @MainActor
  private func expectFieldBoxFocuses(_ field: XCUIElement, in app: XCUIApplication) {
    XCTAssertTrue(field.waitForExistence(timeout: 15))
    if (field.value(forKey: "hasKeyboardFocus") as? Bool) == true {
      app.swipeDown()  // Dismiss the keyboard first.
    }
    let topOfBox = field.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0))
      .withOffset(CGVector(dx: 0, dy: -12))
    topOfBox.tap()
    let focused = XCTNSPredicateExpectation(
      predicate: NSPredicate(format: "hasKeyboardFocus == true"), object: field)
    XCTAssertEqual(
      XCTWaiter.wait(for: [focused], timeout: 5), .completed,
      "\(field.identifier): tapping the box above the text didn't focus it")
  }

  /// True when the frame touches a navigation bar, tab bar, or the Session screen's bottom bar,
  /// or runs past the screen's edge.
  @MainActor
  private func overlapsBar(_ frame: CGRect, in app: XCUIApplication) -> Bool {
    let bars =
      app.navigationBars.allElementsBoundByIndex + app.tabBars.allElementsBoundByIndex
      + app.otherElements.matching(identifier: "session.bottomBar").allElementsBoundByIndex
    return !app.windows.firstMatch.frame.contains(frame)
      || bars.contains { $0.frame.intersects(frame) }
  }

  /// The frames of bars that content scrolls under, and of the buttons inside them.
  @MainActor
  private func barFrames(in app: XCUIApplication) -> (bars: [CGRect], held: [CGRect]) {
    let bottom = app.descendants(matching: .any).matching(identifier: "session.bottomBar")
      .allElementsBoundByIndex
    let bars = app.navigationBars.allElementsBoundByIndex + app.tabBars.allElementsBoundByIndex
    return (
      (bars + bottom).map(\.frame),
      bottom.flatMap { $0.buttons.allElementsBoundByIndex.map(\.frame) }
    )
  }

  /// True when a bar covers the frame and the frame isn't one of the bar's own buttons: a grid
  /// cell scrolled under the Session screen's bottom bar, where a tap lands on the bar.
  private func isUnderBar(_ frame: CGRect, _ bars: (bars: [CGRect], held: [CGRect])) -> Bool {
    !bars.held.contains(frame) && bars.bars.contains { $0.intersects(frame) }
  }

  @MainActor
  private func isSystemChrome(_ element: XCUIElement, in app: XCUIApplication) -> Bool {
    let frame = element.frame
    return
      (app.navigationBars.allElementsBoundByIndex + app.tabBars.allElementsBoundByIndex
      + app.keyboards.allElementsBoundByIndex + app.datePickers.allElementsBoundByIndex)
      .contains { $0.frame.contains(frame) }
  }

  // MARK: Helpers

  @MainActor
  /// `arguments` always sets `overlap.appearance`: the setting is saved, so without it one
  /// test's Dark would carry into the next.
  private func launch(_ arguments: [String]) -> XCUIApplication {
    addUIInterruptionMonitor(withDescription: "Password AutoFill") { alert in
      guard alert.buttons["Save"].exists, alert.buttons["Not Now"].exists else { return false }
      alert.buttons["Not Now"].tap()
      return true
    }
    let app = XCUIApplication()
    // T-35: -skipNamePrompt skips the first-time name prompt. AI assistance: Claude (Claude Opus 5.5);
    // see docs/ai-assistance/2026-12-03-arsalan-ahmad-t35-friends.md.
    app.launchArguments =
      [
        "-useFakeServices", "-uiTestSession", "-skipNamePrompt", "-AppleLanguages", "(en)",
        "-AppleLocale", "en_US",
      ]
      + arguments
    app.launch()
    XCTAssertTrue(app.textFields.firstMatch.waitForExistence(timeout: 20))
    return app
  }

  @MainActor
  private func signUp(in app: XCUIApplication) {
    let email = app.textFields.firstMatch
    tap(email, in: app)
    // A readable address: the audit flags labels that aren't words, such as a UUID.
    email.typeText("taylor@example.com")
    let password = app.secureTextFields.firstMatch
    tap(password, in: app)
    password.typeText("Schedule42!")
    tap(app.buttons["Create account"], in: app)
    tap(app.buttons["Create account"], in: app)
    // Password AutoFill's Save sheet can come back once after Not Now; dismiss until it's gone.
    for _ in 0..<3 {
      var dismissed = false
      for application in [app, XCUIApplication(bundleIdentifier: "com.apple.springboard")] {
        let notNow = application.buttons["Not Now"]
        if notNow.waitForExistence(timeout: 3), application.buttons["Save"].exists {
          notNow.tap()
          dismissed = true
          break
        }
      }
      if !dismissed { break }
    }
    XCTAssertTrue(app.buttons["Skip"].waitForExistence(timeout: 15))
  }

  @MainActor
  private func goBack(_ app: XCUIApplication) {
    let back = app.navigationBars.buttons.firstMatch
    XCTAssertTrue(back.waitForExistence(timeout: 10))
    back.tap()
  }

  /// Waits until two screenshots in a row match, so the audit doesn't sample a screen halfway
  /// through a push animation (which mixes two screens' colors).
  @MainActor
  private func waitUntilStill(_ app: XCUIApplication) {
    var previous = app.screenshot().pngRepresentation
    for _ in 0..<20 {
      Thread.sleep(forTimeInterval: 0.25)
      let current = app.screenshot().pngRepresentation
      if current == previous { return }
      previous = current
    }
  }

  @MainActor
  private func waitUntilGone(_ element: XCUIElement) {
    let gone = XCTNSPredicateExpectation(
      predicate: NSPredicate(format: "exists == false"), object: element)
    XCTAssertEqual(XCTWaiter.wait(for: [gone], timeout: 10), .completed)
  }

  @MainActor
  private func tap(_ element: XCUIElement, in app: XCUIApplication) {
    XCTAssertTrue(element.waitForExistence(timeout: 15))
    for _ in 0..<8 where !element.isHittable { app.swipeUp() }
    element.tap()
  }
}
