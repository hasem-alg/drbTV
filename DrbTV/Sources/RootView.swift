import SwiftUI

struct RootView: View {
    var body: some View {
        TabView {
            StreamView()
                .tabItem { Label("بث", systemImage: "tv.fill") }
            ComingSoonView(title: "الرحلات", icon: "car.fill")
                .tabItem { Label("الرحلات", systemImage: "car.fill") }
            ComingSoonView(title: "الأدوات", icon: "square.grid.2x2.fill")
                .tabItem { Label("الأدوات", systemImage: "square.grid.2x2.fill") }
            ComingSoonView(title: "الأصوات", icon: "speaker.wave.2.fill")
                .tabItem { Label("الأصوات", systemImage: "speaker.wave.2.fill") }
            ComingSoonView(title: "حسابي", icon: "person.crop.circle.fill")
                .tabItem { Label("حسابي", systemImage: "person.crop.circle.fill") }
        }
        .tint(Color.drbBlue)
    }
}

extension Color {
    static let drbBlue = Color(red: 0.23, green: 0.51, blue: 0.96)
    static let drbCard = Color(white: 0.11)
}

// MARK: - شاشة البث

struct StreamView: View {
    @ObservedObject private var receiver = MirrorReceiver.shared
    @ObservedObject private var carPlay = CarPlayState.shared

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    optionsCard
                    previewSection
                    carPlayStatus
                }
                .padding()
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("بث")
            .overlay(BroadcastPickerHost().frame(width: 1, height: 1), alignment: .topLeading)
        }
    }

    private var optionsCard: some View {
        VStack(spacing: 0) {
            OptionRow(icon: "rectangle.on.rectangle", title: "انعكاس iPhone", subtitle: "شارك شاشتك مباشرة") {
                BroadcastPicker.shared.present()
            }
            Divider().background(Color.white.opacity(0.1)).padding(.horizontal)
            OptionRow(icon: "folder", title: "فيديوهات محلية", subtitle: "قريباً", enabled: false) {}
            Divider().background(Color.white.opacity(0.1)).padding(.horizontal)
            OptionRow(icon: "globe", title: "المتصفح", subtitle: "قريباً", enabled: false) {}
        }
        .background(Color.drbCard)
        .clipShape(RoundedRectangle(cornerRadius: 24))
    }

    private var previewSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("معاينة الانعكاس").font(.headline)
                Spacer()
                HStack(spacing: 6) {
                    Circle()
                        .fill(receiver.isStreaming ? Color.green : Color.gray)
                        .frame(width: 8, height: 8)
                    Text(receiver.isStreaming ? "شغال · \(receiver.fps) إطار/ث" : "متوقف")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            ZStack {
                RoundedRectangle(cornerRadius: 20).fill(Color.drbCard)
                if let frame = receiver.latestFrame {
                    Image(uiImage: frame)
                        .resizable()
                        .scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .padding(8)
                } else {
                    VStack(spacing: 8) {
                        Image(systemName: "rectangle.dashed")
                            .font(.largeTitle)
                            .foregroundStyle(.secondary)
                        Text("اضغط «انعكاس iPhone» ثم «بدء المشاركة»")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .frame(height: 320)
        }
    }

    private var carPlayStatus: some View {
        VStack(spacing: 8) {
            Image(systemName: carPlay.isConnected ? "checkmark.circle.fill" : "car.side")
                .font(.system(size: 40))
                .foregroundStyle(carPlay.isConnected ? Color.green : Color.drbBlue)
            Text(carPlay.isConnected ? "CarPlay متصل" : "CarPlay غير متصل")
                .font(.title3.bold())
            Text(carPlay.isConnected
                 ? "الانعكاس يظهر الحين على شاشة سيارتك."
                 : "اتصل بسيارتك للمشاهدة على شاشتها. المعاينة تشتغل على الجوال.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 8)
    }
}

struct OptionRow: View {
    let icon: String
    let title: String
    let subtitle: String
    var enabled = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundStyle(Color.drbBlue)
                    .frame(width: 56, height: 56)
                    .background(Color.drbBlue.opacity(0.15))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.headline).foregroundStyle(.white)
                    Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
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
                Image(systemName: icon).font(.system(size: 48)).foregroundStyle(Color.drbBlue)
                Text("قريباً").font(.title2.bold())
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.black.ignoresSafeArea())
            .navigationTitle(title)
        }
    }
}
