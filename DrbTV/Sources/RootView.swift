import SwiftUI

struct RootView: View {
    @Binding var hasEnteredApp: Bool
    @AppStorage("drb.language") private var language = "ar"

    var body: some View {
        ZStack {
            DrbBackground()
            TabView {
            StreamView()
                .tabItem { Label("??", systemImage: "tv.fill") }
            ComingSoonView(title: "???", icon: "car.fill")
                .tabItem { Label("???", systemImage: "car.fill") }
            ComingSoonView(title: "???", icon: "square.grid.2x2.fill")
                .tabItem { Label("???", systemImage: "square.grid.2x2.fill") }
            ComingSoonView(title: "???", icon: "speaker.wave.2.fill")
                .tabItem { Label("???", systemImage: "speaker.wave.2.fill") }
            AccountView(hasEnteredApp: $hasEnteredApp)
                .tabItem { Label("?????", systemImage: "person.crop.circle.fill") }
            }
            .background(Color.clear)
            .tint(Color.drbAccent)
            .overlay(alignment: .topLeading) {
                Button(language == "ar" ? "English" : "��㩠�") {
                    language = language == "ar" ? "en" : "ar"
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color.drbAccent)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(.white.opacity(0.9))
                .clipShape(Capsule())
                .padding(.leading, 14)
                .padding(.top, 8)
            }
        }
    }
}

struct DrbBackground: View {
    var body: some View {
        Image("Background")
            .resizable()
            .scaledToFill()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()
            .overlay(Color.white.opacity(0.04))
            .ignoresSafeArea()
    }
}

extension Color {
    // Clean light theme: white surfaces with dark text and a restrained navy accent.
    static let drbAccent = Color(red: 0.09, green: 0.18, blue: 0.30)
    static let drbCard = Color.white.opacity(0.94)
    static let drbText = Color.black.opacity(0.88)
    static let drbSecondaryText = Color.black.opacity(0.58)
}

// MARK: - ???? ??

