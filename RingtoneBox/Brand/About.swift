import StoreKit
import SwiftUI

// MARK: - Brand & external links (edit here only)

enum AppLinks {
    static let brand = "BananaTheSecond"
    static let youtube = "https://www.youtube.com/@charlesctchau"
    static let website = "https://www.ctchau.com/"
    static let instagram = "https://ig.me/m/charlesctchau"
    static let facebook = "https://www.facebook.com/charlesctchau"
    static let x = "https://x.com/charlesctchau"
    /// The RingtoneBox repo is not public, so this points at the author's profile.
    static let github = "https://github.com/charlesctchau/RingtoneBox"
    static let isOpenSource = true
    /// TODO: set to the numeric Apple ID from App Store Connect > RingtoneBox > App Information.
    static let appleID: String? = nil
    static var appStoreReview: String? {
        appleID.map { "https://apps.apple.com/app/id\($0)?action=write-review" }
    }
}

// MARK: - Bottom support row

/// Pinned row that opens the About / Support sheet (same layout as PixelMediaBox).
struct SupportBar: View {
    @State private var showSupport = false

    var body: some View {
        Button { showSupport = true } label: {
            HStack(spacing: 12) {
                PixelIconView(icon: .heart, size: 24)
                VStack(alignment: .leading, spacing: 2) {
                    Text(AppLinks.isOpenSource
                         ? "Open Source on GitHub • MIT License"
                         : L("support.bar.title", AppLinks.brand))
                        .font(.system(.caption, design: .monospaced)).bold()
                        .lineLimit(1).minimumScaleFactor(0.7)
                    Text(L("support.bar.sub")).font(.caption2).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(.secondary)
            }
            .frame(minHeight: 44)
            .glassCard(padding: 10, cornerRadius: 20)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $showSupport) { SupportView() }
    }
}

/// Square heart button beside the pinned CTA; opens About.
struct HeartButton: View {
    @State private var showSupport = false

    var body: some View {
        Button { showSupport = true } label: {
            PixelIconView(icon: .heart, size: 28)
                .frame(width: 52, height: 52)
                .glassCard(padding: 0, cornerRadius: 26)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(L("about.open"))
        .sheet(isPresented: $showSupport) { SupportView() }
    }
}

// MARK: - Success counter, review prompt and one-time support card

enum SupportPrompt {
    static let countKey = "rtb.successCount"
    static let cardShownKey = "rtb.supportCardShown"
    static let reviewThreshold = 3
    static let cardThreshold = 5
}

/// Counts a success each time `token` increases. The one-time card waits while `blocked`
/// (for example while another sheet is on screen) so it is never silently dropped.
struct SuccessTracker: ViewModifier {
    let token: Int
    let blocked: Bool
    @AppStorage(SupportPrompt.countKey) private var successCount = 0
    @AppStorage(SupportPrompt.cardShownKey) private var cardShown = false
    @Environment(\.requestReview) private var requestReview
    @State private var showCard = false
    @State private var cardPending = false

    func body(content: Content) -> some View {
        content
            .onChange(of: token) { old, new in
                guard new > old else { return }
                successCount += 1
                if successCount == SupportPrompt.reviewThreshold {
                    // System decides whether to actually show it (max 3 times / year).
                    requestReview()
                } else if successCount >= SupportPrompt.cardThreshold && !cardShown {
                    cardShown = true
                    cardPending = true
                    presentCardIfReady()
                }
            }
            .onChange(of: blocked) { _, _ in presentCardIfReady() }
            .sheet(isPresented: $showCard) {
                SupportView(isFirstTimeCard: true)
                    .presentationDetents([.medium, .large])
            }
    }

    private func presentCardIfReady() {
        guard cardPending, !blocked else { return }
        cardPending = false
        showCard = true
    }
}

extension View {
    func trackSuccess(_ token: Int, blocked: Bool = false) -> some View {
        modifier(SuccessTracker(token: token, blocked: blocked))
    }
}

// MARK: - Support / About page

struct SupportView: View {
    var isFirstTimeCard = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    private var versionText: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "-"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "-"
        return "v\(v) (\(b))"
    }

