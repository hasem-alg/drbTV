import SwiftUI

struct RootView: View {
    @Binding var hasEnteredApp: Bool
    @AppStorage("drb.language") private var language = "ar"

    var body: some View {
        ZStack {
            DrbBackground()
            TabView {
                StreamView()
                    .tabItem { Label(L10n.t("Mirror iPhone"), systemImage: "tv.fill") }
                ComingSoonView(title: L10n.t("Car"), icon: "car.fill")
                    .tabItem { Label(L10n.t("Car"), systemImage: "car.fill") }
                ComingSoonView(title: L10n.t("Files"), icon: "square.grid.2x2.fill")
                    .tabItem { Label(L10n.t("Files"), systemImage: "square.grid.2x2.fill") }
                ComingSoonView(title: L10n.t("Audio"), icon: "speaker.wave.2.fill")
                    .tabItem { Label(L10n.t("Audio"), systemImage: "speaker.wave.2.fill") }
                AccountView(hasEnteredApp: $hasEnteredApp)
                    .tabItem { Label(L10n.t("Account"), systemImage: "person.crop.circle.fill") }
            }
            .tint(Color.drbAccent)
            .id(language)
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
            .ignoresSafeArea()
    }
}

extension Color {
    static let drbAccent = Color(red: 0.09, green: 0.18, blue: 0.30)
    static let drbCard = Color.white.opacity(0.94)
    static let drbText = Color.black.opacity(0.88)
    static let drbSecondaryText = Color.black.opacity(0.58)
}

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
                    if showPreview { previewSection }
                    carPlayStatus
                }
                .padding()
            }
            .scrollContentBackground(.hidden)
            .background(Color.clear)
            .navigationTitle(L10n.t("Mirror iPhone"))
            .toolbarBackground(.hidden, for: .navigationBar)
            .overlay(BroadcastPickerHost().frame(width: 1, height: 1), alignment: .topLeading)
            .sheet(isPresented: $showPaywall) { PaywallView() }
        }
    }

    private var optionsCard: some View {
        VStack(spacing: 0) {
            OptionRow(icon: "rectangle.on.rectangle",
                      title: L10n.t("Mirror iPhone"),
                      subtitle: receiver.isStreaming ? L10n.t("Live") :
                        L10n.t(sub.isPro ? "Start mirroring" : "Subscription required"),
                      highlight: receiver.isStreaming) {
                if sub.isPro { BroadcastPicker.shared.present() }
                else { showPaywall = true }
            }
            Divider().padding(.horizontal)
            OptionRow(icon: "folder", title: L10n.t("Files"),
                      subtitle: L10n.t("Coming soon"), enabled: false) {}
            Divider().padding(.horizontal)
            OptionRow(icon: "globe", title: L10n.t("Web"),
                      subtitle: L10n.t("Coming soon"), enabled: false) {}
        }
        .background(Color.drbCard)
        .clipShape(RoundedRectangle(cornerRadius: 24))
    }

    private var qualityTitle: String {
        switch receiver.quality {
        case .low: return L10n.t("Lower delay and battery use")
        case .medium: return L10n.t("Recommended for most use")
        case .high: return L10n.t("Sharper image, higher usage")
        }
    }

    private func qualityName(_ q: MirrorQuality) -> String {
        switch q {
        case .low: return L10n.t("Fast")
        case .medium: return L10n.t("Balanced")
        case .high: return L10n.t("High")
        }
    }

    private var qualityCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L10n.t("Quality")).font(.headline)
            Picker(L10n.t("Quality"), selection: $receiver.quality) {
                ForEach(MirrorQuality.allCases) { q in Text(qualityName(q)).tag(q) }
            }
            .pickerStyle(.segmented)
            Text(qualityTitle).font(.footnote).foregroundStyle(.secondary)
            Divider()
            Toggle(L10n.t("Show preview"), isOn: $showPreview).tint(Color.drbAccent)
        }
        .padding()
        .background(Color.drbCard)
        .clipShape(RoundedRectangle(cornerRadius: 24))
    }

    private var liveCard: some View {
        VStack(spacing: 14) {
            HStack {
                Circle().fill(Color.red).frame(width: 10, height: 10)
                Text(L10n.t("Live")).font(.headline)
                Spacer()
            }
            HStack {
                StatTile(value: String(receiver.fps), label: L10n.t("Frames/sec"))
                StatTile(value: String(receiver.kbPerSecond), label: L10n.t("KB/sec"))
                StatTile(value: resolutionText, label: L10n.t("Resolution"))
            }
            Button(role: .destructive) {
                receiver.stopBroadcast()
            } label: {
                Label(L10n.t("Stop mirroring"), systemImage: "stop.fill")
                    .frame(maxWidth: .infinity).padding()
            }
        }
        .padding()
        .background(Color.drbCard)
        .clipShape(RoundedRectangle(cornerRadius: 24))
    }

    private var resolutionText: String {
        let s = receiver.resolution
        guard s.width > 0 else { return "—" }
        return "\(Int(s.width)) × \(Int(s.height))"
    }

    private var previewSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(L10n.t("Preview")).font(.headline)
                Spacer()
                Text(L10n.t(receiver.isStreaming ? "Live" : "Waiting"))
                    .font(.caption).foregroundStyle(.secondary)
            }
            ZStack {
                RoundedRectangle(cornerRadius: 20).fill(Color.drbCard)
                if let frame = receiver.latestFrame, receiver.isStreaming {
                    Image(uiImage: frame).resizable().scaledToFit().padding(8)
                } else {
                    VStack(spacing: 8) {
                        Image(systemName: "rectangle.dashed").font(.largeTitle)
                        Text(L10n.t("Start mirroring to see the preview")).font(.footnote)
                    }.foregroundStyle(.secondary)
                }
            }.frame(height: 260)
        }
    }

    private var carPlayStatus: some View {
        VStack(spacing: 8) {
            Image(systemName: carPlay.isConnected ? "checkmark.circle.fill" : "car.side")
                .font(.system(size: 40)).foregroundStyle(Color.drbAccent)
            Text(L10n.t(carPlay.isConnected ? "CarPlay connected" : "CarPlay disconnected"))
                .font(.title3.bold())
            Text(L10n.t(carPlay.isConnected ? "Your car is connected" : "Connect your car to use CarPlay"))
                .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }.padding(.top, 8)
    }
}

struct StatTile: View {
    let value: String
    let label: String
    var body: some View {
        VStack(spacing: 4) {
            Text(value).font(.headline).monospacedDigit().lineLimit(1).minimumScaleFactor(0.5)
            Text(label).font(.caption).foregroundStyle(.secondary)
        }.frame(maxWidth: .infinity).padding(.vertical, 10)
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
                Image(systemName: icon).font(.title2).foregroundStyle(Color.drbAccent)
                    .frame(width: 52, height: 52)
                    .background(Color.drbAccent.opacity(0.15))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.headline).foregroundStyle(Color.drbText)
                    Text(subtitle).font(.subheadline).foregroundStyle(highlight ? Color.green : Color.secondary)
                }
                Spacer()
                Image(systemName: "chevron.forward").foregroundStyle(.secondary)
            }
            .padding().contentShape(Rectangle()).opacity(enabled ? 1 : 0.5)
        }.disabled(!enabled)
    }
}

struct ComingSoonView: View {
    let title: String
    let icon: String
    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                Image(systemName: icon).font(.system(size: 48)).foregroundStyle(Color.drbAccent)
                Text(L10n.t("Coming soon")).font(.title2.bold())
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .navigationTitle(title)
            .toolbarBackground(.hidden, for: .navigationBar)
        }
    }
}
