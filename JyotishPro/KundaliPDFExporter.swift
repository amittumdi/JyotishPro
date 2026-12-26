//
//  KundaliPDFExporter.swift
//  JyotishPro
//

#if os(iOS)

import UIKit
import SwiftUI

enum KundaliPDFExporter {
    
    static func generatePDF(for chart: ComputedChart, theme: PDFVisualTheme = .editorialCream) -> URL? {
        let pageRect = CGRect(x: 0, y: 0, width: 595.2, height: 841.8) // A4
        let margin: CGFloat = 34
        let contentWidth = pageRect.width - (margin * 2)
        let bottomLimit = pageRect.height - margin
        
        let safeName = chart.profile.name
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
            .joined(separator: "_")
        let fileName = "\(safeName.isEmpty ? "Profile" : safeName)_Life_Dossier.pdf"
        let outputURL = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect)
        
        let dfDate = DateFormatter()
        dfDate.dateFormat = "dd MMM yyyy"
        dfDate.timeZone = TimeZone(identifier: chart.profile.timeZoneIdentifier) ?? .current
        
        let dfTime = DateFormatter()
        dfTime.dateFormat = "hh:mm a"
        dfTime.timeZone = TimeZone(identifier: chart.profile.timeZoneIdentifier) ?? .current
        
        let today = Date()
        let currentYear = Calendar(identifier: .gregorian).component(.year, from: today)
        let nextYear = currentYear + 1
        
        let natalMoonLon = chart.planets.first(where: { $0.graha == .moon })?.siderealLongitude ?? 0
        let transitsToday = VedicAstrologyEngine.todayTransits(for: chart, on: today)
        let transitMoonLon = transitsToday.first(where: { $0.graha == .moon })?.siderealLongitude ?? natalMoonLon
        
        let digest = VedicAstrologyEngine.precisionDailyDigest(
            for: chart,
            on: today,
            natalMoonNakshatraIndex0To26: VedicAstrologyEngine.nakshatraIndex(for: natalMoonLon),
            transitMoonNakshatraIndex0To26: VedicAstrologyEngine.nakshatraIndex(for: transitMoonLon),
            enableParashari: true,
            enableLaalKitaab: true,
            enableBNN: true,
            enableVedicNum: true,
            enableWesternNum: true
        )
        let numCurrent = VedicAstrologyEngine.numerologyProfile(for: chart.profile, targetYear: currentYear)
        let numNext = VedicAstrologyEngine.numerologyProfile(for: chart.profile, targetYear: nextYear)
        let laalItems = VedicAstrologyEngine.laalKitaabInsights(for: chart)
        let generalForecast = VedicAstrologyEngine.generalLifeForecast(for: chart)
        let moonPositions = VedicAstrologyEngine.moonChartPositions(for: chart)
        let areaScores = VedicAstrologyEngine.lifeAreaScores(for: chart, on: today)
        
        let isMidnight = (theme == .midnightGold)
        let pageBg = isMidnight ? UIColor(red: 0.08, green: 0.09, blue: 0.13, alpha: 1.0) : UIColor.white
        let inkDark = isMidnight ? UIColor(red: 0.95, green: 0.95, blue: 0.97, alpha: 1.0) : UIColor(red: 0.13, green: 0.14, blue: 0.18, alpha: 1.0)
        let inkMuted = isMidnight ? UIColor(red: 0.68, green: 0.70, blue: 0.76, alpha: 1.0) : UIColor(red: 0.42, green: 0.44, blue: 0.50, alpha: 1.0)
        let goldAccent = UIColor(red: 0.88, green: 0.60, blue: 0.08, alpha: 1.0)
        let coralAccent = UIColor(red: 0.90, green: 0.37, blue: 0.20, alpha: 1.0)
        let emeraldAccent = UIColor(red: 0.16, green: 0.66, blue: 0.42, alpha: 1.0)
        let slateAccent = UIColor(red: 0.32, green: 0.55, blue: 0.85, alpha: 1.0)
        let violetAccent = UIColor(red: 0.62, green: 0.42, blue: 0.88, alpha: 1.0)
        
        let warmCream = isMidnight ? UIColor(red: 0.14, green: 0.15, blue: 0.21, alpha: 1.0) : UIColor(red: 0.99, green: 0.97, blue: 0.93, alpha: 1.0)
        let softCardFill = isMidnight ? UIColor(red: 0.12, green: 0.13, blue: 0.18, alpha: 1.0) : UIColor(red: 0.97, green: 0.97, blue: 0.99, alpha: 1.0)
        let softBorder = isMidnight ? UIColor(red: 0.24, green: 0.26, blue: 0.34, alpha: 1.0) : UIColor(red: 0.87, green: 0.88, blue: 0.92, alpha: 1.0)
        let pillSurface = isMidnight ? UIColor(red: 0.17, green: 0.18, blue: 0.25, alpha: 1.0) : UIColor.white
        