    var body: some View {
        ZStack {
            B2NDBackground()
            ScrollView {
                VStack(spacing: 16) {
                    HStack {
                        Spacer()
                        Button(L("common.close")) { dismiss() }
                            .font(.subheadline.bold())
                            .padding(.horizontal, 12)
                            .frame(minHeight: 44)
                            .glassCard(padding: 0, cornerRadius: 22)
                    }

                    MascotBobView(height: 110)

                    Text(isFirstTimeCard ? L("about.milestone_card") : L("about.title", AppLinks.brand))
                        .font(.system(.title3, design: .rounded).bold())
                        .multilineTextAlignment(.center)

                    Text(L("about.free_note"))
                        .font(.subheadline)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)

                    VStack(spacing: 10) {
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                            ForEach(Array(SNSLink.all.enumerated()), id: \.element.id) { index, link in
                                snsTile(link, phase: Double(index))
                            }
                        }
                        if let review = AppLinks.appStoreReview, let url = URL(string: review) {
                            Button {
                                // Always opens the review page; the system prompt is rate-limited.
                                openURL(url)
                            } label: {
                                rowLabel(L("about.rate"), icon: "star.fill", tint: .orange)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Text(L("about.footer", AppLinks.brand, versionText))
                        .font(.caption2)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                        .padding(.top, 8)
                }
                .padding(20)
            }
        }
    }

    private func rowLabel(_ title: String, icon: String, tint: Color) -> some View {
        HStack {
            Image(systemName: icon)
            Text(title).font(.headline)
            Spacer()
            Image(systemName: "arrow.up.right").font(.caption)
        }
        .padding(14)
        .frame(maxWidth: .infinity)
        .glassCard(padding: 0, cornerRadius: 16, tint: tint)
    }

    @ViewBuilder
    private func snsTile(_ link: SNSLink, phase: Double) -> some View {
        if let u = URL(string: link.url) {
            Button { openURL(u) } label: {
                VStack(spacing: 6) {
                    PixelSpriteView(grid: link.grid, palette: link.palette, pixelSize: 3.5)
                        .squashStretch(phase: phase)
                    Text(link.title)
                        .font(.system(.caption2, design: .monospaced)).bold()
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .frame(maxWidth: .infinity, minHeight: 44)
                .padding(.vertical, 12)
                .glassCard(padding: 0, cornerRadius: 16, tint: link.tint)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(link.title)
        }
    }
}

// MARK: - SNS links with generic pixel icons (no official brand logos)

struct SNSLink: Identifiable {
    let id: String
    let title: String
    let url: String
    let tint: Color
    let grid: [String]
    let palette: [Character: Color]

    private static let ink = Color(red: 0.12, green: 0.12, blue: 0.16)

    static let all: [SNSLink] = [
        SNSLink(
            id: "youtube", title: "YouTube", url: AppLinks.youtube, tint: .red,
            grid: [
                "..K......K..",
                "...K....K...",
                "....K..K....",
                "KKKKKKKKKKKK",
                "KRRRRRRRRRRK",
                "KRRRWRRRRRRK",
                "KRRRWWWRRRRK",
                "KRRRWWWWWRRK",
                "KRRRWWWRRRRK",
                "KRRRWRRRRRRK",
                "KKKKKKKKKKKK",
                "...KK..KK...",
            ],
            palette: ["K": ink, "R": Color(red: 0.93, green: 0.2, blue: 0.2), "W": .white]
        ),
        SNSLink(
            id: "instagram", title: "Instagram", url: AppLinks.instagram, tint: .purple,
            grid: [
                "............",
                "...KKKK.....",
                "KKKKKKKKKKKK",
                "KPPPPPPPPWPK",
                "KPPPKKKKPPPK",
                "KPPKOOOOKPPK",
                "KPPKOWOOKPPK",
                "KPPKOOOOKPPK",
                "KPPPKKKKPPPK",
                "KPPPPPPPPPPK",
                "KKKKKKKKKKKK",
                "............",
            ],
            palette: ["K": ink, "P": Color(red: 0.85, green: 0.3, blue: 0.6),
                      "O": Color(red: 1.0, green: 0.65, blue: 0.3), "W": .white]
        ),
        SNSLink(
            id: "facebook", title: "Facebook", url: AppLinks.facebook, tint: .blue,
            grid: [
                "......KK....",
                ".....KBBK...",
                ".....KBBK...",
                "....KBBK....",
                "KKKKKBBKKKK.",
                "KBBKBBBBBBBK",
                "KBBKBBBBBBK.",
                "KBBKBBBBBBBK",
                "KBBKBBBBBBK.",
                "KBBKBBBBBBBK",
                "KKKKKKKKKKK.",
                "............",
            ],
            palette: ["K": ink, "B": Color(red: 0.25, green: 0.47, blue: 0.95)]
        ),
        SNSLink(
            id: "x", title: "X", url: AppLinks.x, tint: .gray,
            grid: [
                "............",
                ".KKKKKKKKKK.",
                ".KWWKKKKWWK.",
                ".KKWWKKWWKK.",
                ".KKKWWWWKKK.",
                ".KKKKWWKKKK.",
                ".KKKKWWKKKK.",
                ".KKKWWWWKKK.",
                ".KKWWKKWWKK.",
                ".KWWKKKKWWK.",
                ".KKKKKKKKKK.",
                "............",
            ],
            palette: ["K": ink, "W": .white]
        ),
        SNSLink(
            id: "github", title: "GitHub", url: AppLinks.github, tint: .black,
            grid: [
                "KKKKKKKKKKKK",
                "KGGGGGGGGGGK",
                "KKKKKKKKKKKK",
                "KDDDDDDDDDDK",
                "KDWDDDDDDDDK",
                "KDDWDDDDDDDK",
                "KDDDWDDDDDDK",
                "KDDWDDDDDDDK",
                "KDWDDDWWWDDK",
                "KDDDDDDDDDDK",
                "KDDDDDDDDDDK",
                "KKKKKKKKKKKK",
            ],
            palette: ["K": ink, "G": Color(white: 0.7), "D": Color(red: 0.2, green: 0.22, blue: 0.28),
                      "W": Color(red: 0.4, green: 1.0, blue: 0.5)]
        ),
        SNSLink(
            id: "web", title: "ctchau.com", url: AppLinks.website, tint: .yellow,
            grid: [
                ".....KK.....",
                "...KKWWKK...",
                "..KWGWWGWK..",
                ".KGWGWWGWGK.",
                ".KGWGWWGWGK.",
                "KWWWWWWWWWWK",
                "KWWWWWWWWWWK",
                ".KGWGWWGWGK.",
                ".KGWGWWGWGK.",
                "..KWGWWGWK..",
                "...KKWWKK...",
                ".....KK.....",
            ],
            palette: ["K": ink, "G": Color(red: 0.35, green: 0.75, blue: 0.95),
                      "W": Color(red: 1.0, green: 0.85, blue: 0.3)]
        ),
    ]
}
