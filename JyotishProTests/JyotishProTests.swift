import XCTest
@testable import JyotishPro

@MainActor
final class JyotishProTests: XCTestCase {
    private let birth = Date(timeIntervalSince1970: 946_728_000) // 1 Jan 2000, 12:00 UTC
    private var chart: ComputedChart {
        VedicAstrologyEngine.calculateChart(for: BirthProfile(name: "Test", birthDate: birth, city: "Delhi",
            latitude: 28.6139, longitude: 77.2090, timeZoneIdentifier: "Asia/Kolkata"))
    }

    func testLahiriAyanamsaAtY2000() {
        XCTAssertEqual(chart.ayanamsa, 23.857, accuracy: 0.02)
    }

    func testRahuAndKetuAreOpposite() throws {
        let rahu = try XCTUnwrap(chart.planets.first { $0.graha == .rahu }).siderealLongitude
        let ketu = try XCTUnwrap(chart.planets.first { $0.graha == .ketu }).siderealLongitude
        XCTAssertEqual(abs(rahu - ketu), 180, accuracy: 0.001)
    }

    func testDashasHaveNoGaps() {
        for (a, b) in zip(chart.mahadashas, chart.mahadashas.dropFirst()) {
            XCTAssertEqual(a.endDate.timeIntervalSince(b.startDate), 0, accuracy: 1)
        }
    }

    func testSolarReturnBringsSunBack() throws {
        let date = SolarReturn.moment(for: chart, year: 2026)
        let then = try XCTUnwrap(chart.planets.first { $0.graha == .sun }).siderealLongitude
        let now = try XCTUnwrap(VedicAstrologyEngine.todayTransits(for: chart, on: date).first { $0.graha == .sun }).siderealLongitude
        XCTAssertEqual(now, then, accuracy: 0.001)
    }

    func testEquinoxSunriseAtEquator() {
        let noon = Date(timeIntervalSince1970: 1_774_008_000) // 20 Mar 2026, 12:00 UTC
        let sun = VedicAstrologyEngine.approximateSunriseSunset(for: noon, latitude: 0, longitude: 0, timeZoneIdentifier: "UTC")
        let minutes = sun.sunrise.timeIntervalSince(noon) / 60 + 720
        XCTAssertEqual(minutes, 364, accuracy: 4) // about 06:04 UTC
    }

    // Each planet's Ashtakavarga total is the same for every chart
    func testAshtakavargaTotals() {
        let report = VedicAstrologyEngine.ashtakavargaPrecisionReport(for: chart)
        let expected: [Graha: Int] = [.sun: 48, .moon: 49, .mars: 39, .mercury: 54, .jupiter: 56, .venus: 52, .saturn: 39]
        for (graha, total) in expected {
            XCTAssertEqual(report.bhinnaBindus[graha]?.reduce(0, +), total, graha.rawValue)
        }
        XCTAssertEqual(report.sarvashtakavargaBindus.reduce(0, +), 337)
    }

    // On 1 Jan 2000 the Moon was waning, so it counts as malefic in Paksha bala
    func testWaningMoonPakshaBala() throws {
        let rows = Shadbala.rows(for: chart)
        let moon = try XCTUnwrap(rows.first { $0.graha == .moon })
        let jupiter = try XCTUnwrap(rows.first { $0.graha == .jupiter })
        XCTAssertEqual(moon.paksha + jupiter.paksha, 60, accuracy: 0.001)
    }

    func testForecastCoversEveryMonthAndArea() {
        let months = ForecastEngine(chart: chart).year(2026)
        XCTAssertEqual(months.count, 12)
        XCTAssertTrue(months.allSatisfy { $0.forecast.areas.count == LifeArea.allCases.count && $0.forecast.total.isFinite })
    }
}