struct StreamView: View {
    @ObservedObject private var receiver = MirrorReceiver.shared
    @ObservedObject private var carPlay = CarPlayState.shared
    @ObservedObject private var sub = SubscriptionManager.shared
    @AppStorage("drb.showPreview") private var showPreview = true
    @State private var showPaywall = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    optionsCard
                    if receiver.isStreaming { liveCard }
                    qualityCard
                    previewSection
                    carPlayStatus
                }
                .padding()
                .animation(.easeInOut(duration: 0.25), value: receiver.isStreaming)
            }
            .scrollContentBackground(.hidden)
            .background(Color.clear)
            .navigationTitle("??")
            .toolbarBackground(.hidden, for: .navigationBar)
            .overlay(BroadcastPickerHost().frame(width: 1, height: 1), alignment: .topLeading)
            .sheet(isPresented: $showPaywall) { PaywallView() }
        }
    }

    private var optionsCard: some View {
        VStack(spacing: 0) {
            OptionRow(icon: "rectangle.on.rectangle",
                      title: "???? iPhone",
                      subtitle: receiver.isStreaming ? "??? ???" : (sub.isPro ? "???? ????? ????" : "??? ?????? ??? Pro"),
                      highlight: receiver.isStreaming) {
                if sub.isPro {
                    BroadcastPicker.shared.present()
                } else {
                    showPaywall = true
                }
            }
            Divider().background(Color.black.opacity(0.08)).padding(.horizontal)
            OptionRow(icon: "folder", title: "????? ???", subtitle: "???", enabled: false) {}
            Divider().background(Color.black.opacity(0.08)).padding(.horizontal)
            OptionRow(icon: "globe", title: "????", subtitle: "???", enabled: false) {}
        }
        .background(Color.drbCard)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color.black.opacity(0.08), lineWidth: 1))
    }

    // ??? ?? ?????: ?????? + ?? ?????
    private var liveCard: some View {
        VStack(spacing: 14) {
            HStack(spacing: 8) {
                Circle().fill(Color.red).frame(width: 10, height: 10)
                Text("????? ???").font(.headline)
                Spacer()
            }
            HStack(spacing: 10) {
                StatTile(value: "\(receiver.fps)", label: "??/?")
                StatTile(value: "\(receiver.kbPerSecond)", label: "???????/?")
                StatTile(value: resolutionText, label: "???")
            }
            Button(role: .destructive) {
                receiver.stopBroadcast()
            } label: {
                Label("???? ?????", systemImage: "stop.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.red.opacity(0.18))
                    .foregroundStyle(Color.red)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            Text("???? ??? ?? ???? ???? ?????? ? ????.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(Color.drbCard)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color.black.opacity(0.08), lineWidth: 1))
        .transition(.opacity.combined(with: .move(edge: .top)))
    }

    private var resolutionText: String {
        let s = receiver.resolution
        guard s.width > 0 else { return "?" }
        return "\(Int(s.width))?\(Int(s.height))"
    }

    // ???? ?????
    private var qualityCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("???? ?????").font(.headline)
            Picker("?????", selection: $receiver.quality) {
                ForEach(MirrorQuality.allCases) { q in
                    Text(q.title).tag(q)
                }
            }
            .pickerStyle(.segmented)
            Text(receiver.quality.subtitle)
                .font(.footnote)
                .foregroundStyle(.secondary)
            Divider().background(Color.black.opacity(0.08))
            Toggle(isOn: $showPreview) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("??? ?????? ?? ????")
                    Text("????? ???? ????")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .tint(Color.drbAccent)
        }
        .padding()
        .background(Color.drbCard)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color.black.opacity(0.08), lineWidth: 1))
    }

    @ViewBuilder
    private var previewSection: some View {
        if showPreview {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("???? ?????").font(.headline)
                    Spacer()
                    HStack(spacing: 6) {
                        Circle()
                            .fill(receiver.isStreaming ? Color.green : Color.gray)
                            .frame(width: 8, height: 8)
                        Text(receiver.isStreaming ? "???" : "????")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                ZStack {
                    RoundedRectangle(cornerRadius: 20).fill(Color.drbCard)
                    if let frame = receiver.latestFrame, receiver.isStreaming {
                        Image(uiImage: frame)
                            .resizable()
                            .interpolation(.medium)
                            .scaledToFit()
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .padding(8)
                    } else {
                        VStack(spacing: 8) {
                            Image(systemName: "rectangle.dashed")
                                .font(.largeTitle)
                                .foregroundStyle(.secondary)
                            Text("???? ????? iPhone? ?? ???? ?????")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .frame(height: 320)
            }
        }
    }

    private var carPlayStatus: some View {
        VStack(spacing: 8) {
            Image(systemName: carPlay.isConnected ? "checkmark.circle.fill" : "car.side")
                .font(.system(size: 40))
                .foregroundStyle(carPlay.isConnected ? Color.green : Color.drbAccent)
            Text(carPlay.isConnected ? "CarPlay ??" : "CarPlay ?? ??")
                .font(.title3.bold())
            Text(carPlay.isConnected
                 ? "????? ??? ???? ??? ???? ????."
                 : "???? ????? ???? ??? ?????. ?????? ????? ??? ????.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 8)
    }
}

struct StatTile: View {
    let value: String
    let label: String
    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(.title3, design: .rounded).bold())
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color.black.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

struct OptionRow: View {
    let icon: String
    let title: String
    let subtitle: String
    var enabled = true
    var highlight = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundStyle(Color.drbAccent)
                    .frame(width: 56, height: 56)
                    .background(Color.drbAccent.opacity(0.15))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.headline).foregroundStyle(Color.drbText)
                    Text(subtitle).font(.subheadline)
                        .foregroundStyle(highlight ? Color.green : Color.secondary)
                }
                Spacer()
                Image(systemName: "arrow.up.left")
                    .foregroundStyle(.secondary)
            }
            .padding()
            .opacity(enabled ? 1 : 0.45)
        }
        .disabled(!enabled)
    }
}

struct ComingSoonView: View {
    let title: String
    let icon: String
    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                Image(systemName: icon).font(.system(size: 48)).foregroundStyle(Color.drbAccent)
                Text("???").font(.title2.bold())
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.clear)
            .navigationTitle(title)
            .toolbarBackground(.hidden, for: .navigationBar)
        }
    }
}