        do {
            try renderer.writePDF(to: outputURL) { context in
                var y: CGFloat = 0
                var pageNumber = 1
                
                func paintPageBackground() {
                    pageBg.setFill()
                    UIBezierPath(rect: pageRect).fill()
                }
                
                func drawFooter() {
                    let footerText = "✦ Personal Life & Timing Guide • \(chart.profile.name) • Page \(pageNumber)"
                    let attrs: [NSAttributedString.Key: Any] = [
                        .font: UIFont.systemFont(ofSize: 8, weight: .medium),
                        .foregroundColor: inkMuted
                    ]
                    (footerText as NSString).draw(
                        in: CGRect(x: margin, y: pageRect.height - 22, width: contentWidth, height: 14),
                        withAttributes: attrs
                    )
                }
                
                func beginFreshPage(isCover: Bool = false) {
                    if pageNumber > 1 {
                        drawFooter()
                    }
                    context.beginPage()
                    paintPageBackground()
                    if pageNumber > 1 {
                        pageNumber += 1
                    }
                    y = margin
                    if !isCover {
                        let bar = UIBezierPath(roundedRect: CGRect(x: margin, y: 18, width: 46, height: 4), cornerRadius: 2)
                        goldAccent.setFill()
                        bar.fill()
                        y = max(y, 30)
                    }
                }
                
                func ensureSpace(_ needed: CGFloat) {
                    if y + needed > bottomLimit - 14 {
                        drawFooter()
                        pageNumber += 1
                        context.beginPage()
                        paintPageBackground()
                        y = 30
                        let bar = UIBezierPath(roundedRect: CGRect(x: margin, y: 18, width: 46, height: 4), cornerRadius: 2)
                        goldAccent.setFill()
                        bar.fill()
                    }
                }
                
                func measureHeight(_ text: String, font: UIFont, width: CGFloat) -> CGFloat {
                    let attrs: [NSAttributedString.Key: Any] = [.font: font]
                    let rect = (text as NSString).boundingRect(
                        with: CGSize(width: max(60, width), height: .greatestFiniteMagnitude),
                        options: [.usesLineFragmentOrigin, .usesFontLeading],
                        attributes: attrs,
                        context: nil
                    )
                    return ceil(rect.height)
                }
                
                @discardableResult
                func drawParagraph(
                    _ text: String,
                    font: UIFont = .systemFont(ofSize: 10.2),
                    color: UIColor = inkDark,
                    spacingAfter: CGFloat = 6,
                    indent: CGFloat = 0
                ) -> CGFloat {
                    let avail = contentWidth - indent
                    let h = measureHeight(text, font: font, width: avail)
                    ensureSpace(h + spacingAfter)
                    let attrs: [NSAttributedString.Key: Any] = [
                        .font: font,
                        .foregroundColor: color
                    ]
                    (text as NSString).draw(
                        in: CGRect(x: margin + indent, y: y, width: avail, height: h),
                        withAttributes: attrs
                    )
                    y += h + spacingAfter
                    return h
                }
                
                func drawMedallion(in rect: CGRect, glyph: String, tint: UIColor, motif: Int = 0) {
                    let outer = UIBezierPath(ovalIn: rect)
                    tint.withAlphaComponent(0.16).setFill()
                    outer.fill()
                    tint.withAlphaComponent(0.6).setStroke()
                    outer.lineWidth = 1.3
                    outer.stroke()
                    
                    if motif % 2 == 0 {
                        let inner = UIBezierPath(ovalIn: rect.insetBy(dx: 4, dy: 4))
                        tint.withAlphaComponent(0.30).setStroke()
                        inner.lineWidth = 0.8
                        inner.stroke()
                    } else {
                        let diamond = UIBezierPath()
                        diamond.move(to: CGPoint(x: rect.midX, y: rect.minY + 3))
                        diamond.addLine(to: CGPoint(x: rect.maxX - 3, y: rect.midY))
                        diamond.addLine(to: CGPoint(x: rect.midX, y: rect.maxY - 3))
                        diamond.addLine(to: CGPoint(x: rect.minX + 3, y: rect.midY))
                        diamond.close()
                        tint.withAlphaComponent(0.28).setStroke()
                        diamond.lineWidth = 0.8
                        diamond.stroke()
                    }
                    
                    let pStyle = NSMutableParagraphStyle()
                    pStyle.alignment = .center
                    let gRect = CGRect(x: rect.minX, y: rect.midY - (rect.height * 0.28), width: rect.width, height: rect.height * 0.56)
                    (glyph as NSString).draw(in: gRect, withAttributes: [
                        .font: UIFont.boldSystemFont(ofSize: rect.height * 0.42),
                        .foregroundColor: tint,
                        .paragraphStyle: pStyle
                    ])
                }
                
                func drawChapterHeader(kicker: String, title: String, subtitle: String, glyph: String, tint: UIColor, motif: Int = 0) {
                    ensureSpace(78)
                    y += 6
                    let badgeSize: CGFloat = 42
                    drawMedallion(
                        in: CGRect(x: margin, y: y + 2, width: badgeSize, height: badgeSize),
                        glyph: glyph,
                        tint: tint,
                        motif: motif
                    )
                    
                    let textX = margin + badgeSize + 12
                    let textW = contentWidth - badgeSize - 12
                    (kicker.uppercased() as NSString).draw(
                        in: CGRect(x: textX, y: y, width: textW, height: 13),
                        withAttributes: [
                            .font: UIFont.systemFont(ofSize: 8.2, weight: .bold),
                            .foregroundColor: tint,
                            .kern: 1.0
                        ]
                    )
                    let tH = measureHeight(title, font: .boldSystemFont(ofSize: 14.5), width: textW)
                    (title as NSString).draw(
                        in: CGRect(x: textX, y: y + 13, width: textW, height: tH),
                        withAttributes: [.font: UIFont.boldSystemFont(ofSize: 14.5), .foregroundColor: inkDark]
                    )
                    let sH = measureHeight(subtitle, font: .systemFont(ofSize: 9.5), width: textW)
                    (subtitle as NSString).draw(
                        in: CGRect(x: textX, y: y + 15 + tH, width: textW, height: sH),
                        withAttributes: [.font: UIFont.systemFont(ofSize: 9.5), .foregroundColor: inkMuted]
                    )
                    
                    y += max(badgeSize + 8, 18 + tH + sH + 6)
                    let divider = UIBezierPath()
                    divider.move(to: CGPoint(x: margin, y: y))
                    divider.addLine(to: CGPoint(x: pageRect.width - margin, y: y))
                    tint.withAlphaComponent(0.35).setStroke()
                    divider.lineWidth = 1.1
                    divider.stroke()
                    y += 10
                }
                
                func drawIllustratedCard(
                    title: String,
                    body: String,
                    glyph: String,
                    badge: String? = nil,
                    accent: UIColor = goldAccent,
                    fill: UIColor = softCardFill,
                    motif: Int = 0
                ) {
                    let pad: CGFloat = 12
                    let badgeSize: CGFloat = 34
                    let textX = margin + pad + badgeSize + 10
                    let badgeReserve: CGFloat = badge != nil ? 86 : 0
                    let innerW = pageRect.width - margin - pad - textX
                    let titleW = max(80, innerW - badgeReserve)
                    
                    let titleH = measureHeight(title, font: .boldSystemFont(ofSize: 10.8), width: titleW)
                    let bodyH = measureHeight(body, font: .systemFont(ofSize: 9.6), width: innerW)
                    let contentH = max(badgeSize, titleH + bodyH + 6)
                    let totalH = pad * 2 + contentH
                    
                    ensureSpace(totalH + 8)
                    let cardRect = CGRect(x: margin, y: y, width: contentWidth, height: totalH)
                    let path = UIBezierPath(roundedRect: cardRect, cornerRadius: 12)
                    fill.setFill()
                    path.fill()
                    softBorder.setStroke()
                    path.lineWidth = 0.8
                    path.stroke()
                    
                    drawMedallion(
                        in: CGRect(x: margin + pad, y: y + pad, width: badgeSize, height: badgeSize),
                        glyph: glyph,
                        tint: accent,
                        motif: motif
                    )
                    
                    (title as NSString).draw(
                        in: CGRect(x: textX, y: y + pad, width: titleW, height: titleH),
                        withAttributes: [.font: UIFont.boldSystemFont(ofSize: 10.8), .foregroundColor: inkDark]
                    )
                    
                    if let badge {
                        let bSize = (badge as NSString).size(withAttributes: [
                            .font: UIFont.systemFont(ofSize: 7.8, weight: .bold)
                        ])
                        let pillW = min(82, bSize.width + 14)
                        let pillRect = CGRect(x: pageRect.width - margin - pad - pillW, y: y + pad - 1, width: pillW, height: 17)
                        let pill = UIBezierPath(roundedRect: pillRect, cornerRadius: 8.5)
                        accent.withAlphaComponent(0.16).setFill()
                        pill.fill()
                        let pStyle = NSMutableParagraphStyle()
                        pStyle.alignment = .center
                        (badge as NSString).draw(
                            in: CGRect(x: pillRect.minX + 2, y: pillRect.minY + 3, width: pillW - 4, height: 12),
                            withAttributes: [
                                .font: UIFont.systemFont(ofSize: 7.8, weight: .bold),
                                .foregroundColor: accent,
                                .paragraphStyle: pStyle
                            ]
                        )
                    }
                    
                    (body as NSString).draw(
                        in: CGRect(x: textX, y: y + pad + titleH + 5, width: innerW, height: bodyH),
                        withAttributes: [.font: UIFont.systemFont(ofSize: 9.6), .foregroundColor: inkDark]
                    )
                    
                    y += totalH + 8
                }
                
                func drawConfidenceBars() {
                    ensureSpace(156)
                    let boxH: CGFloat = 148
                    let rect = CGRect(x: margin, y: y, width: contentWidth, height: boxH)
                    let card = UIBezierPath(roundedRect: rect, cornerRadius: 14)
                    warmCream.setFill()
                    card.fill()
                    goldAccent.withAlphaComponent(0.38).setStroke()
                    card.lineWidth = 1
                    card.stroke()
                    
                    ("✦ Life Momentum & Alignment Right Now" as NSString).draw(
                        in: CGRect(x: margin + 14, y: y + 12, width: contentWidth - 28, height: 18),
                        withAttributes: [.font: UIFont.boldSystemFont(ofSize: 11.5), .foregroundColor: inkDark]
                    )
                    
                    var rowY = y + 36
                    for (idx, item) in areaScores.prefix(4).enumerated() {
                        let color: UIColor = item.confidencePercent >= 70 ? emeraldAccent : (item.confidencePercent >= 50 ? goldAccent : coralAccent)
                        let prefixGlyph = idx == 0 ? "♃ " : (idx == 1 ? "♀ " : (idx == 2 ? "☽ " : "☿ "))
                        ("\(prefixGlyph)\(item.area)" as NSString).draw(
                            in: CGRect(x: margin + 14, y: rowY, width: 155, height: 16),
                            withAttributes: [.font: UIFont.systemFont(ofSize: 9.6, weight: .semibold), .foregroundColor: inkDark]
                        )
                        
                        let barX = margin + 174
                        let barW = contentWidth - 174 - 78
                        let track = UIBezierPath(roundedRect: CGRect(x: barX, y: rowY + 4, width: barW, height: 8), cornerRadius: 4)
                        inkDark.withAlphaComponent(0.10).setFill()
                        track.fill()
                        
                        let fillW = max(10, barW * CGFloat(item.confidencePercent) / 100.0)
                        let fill = UIBezierPath(roundedRect: CGRect(x: barX, y: rowY + 4, width: fillW, height: 8), cornerRadius: 4)
                        color.setFill()
                        fill.fill()
                        
                        let statusText = "\(item.confidencePercent)% • \(item.posture.components(separatedBy: " ").first ?? item.posture)"
                        (statusText as NSString).draw(
                            in: CGRect(x: barX + barW + 8, y: rowY, width: 64, height: 16),
                            withAttributes: [.font: UIFont.boldSystemFont(ofSize: 8.8), .foregroundColor: color]
                        )
                        
                        rowY += 26
                    }
                    
                    y += boxH + 10
                }
                
                func drawYearlyStorySection(forYear targetYear: Int, heading: String, intro: String) {
                    let forecast = VedicAstrologyEngine.varshikphal(for: chart, year: targetYear)
                    let months = VedicAstrologyEngine.monthlyBreakdown(for: chart, year: targetYear)
                    let yearTint = targetYear == currentYear ? goldAccent : slateAccent
                    
                    drawChapterHeader(
                        kicker: "Year in Focus • \(String(format: "%04d", targetYear))",
                        title: heading,
                        subtitle: intro,
                        glyph: targetYear == currentYear ? "☉" : "♃",
                        tint: yearTint,
                        motif: targetYear == currentYear ? 0 : 1
                    )
                    
                    drawIllustratedCard(
                        title: "Overall Story of \(String(format: "%04d", targetYear))",
                        body: cleanPlainText("\(forecast.careerAndAuthority) \(forecast.wealthAndAssets)"),
                        glyph: "☉",
                        badge: targetYear == currentYear ? "THIS YEAR" : "NEXT YEAR",
                        accent: yearTint,
                        fill: warmCream,
                        motif: 0
                    )
                    
                    drawIllustratedCard(
                        title: "Relationships, Family & Home",
                        body: cleanPlainText("\(forecast.relationshipsAndMarriage) \(forecast.familyAndHome)"),
                        glyph: "♀",
                        accent: coralAccent,
                        motif: 1
                    )
                    
                    drawIllustratedCard(
                        title: "Energy, Learning & Travel",
                        body: cleanPlainText("\(forecast.healthAndVitality) \(forecast.educationAndGrowth) \(forecast.travelAndRelocation)"),
                        glyph: "☿",
                        accent: emeraldAccent,
                        motif: 0
                    )
                    
                    drawIllustratedCard(
                        title: "Best Compass for \(String(format: "%04d", targetYear))",
                        body: cleanPlainText(forecast.remediesAndFocus),
                        glyph: "✦",
                        accent: violetAccent,
                        motif: 1
                    )
                    
                    drawParagraph(
                        "Month-by-Month Rhythm (\(String(format: "%04d", targetYear)))",
                        font: .boldSystemFont(ofSize: 12),
                        color: inkDark,
                        spacingAfter: 6
                    )
                    
                    let gap: CGFloat = 10
                    let cardW = (contentWidth - gap) / 2
                    var idx = 0
                    while idx < months.count {
                        let left = months[idx]
                        let right: MonthlyVarshikSlot? = (idx + 1 < months.count) ? months[idx + 1] : nil
                        
                        let leftSummary = cleanPlainText("\(left.careerNote) \(left.financeNote) \(left.relationshipsNote)")
                        let rightSummary = right.map { cleanPlainText("\($0.careerNote) \($0.financeNote) \($0.relationshipsNote)") } ?? ""
                        
                        let leftH = measureHeight(leftSummary, font: .systemFont(ofSize: 8.8), width: cardW - 22) + 36
                        let rightH = right != nil ? measureHeight(rightSummary, font: .systemFont(ofSize: 8.8), width: cardW - 22) + 36 : 0
                        let rowH = max(70, max(leftH, rightH))
                        
                        ensureSpace(rowH + 10)
                        
                        drawMonthTile(
                            rect: CGRect(x: margin, y: y, width: cardW, height: rowH),
                            monthName: monthShortName(left.monthIndex),
                            year: targetYear,
                            sunSign: left.sunSign,
                            summary: leftSummary,
                            accent: idx % 2 == 0 ? goldAccent : slateAccent
                        )
                        
                        if let r = right {
                            drawMonthTile(
                                rect: CGRect(x: margin + cardW + gap, y: y, width: cardW, height: rowH),
                                monthName: monthShortName(r.monthIndex),
                                year: targetYear,
                                sunSign: r.sunSign,
                                summary: rightSummary,
                                accent: (idx + 1) % 2 == 0 ? coralAccent : emeraldAccent
                            )
                        }
                        
                        y += rowH + 10
                        idx += 2
                    }
                }
                
                func drawMonthTile(rect: CGRect, monthName: String, year: Int, sunSign: Rashi, summary: String, accent: UIColor) {
                    let box = UIBezierPath(roundedRect: rect, cornerRadius: 10)
                    softCardFill.setFill()
                    box.fill()
                    softBorder.setStroke()
                    box.lineWidth = 0.8
                    box.stroke()
                    
                    let topStripe = UIBezierPath(roundedRect: CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: 4), cornerRadius: 2)
                    accent.setFill()
                    topStripe.fill()
                    
                    let glyph = zodiacGlyph(for: sunSign)
                    ("\(glyph) \(monthName) \(String(format: "%04d", year))" as NSString).draw(
                        in: CGRect(x: rect.minX + 10, y: rect.minY + 9, width: rect.width * 0.56, height: 15),
                        withAttributes: [.font: UIFont.boldSystemFont(ofSize: 10), .foregroundColor: inkDark]
                    )
                    ("\(sunSign.name) Season" as NSString).draw(
                        in: CGRect(x: rect.maxX - 94, y: rect.minY + 10, width: 84, height: 14),
                        withAttributes: [.font: UIFont.systemFont(ofSize: 8, weight: .semibold), .foregroundColor: accent]
                    )
                    (summary as NSString).draw(
                        in: CGRect(x: rect.minX + 10, y: rect.minY + 25, width: rect.width - 20, height: rect.height - 31),
                        withAttributes: [.font: UIFont.systemFont(ofSize: 8.8), .foregroundColor: inkMuted]
                    )
                }
                
                // PAGE 1: COVER & SNAPSHOT
                beginFreshPage(isCover: true)
                
                let heroHeight: CGFloat = 152
                let heroRect = CGRect(x: margin, y: y, width: contentWidth, height: heroHeight)
                let heroPath = UIBezierPath(roundedRect: heroRect, cornerRadius: 18)
                warmCream.setFill()
                heroPath.fill()
                goldAccent.withAlphaComponent(0.42).setStroke()
                heroPath.lineWidth = 1.2
                heroPath.stroke()
                
                drawMedallion(
                    in: CGRect(x: pageRect.width - margin - 64, y: y + 16, width: 46, height: 46),
                    glyph: zodiacGlyph(for: chart.lagna),
                    tint: goldAccent,
                    motif: 0
                )
                
                ("✦ PERSONAL LIFE & TIMING DOSSIER" as NSString).draw(
                    in: CGRect(x: margin + 20, y: y + 18, width: contentWidth - 96, height: 15),
                    withAttributes: [
                        .font: UIFont.systemFont(ofSize: 9, weight: .bold),
                        .foregroundColor: goldAccent,
                        .kern: 1.1
                    ]
                )
                (chart.profile.name as NSString).draw(
                    in: CGRect(x: margin + 20, y: y + 36, width: contentWidth - 96, height: 30),
                    withAttributes: [.font: UIFont.boldSystemFont(ofSize: 23), .foregroundColor: inkDark]
                )
                let birthLine = "Born \(dfDate.string(from: chart.profile.birthDate)) at \(dfTime.string(from: chart.profile.birthDate)) • \(chart.profile.city)"
                (birthLine as NSString).draw(
                    in: CGRect(x: margin + 20, y: y + 72, width: contentWidth - 40, height: 18),
                    withAttributes: [.font: UIFont.systemFont(ofSize: 10.2), .foregroundColor: inkMuted]
                )
                
                let pillW = (contentWidth - 40 - 20) / 3
                let pillY = y + 100
                let pills: [(String, String, UIColor)] = [
                    ("Outer Style", "\(zodiacGlyph(for: chart.lagna)) \(chart.lagna.name) Rising", goldAccent),
                    ("Inner Heart", "\(zodiacGlyph(for: chart.moonRashi)) \(chart.moonRashi.name) Moon", coralAccent),
                    ("Life Number", "Path \(numCurrent.westernLifePath) • Year \(numCurrent.vedicPersonalYear)", slateAccent)
                ]
                for (i, p) in pills.enumerated() {
                    let px = margin + 20 + CGFloat(i) * (pillW + 10)
                    let pRect = CGRect(x: px, y: pillY, width: pillW, height: 36)
                    let pPath = UIBezierPath(roundedRect: pRect, cornerRadius: 10)
                    pillSurface.setFill()
                    pPath.fill()
                    (p.0 as NSString).draw(
                        in: CGRect(x: px + 10, y: pillY + 5, width: pillW - 20, height: 12),
                        withAttributes: [.font: UIFont.systemFont(ofSize: 8, weight: .semibold), .foregroundColor: inkMuted]
                    )
                    (p.1 as NSString).draw(
                        in: CGRect(x: px + 10, y: pillY + 18, width: pillW - 20, height: 14),
                        withAttributes: [.font: UIFont.boldSystemFont(ofSize: 9.8), .foregroundColor: p.2]
                    )
                }
                
                y += heroHeight + 14
                
                drawConfidenceBars()
                
                let diagramSize: CGFloat = 176
                let colGap: CGFloat = contentWidth - (diagramSize * 2)
                ensureSpace(diagramSize + 44)
                
                ("\(zodiacGlyph(for: chart.lagna)) Your Outer Blueprint" as NSString).draw(
                    in: CGRect(x: margin, y: y, width: diagramSize, height: 16),
                    withAttributes: [.font: UIFont.boldSystemFont(ofSize: 10.5), .foregroundColor: inkDark]
                )
                ("\(zodiacGlyph(for: chart.moonRashi)) Your Emotional Compass" as NSString).draw(
                    in: CGRect(x: margin + diagramSize + colGap, y: y, width: diagramSize, height: 16),
                    withAttributes: [.font: UIFont.boldSystemFont(ofSize: 10.5), .foregroundColor: inkDark]
                )
                y += 18
                
                drawNorthIndianDiagram(
                    in: CGRect(x: margin, y: y, width: diagramSize, height: diagramSize),
                    baseRashi: chart.lagna,
                    positions: chart.planets,
                    strokeColor: goldAccent,
                    fill: warmCream,
                    textColor: inkDark
                )
                drawNorthIndianDiagram(
                    in: CGRect(x: margin + diagramSize + colGap, y: y, width: diagramSize, height: diagramSize),
                    baseRashi: chart.moonRashi,
                    positions: moonPositions,
                    strokeColor: coralAccent,
                    fill: softCardFill,
                    textColor: inkDark
                )
                y += diagramSize + 6
                
                ("How you step into the world and lead projects." as NSString).draw(
                    in: CGRect(x: margin, y: y, width: diagramSize, height: 24),
                    withAttributes: [.font: UIFont.systemFont(ofSize: 8.8), .foregroundColor: inkMuted]
                )
                ("What brings emotional ease, intuition, and comfort." as NSString).draw(
                    in: CGRect(x: margin + diagramSize + colGap, y: y, width: diagramSize, height: 24),
                    withAttributes: [.font: UIFont.systemFont(ofSize: 8.8), .foregroundColor: inkMuted]
                )
                y += 30
                
                // CHAPTER 1: BIG-PICTURE LIFE THEMES
                drawChapterHeader(
                    kicker: "Chapter 01 • Core Life Themes",
                    title: "The Bigger Picture of Your Journey",
                    subtitle: "Plain-language takeaways on relationships, work, money, and moving across places.",
                    glyph: "☽",
                    tint: coralAccent,
                    motif: 1
                )
                
                drawIllustratedCard(
                    title: "Love, Partnership & Connection",
                    body: cleanPlainText("\(generalForecast.marriageYoga) \(generalForecast.manglikDetail)"),
                    glyph: "♀",
                    badge: "PARTNERSHIP",
                    accent: coralAccent,
                    motif: 0
                )
                
                drawIllustratedCard(
                    title: "Money, Stability & Home Base",
                    body: cleanPlainText(generalForecast.wealthAndPropertyYoga),
                    glyph: "♃",
                    badge: "WEALTH",
                    accent: emeraldAccent,
                    motif: 1
                )
                
                drawIllustratedCard(
                    title: "Travel, New Environments & Growth",
                    body: cleanPlainText(generalForecast.foreignSettlementYoga),
                    glyph: "☿",
                    badge: "HORIZONS",
                    accent: slateAccent,
                    motif: 0
                )
                
                let topYogas = generalForecast.yogas.prefix(4)
                if !topYogas.isEmpty {
                    let combinedGiftText = topYogas
                        .map { "• \($0.name): \(cleanPlainText($0.description))" }
                        .joined(separator: "\n")
                    drawIllustratedCard(
                        title: "Natural Strengths & Signature Gifts",
                        body: combinedGiftText,
                        glyph: "✦",
                        badge: "STRENGTHS",
                        accent: goldAccent,
                        fill: warmCream,
                        motif: 1
                    )
                }
                
                // CHAPTER 2: YEARLY & MONTHLY RHYTHM
                drawYearlyStorySection(
                    forYear: currentYear,
                    heading: "Your \(String(format: "%04d", currentYear)) Story & Monthly Rhythm",
                    intro: "Where your energy naturally flows this year and how each month shifts the mood."
                )
                
                drawYearlyStorySection(
                    forYear: nextYear,
                    heading: "Looking Ahead to \(String(format: "%04d", nextYear))",
                    intro: "Upcoming themes, opportunities, and pacing cues for next year."
                )
                
                // CHAPTER 3: TODAY'S GUIDANCE & HABITS
                drawChapterHeader(
                    kicker: "Chapter 03 • Today & Everyday Habits",
                    title: "Practical Guidance for Today",
                    subtitle: "Grounded pointers for work, home, and money—written for everyday clarity.",
                    glyph: "♄",
                    tint: emeraldAccent,
                    motif: 0
                )
                
                drawIllustratedCard(
                    title: "At Work & Decision-Making",
                    body: cleanPlainText("\(digest.officeHighlight) Worth keeping in mind: \(digest.officeCaution)"),
                    glyph: "♃",
                    badge: "WORK",
                    accent: slateAccent,
                    motif: 0
                )
                
                drawIllustratedCard(
                    title: "At Home & With Loved Ones",
                    body: cleanPlainText("\(digest.homeHighlight) Worth keeping in mind: \(digest.homeCaution)"),
                    glyph: "☽",
                    badge: "HOME",
                    accent: coralAccent,
                    motif: 1
                )
                
                drawIllustratedCard(
                    title: "Money & Smart Choices",
                    body: cleanPlainText("\(digest.wealthHighlight) Worth keeping in mind: \(digest.wealthCaution)"),
                    glyph: "♀",
                    badge: "FINANCE",
                    accent: emeraldAccent,
                    motif: 0
                )
                
                if let firstHabit = laalItems.first {
                    drawIllustratedCard(
                        title: "Simple Grounding Habit",
                        body: cleanPlainText("\(firstHabit.detail) Practical habit: \(firstHabit.upay)"),
                        glyph: "☉",
                        badge: "HABIT",
                        accent: goldAccent,
                        fill: warmCream,
                        motif: 1
                    )
                }
                
                drawIllustratedCard(
                    title: "Number Rhythm Snapshot",
                    body: "This year carries a \(numCurrent.vedicPersonalYear) rhythm (Life Path \(numCurrent.westernLifePath)), shifting toward a \(numNext.vedicPersonalYear) rhythm next year. Treat it as a gentle nudge to stay intentional rather than a rigid rule.",
                    glyph: "∞",
                    badge: "NUMBERS",
                    accent: violetAccent,
                    motif: 0
                )
                
                drawFooter()
            }
            return outputURL
        } catch {
            return nil
        }
    }
    
    private static func monthShortName(_ index: Int) -> String {
        let months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
        return (1...12).contains(index) ? months[index - 1] : "Jan"
    }
    
    private static func zodiacGlyph(for rashi: Rashi) -> String {
        switch rashi {
        case .aries: return "♈"
        case .taurus: return "♉"
        case .gemini: return "♊"
        case .cancer: return "♋"
        case .leo: return "♌"
        case .virgo: return "♍"
        case .libra: return "♎"
        case .scorpio: return "♏"
        case .sagittarius: return "♐"
        case .capricorn: return "♑"
        case .aquarius: return "♒"
        case .pisces: return "♓"
        }
    }
    
    private static func cleanPlainText(_ raw: String) -> String {
        var text = raw
        let replacements: [(String, String)] = [
            ("D10 Lagna ", "career focus "),
            ("D9 Navamsha Lagna ", "long-term partnership focus "),
            ("D9 Navamsha", "partnership depth"),
            ("D4 Chaturthamsha", "home & place"),
            ("D2 Hora", "wealth rhythm"),
            ("D1 7th house", "partnership house"),
            ("D1 H", "life area "),
            ("D9 H", "partnership area "),
            ("D4 H", "home area "),
            ("D2 H", "wealth area "),
            ("SAV ", "support index "),
            ("BAV ", "personal support "),
            ("Mahadasha/Antardasha", "major/sub life chapters"),
            ("Mahadasha", "major life chapter"),
            ("Antardasha", "sub-chapter"),
            ("Pratyantardasha", "focused phase"),
            ("Bhukti", "phase"),
            ("Kuja Dosha", "strong drive pattern"),
            ("Chandrashtama", "sensitive emotional day"),
            ("Tara Bala", "daily rhythm"),
            ("Tara ", "rhythm "),
            ("Lagna", "rising sign"),
            ("Rashi", "moon sign"),
            ("Grahas", "influences"),
            ("Graha", "influence"),
            ("Surya", "Sun"),
            ("Chandra", "Moon"),
            ("Mangal", "Mars"),
            ("Budha", "Mercury"),
            ("Guru", "Jupiter"),
            ("Shukra", "Venus"),
            ("Shani", "Saturn"),
            ("Khana #", "area "),
            ("Pakka Ghar", "natural home base"),
            ("Upay:", "Helpful practice:")
        ]
        for (target, replacement) in replacements {
            text = text.replacingOccurrences(of: target, with: replacement)
        }
        while text.contains("  ") {
            text = text.replacingOccurrences(of: "  ", with: " ")
        }
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    private static func drawNorthIndianDiagram(
        in rect: CGRect,
        baseRashi: Rashi,
        positions: [PlanetPosition],
        strokeColor: UIColor,
        fill: UIColor,
        textColor: UIColor
    ) {
        fill.setFill()
        UIBezierPath(roundedRect: rect, cornerRadius: 12).fill()
        
        strokeColor.setStroke()
        let path = UIBezierPath(rect: rect.insetBy(dx: 4, dy: 4))
        path.move(to: CGPoint(x: rect.minX + 4, y: rect.minY + 4))
        path.addLine(to: CGPoint(x: rect.maxX - 4, y: rect.maxY - 4))
        path.move(to: CGPoint(x: rect.maxX - 4, y: rect.minY + 4))
        path.addLine(to: CGPoint(x: rect.minX + 4, y: rect.maxY - 4))
        
        path.move(to: CGPoint(x: rect.midX, y: rect.minY + 4))
        path.addLine(to: CGPoint(x: rect.minX + 4, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY - 4))
        path.addLine(to: CGPoint(x: rect.maxX - 4, y: rect.midY))
        path.close()
        path.lineWidth = 1.15
        path.stroke()
        
        let centers: [Int: CGPoint] = [
            1: CGPoint(x: 0.50, y: 0.25),
            2: CGPoint(x: 0.25, y: 0.11),
            3: CGPoint(x: 0.11, y: 0.25),
            4: CGPoint(x: 0.25, y: 0.50),
            5: CGPoint(x: 0.11, y: 0.75),
            6: CGPoint(x: 0.25, y: 0.89),
            7: CGPoint(x: 0.50, y: 0.75),
            8: CGPoint(x: 0.75, y: 0.89),
            9: CGPoint(x: 0.89, y: 0.75),
            10: CGPoint(x: 0.75, y: 0.50),
            11: CGPoint(x: 0.89, y: 0.25),
            12: CGPoint(x: 0.75, y: 0.11)
        ]
        
        let para = NSMutableParagraphStyle()
        para.alignment = .center
        
        for house in 1...12 {
            let rashiNum = ((baseRashi.rawValue + house - 2) % 12) + 1
            let rashiObj = Rashi(rawValue: rashiNum) ?? .aries
            let planetsInHouse = positions
                .filter { $0.house == house }
                .map { $0.graha.shortCode }
                .joined(separator: " ")
            let header = "\(rashiNum) \(zodiacGlyph(for: rashiObj))"
            let label = planetsInHouse.isEmpty ? header : "\(header)\n\(planetsInHouse)"
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.boldSystemFont(ofSize: 7.4),
                .foregroundColor: textColor,
                .paragraphStyle: para
            ]
            let c = centers[house] ?? CGPoint(x: 0.5, y: 0.5)
            let box = CGRect(
                x: rect.minX + rect.width * c.x - 24,
                y: rect.minY + rect.height * c.y - 18,
                width: 48,
                height: 36
            )
            (label as NSString).draw(in: box, withAttributes: attrs)
        }
    }
}
#endif
