import SwiftUI

public struct HomeDashboardView: View {
    @Environment(\.khsColors) private var colors

    public let carPlayConnected: Bool
    public let playlistCount: Int
    public let airPlayActive: Bool
    public let observationCount: Int
    public let onNavigate: (AppRoute) -> Void

    private struct Tile: Identifiable {
        let id: String
        let number: String
        let title: String
        let subtitle: String
        let metric: String
        let tone: KhsCardTone
        let systemImage: String
        let route: AppRoute
    }

    private var tiles: [Tile] {
        [
            Tile(
                id: "01",
                number: "01",
                title: "CarPlay Setup",
                subtitle: "CarPlay check, layout & live side card",
                metric: carPlayConnected ? "READY" : "SETUP",
                tone: .mint,
                systemImage: "car.fill",
                route: .carSetup
            ),
            Tile(
                id: "02",
                number: "02",
                title: "Watch Videos",
                subtitle: "Local files, HLS streams & Persian subtitles",
                metric: playlistCount > 0 ? "\(playlistCount)" : "PLAY",
                tone: .dark,
                systemImage: "play.fill",
                route: .videos
            ),
            Tile(
                id: "03",
                number: "03",
                title: "YouTube & Browser",
                subtitle: "Web video, shared cookies & +15s skip",
                metric: "WEB",
                tone: .butter,
                systemImage: "globe",
                route: .browser
            ),
            Tile(
                id: "04",
                number: "04",
                title: "AirPlay & Screen",
                subtitle: "AirPlay video & external display status",
                metric: airPlayActive ? "LIVE" : "IDLE",
                tone: .sky,
                systemImage: "airplayvideo",
                route: .airPlay
            ),
            Tile(
                id: "05",
                number: "05",
                title: "CarPlay Diagnostics",
                subtitle: "Device facts, capabilities & test journal",
                metric: "\(observationCount)",
                tone: .lilac,
                systemImage: "waveform.path.ecg",
                route: .diagnostics
            ),
            Tile(
                id: "06",
                number: "06",
                title: "Test Display",
                subtitle: "Color bars & live CADisplayLink FPS counter",
                metric: "FPS",
                tone: .neutral,
                systemImage: "display",
                route: .testDisplay
            ),
            Tile(
                id: "07",
                number: "07",
                title: "Settings",
                subtitle: "Theme, playback ceiling, subtitles & export",
                metric: "PREF",
                tone: .neutral,
                systemImage: "gearshape.fill",
                route: .settings
            )
        ]
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                heroCard

                HStack {
                    SectionTitle("Quick modules")
                    Spacer()
                    Text("7 tools")
                        .font(KhsFont.labelMedium)
                        .foregroundStyle(colors.muted)
                }
                .padding(.top, 4)

                LazyVGrid(
                    columns: [
                        GridItem(.flexible(), spacing: 14),
                        GridItem(.flexible(), spacing: 14)
                    ],
                    spacing: 14
                ) {
                    ForEach(tiles) { tile in
                        bentoCard(tile)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 8)
            .padding(.bottom, 12)
        }
    }

    private var heroCard: some View {
        KhsCard(tone: .lime, radius: KhsRadius.feature, padding: 24, spacing: 12) {
            HStack {
                KhsBadge(
                    BuildConfig.drivingLockEnforced ? "DRIVING LOCK · 30 KM/H" : "PERSONAL BUILD",
                    containerColor: Color(hex: 0x161715),
                    contentColor: .white
                )
                Spacer()
                KhsBadge(
                    carPlayConnected ? "CARPLAY CONNECTED" : "CARPLAY STANDBY",
                    containerColor: Color(hex: 0x161715).opacity(0.12),
                    contentColor: Color(hex: 0x161715)
                )
            }

            Text("VIDEO & YOUTUBE\nON YOUR CAR SCREEN")
                .font(KhsFont.displaySmall)
                .foregroundStyle(Color(hex: 0x161715))
                .fixedSize(horizontal: false, vertical: true)

            Text("Shared AVPlayer, embedded YouTube browser with +15s skip, and Apple CarPlay live side card next to Maps.")
                .font(KhsFont.bodyMedium)
                .foregroundStyle(Color(hex: 0x161715).opacity(0.84))

            HStack(spacing: 10) {
                KhsDarkButton("Car Setup", systemImage: "car.fill") {
                    onNavigate(.carSetup)
                }
                KhsOutlineButton(
                    "YouTube",
                    systemImage: "globe",
                    borderColor: Color(hex: 0x161715),
                    contentColor: Color(hex: 0x161715)
                ) {
                    onNavigate(.browser)
                }
            }
            .padding(.top, 2)
        }
    }

    private func bentoCard(_ tile: Tile) -> some View {
        let isDarkTile = tile.tone == .dark
        let fg = tile.tone.style(in: colors).fg
        return KhsClickableCard(tone: tile.tone, padding: 18) {
            onNavigate(tile.route)
        } content: {
            HStack {
                ZStack {
                    Circle()
                        .fill(isDarkTile ? colors.lime : fg.opacity(0.10))
                        .frame(width: 38, height: 38)
                    Image(systemName: tile.systemImage)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(isDarkTile ? colors.limeInk : fg)
                }
                Spacer()
                Text(tile.number)
                    .font(KhsFont.labelMedium)
                    .foregroundStyle(isDarkTile ? colors.lime : fg.opacity(0.65))
            }

            Spacer(minLength: 10)

            Text(tile.title)
                .font(KhsFont.titleMedium)
                .lineLimit(2)

            Text(tile.subtitle)
                .font(KhsFont.bodySmall)
                .opacity(0.78)
                .lineLimit(2)

            Text(tile.metric)
                .font(KhsFont.extraBold(18))
                .foregroundStyle(isDarkTile ? colors.lime : fg)
                .padding(.top, 2)
        }
        .frame(minHeight: 186)
    }
}
