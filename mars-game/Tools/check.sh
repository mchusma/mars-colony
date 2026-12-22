#!/bin/bash
# Runs the rule tests as one low-priority script, without building a package or an app.
cd "$(dirname "$0")/.." || exit 1
W=$(mktemp -d)
{
cat Colony/Engine/*.swift EngineTests/bot.swift
cat <<'E'
class XCTestCase {}
var bad = 0
func XCTAssertTrue(_ b: Bool, _ m: String = "", line: Int = #line) { if !b { bad += 1; print("FAIL", line, m) } }
func XCTAssertFalse(_ b: Bool, line: Int = #line) { XCTAssertTrue(!b, line: line) }
func XCTAssertNil(_ v: Any?, line: Int = #line) { XCTAssertTrue(v == nil, line: line) }
func XCTAssertNotNil(_ v: Any?, _ m: String = "", line: Int = #line) { XCTAssertTrue(v != nil, m, line: line) }
func XCTAssertEqual<T: Equatable>(_ a: T, _ b: T, line: Int = #line) { XCTAssertTrue(a == b, "\(a) \(b)", line: line) }
func XCTAssertNotEqual<T: Equatable>(_ a: T, _ b: T, line: Int = #line) { XCTAssertTrue(a != b, "\(a)", line: line) }
func XCTAssertEqual(_ a: Double, _ b: Double, accuracy: Double, line: Int = #line) { XCTAssertTrue(abs(a-b) <= accuracy, "\(a) \(b)", line: line) }
func XCTAssertGreaterThan<T: Comparable>(_ a: T, _ b: T, line: Int = #line) { XCTAssertTrue(a > b, line: line) }
func XCTAssertGreaterThanOrEqual<T: Comparable>(_ a: T, _ b: T, line: Int = #line) { XCTAssertTrue(a >= b, line: line) }
func XCTAssertThrowsError<T>(_ f: @autoclosure () throws -> T, line: Int = #line) { do { _ = try f(); XCTAssertTrue(false, line: line) } catch {} }
E
grep -vE '^import|^@testable' EngineTests/EngineTests.swift
echo "let t = EngineTests()"
grep -oE 'func test[A-Za-z]+\(\)' EngineTests/EngineTests.swift | sed 's/func /try t./'
echo 'print(bad == 0 ? "all rule tests pass" : "\(bad) failures")'
cat <<'E'
for s in Site.all {
    var b = Bot(seed: 3, site: s), learned: [Tech: Int] = [:]
    while b.city.wonYear == nil && b.city.year < 2160 {
        b.play(until: b.city.year + 1)
        for t in b.city.known where learned[t] == nil { learned[t] = b.city.year }
    }
    print(s.id, "won", b.city.wonYear ?? 0, b.log.filter { $0.year % 10 < 5 }.map { "\($0.year):\($0.population)" }.joined(separator: " "))
    if s.id == "AP-1" || b.city.wonYear == nil {
        print("  ", learned.sorted { $0.value < $1.value }.map { "\($0.key.rawValue) \($0.value)" }.joined(separator: ", "), "|", b.city.advice)
    }
}
E
} > "$W/main.swift"
nice -n 15 swift -O "$W/main.swift" 2>&1 | grep -E 'error:|FAIL|tests pass|failures|won|\|'
