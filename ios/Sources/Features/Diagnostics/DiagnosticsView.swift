import SwiftUI
import UniformTypeIdentifiers

public struct DiagnosticsView: View {
    @Environment(\.khsColors) private var colors
    @ObservedObject private var store = DiagnosticsStore.shared

    @State private var noteText: String = ""
    @State private var notePassed: Bool = true
    @State private var exportDoc: DiagnosticsDocument?
    @State private var showExporter: Bool = false

    public init() {}

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("CarPlay Diagnostics")
                            .font(KhsFont.headlineMedium)
                            .foregroundStyle(colors.ink)
                        Text("Confirmed runtime facts, capability matrix & test journal.")
                            .font(KhsFont.bodyMedium)
                            .foregroundStyle(colors.muted)
                    }
                    Spacer()
                    Button {
                        store.refresh()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 16, weight: .semibold))
                            .frame(width: 40, height: 40)
                            .background(colors.surface, in: Circle())
                            .overlay(Circle().stroke(colors.border, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }

                KhsCard(tone: .neutral) {
                    Text("Confirmed Device Facts")
                        .font(KhsFont.titleMedium)

                    factRow("App", "\(store.facts.appName) v\(store.facts.version)")
                    factRow("Bundle ID", store.facts.bundleId)
                    factRow("Build Safety", store.facts.drivingLockMode)
                    factRow("Device / iOS", "\(store.facts.deviceModel) · iOS \(store.facts.iosVersion)")
                    factRow("CarPlay Scene", store.facts.carPlayConnected ? "Connected" : "Standby")
                    factRow("Location Auth", store.facts.locationAuth)
                    factRow("Audio Route", store.facts.audioRoute)
                }

                SectionTitle("Capability Matrix")

                ForEach(store.capabilities) { cap in
                    let tone: KhsCardTone = switch cap.status {
                    case .ready: .mint
                    case .conditional: .butter
                    case .info: .sky
                    }
                    KhsCard(tone: tone) {
                        HStack {
                            Text(cap.title)
                                .font(KhsFont.titleSmall)
                            Spacer()
                            KhsBadge(cap.status.rawValue, containerColor: Color(hex: 0x161715), contentColor: .white)
                        }
                        Text(cap.detail)
                            .font(KhsFont.bodySmall)
                    }
                }

                KhsCard(tone: .neutral) {
                    Text("Manual Test Journal")
                        .font(KhsFont.titleMedium)

                    KhsTextField("Observation note", text: $noteText, placeholder: "e.g. CarPlay +15s skip tested on Simulator")

                    HStack(spacing: 8) {
                        KhsChoiceChip("Pass", selected: notePassed) { notePassed = true }
                        KhsChoiceChip("Issue", selected: !notePassed) { notePassed = false }
                        Spacer()
                    }

                    KhsPrimaryButton("Record observation", systemImage: "plus.circle.fill") {
                        store.addObservation(note: noteText, passed: notePassed)
                        noteText = ""
                    }

                    if !store.observations.isEmpty {
                        Divider().overlay(colors.border)
                        ForEach(store.observations) { obs in
                            HStack(alignment: .top, spacing: 8) {
                                KhsBadge(
                                    obs.passed ? "PASS" : "ISSUE",
                                    containerColor: obs.passed ? colors.successBg : colors.errorBg,
                                    contentColor: obs.passed ? (colors.isDark ? colors.success : colors.mintInk) : colors.error
                                )
                                Text(obs.note)
                                    .font(KhsFont.bodySmall)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                    }
                }

                KhsCard(tone: .lilac) {
                    Text("Export Report")
                        .font(KhsFont.titleMedium)
                    HStack(spacing: 10) {
                        ShareLink(item: store.exportText()) {
                            Label("Share TXT", systemImage: "square.and.arrow.up")
                                .font(KhsFont.labelLarge)
                                .frame(maxWidth: .infinity, minHeight: 48)
                                .foregroundStyle(.white)
                                .background(Color(hex: 0x161715), in: Capsule())
                        }

                        KhsOutlineButton("Save JSON", systemImage: "doc.text", borderColor: colors.lilacInk, contentColor: colors.lilacInk) {
                            exportDoc = DiagnosticsDocument(text: store.exportJSON())
                            showExporter = true
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .fileExporter(
            isPresented: $showExporter,
            document: exportDoc,
            contentType: .json,
            defaultFilename: "carscreenplay-diagnostics"
        ) { _ in }
    }

    private func factRow(_ label: String, _ value: String) -> some View {
        HStack(alignment: .top) {
            Text(label)
                .font(KhsFont.bodySmall)
                .foregroundStyle(colors.muted)
            Spacer(minLength: 12)
            Text(value)
                .font(KhsFont.labelMedium)
                .foregroundStyle(colors.ink)
                .multilineTextAlignment(.trailing)
        }
        .padding(.vertical, 2)
    }
}

public struct DiagnosticsDocument: FileDocument {
    public static var readableContentTypes: [UTType] { [.json] }
    public var text: String

    public init(text: String) {
        self.text = text
    }

    public init(configuration: ReadConfiguration) throws {
        if let data = configuration.file.regularFileContents,
           let str = String(data: data, encoding: .utf8) {
            text = str
        } else {
            text = ""
        }
    }

    public func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data(text.utf8))
    }
}
