import SwiftUI
import UniformTypeIdentifiers
import QuickLook
import AVFoundation
import AVKit
import Combine

enum ServiceText {
    static func t(_ key: String) -> String {
        let index: Int
        switch UserDefaults.standard.string(forKey: "drb.language") ?? "ar" {
        case "ar": index = 0
        case "es": index = 1
        case "fr": index = 2
        case "tr": index = 3
        default: return L10n.t(key)
        }
        if let values = translations[key], values.indices.contains(index) { return values[index] }
        return L10n.t(key)
    }

    private static let translations: [String: [String]] = [
        "Check Settings > General > CarPlay > your car > Customize for drb carply.": ["افتح الإعدادات ثم عام ثم CarPlay ثم سيارتك ثم تخصيص، وابحث عن drb carply.", "Abre Ajustes > General > CarPlay > tu auto > Personalizar y busca drb carply.", "Ouvrez Réglages > Général > CarPlay > votre voiture > Personnaliser et cherchez drb carply.", "Ayarlar > Genel > CarPlay > aracınız > Özelleştir bölümünde drb carply arayın."],
        "CarPlay Video appears only in vehicles that support video playback. Park the vehicle before testing.": ["يظهر CarPlay Video فقط في السيارات التي تدعم تشغيل الفيديو. أوقف السيارة قبل التجربة.", "CarPlay Video solo aparece en vehículos compatibles. Estaciona antes de probar.", "CarPlay Video apparaît uniquement dans les véhicules compatibles. Stationnez avant le test.", "CarPlay Video yalnızca uyumlu araçlarda görünür. Testten önce aracı park edin."],
        "If the app is missing from Customize, confirm video support with your vehicle manufacturer.": ["إذا لم يظهر التطبيق في تخصيص، تأكد من دعم الفيديو لدى وكيل السيارة.", "Si la app no aparece en Personalizar, confirma la compatibilidad con el fabricante.", "Si l’app manque dans Personnaliser, vérifiez la prise en charge auprès du constructeur.", "Uygulama Özelleştir’de yoksa video desteğini araç üreticisine sorun."],
        "Quality settings": ["إعدادات الجودة", "Ajustes de calidad", "Réglages de qualité", "Kalite ayarları"],
        "Home": ["الرئيسية", "Inicio", "Accueil", "Ana sayfa"],
        "Quick access": ["وصول سريع", "Acceso rápido", "Accès rapide", "Hızlı erişim"],
        "Car connection": ["اتصال السيارة", "Conexión del auto", "Connexion voiture", "Araç bağlantısı"],
        "Car audio route detected": ["تم رصد صوت السيارة", "Audio del auto detectado", "Audio voiture détecté", "Araç sesi algılandı"],
        "No car audio route detected": ["لم يُرصد صوت السيارة", "Audio del auto no detectado", "Aucun audio voiture détecté", "Araç sesi algılanmadı"],
        "App CarPlay session": ["جلسة CarPlay للتطبيق", "Sesión CarPlay de la app", "Session CarPlay de l’app", "Uygulama CarPlay oturumu"],
        "Connected": ["متصل", "Conectado", "Connecté", "Bağlı"],
        "Disconnected": ["غير متصل", "Desconectado", "Déconnecté", "Bağlı değil"],
        "Check connection": ["فحص الاتصال", "Comprobar conexión", "Vérifier la connexion", "Bağlantıyı kontrol et"],
        "Connection guide": ["دليل الاتصال", "Guía de conexión", "Guide de connexion", "Bağlantı rehberi"],
        "Connect your iPhone using USB or wireless CarPlay.": ["صل الآيفون عبر USB أو CarPlay اللاسلكي.", "Conecta el iPhone por USB o CarPlay inalámbrico.", "Connectez l’iPhone par USB ou CarPlay sans fil.", "iPhone’u USB veya kablosuz CarPlay ile bağlayın."],
        "Open CarPlay in your car settings and select your iPhone.": ["افتح CarPlay في إعدادات السيارة واختر الآيفون.", "Abre CarPlay en los ajustes del auto y elige el iPhone.", "Ouvrez CarPlay dans les réglages de la voiture et choisissez l’iPhone.", "Araç ayarlarında CarPlay’i açıp iPhone’u seçin."],
        "Check that Siri is enabled on the iPhone.": ["تأكد من تفعيل Siri على الآيفون.", "Comprueba que Siri esté activado.", "Vérifiez que Siri est activé.", "iPhone’da Siri’nin açık olduğunu kontrol edin."],
        "Import files": ["استيراد ملفات", "Importar archivos", "Importer des fichiers", "Dosya içe aktar"],
        "Your library is empty": ["المكتبة فارغة", "La biblioteca está vacía", "La bibliothèque est vide", "Kitaplık boş"],
        "Import PDF, images, videos or audio from Files.": ["استورد PDF أو صورًا أو فيديو أو صوتًا من تطبيق الملفات.", "Importa PDF, imágenes, vídeos o audio desde Archivos.", "Importez des PDF, images, vidéos ou sons depuis Fichiers.", "Dosyalar’dan PDF, resim, video veya ses aktarın."],
        "Remove": ["إزالة", "Eliminar", "Retirer", "Kaldır"],
        "Remove this copy?": ["إزالة هذه النسخة؟", "¿Eliminar esta copia?", "Retirer cette copie ?", "Bu kopya kaldırılsın mı?"],
        "The original file is unaffected.": ["الملف الأصلي لن يتأثر.", "El original no se modificará.", "Le fichier original restera intact.", "Orijinal dosya etkilenmez."],
        "Library operation failed": ["تعذّر استيراد الملف أو حفظ التغيير.", "No se pudo guardar el cambio.", "Impossible d’enregistrer la modification.", "Değişiklik kaydedilemedi."],
        "Audio playback failed": ["تعذّر تشغيل الملف الصوتي.", "No se pudo reproducir el audio.", "Lecture audio impossible.", "Ses oynatılamadı."],
        "Audio library is empty": ["مكتبة الصوت فارغة", "La biblioteca de audio está vacía", "La bibliothèque audio est vide", "Ses kitaplığı boş"],
        "Import an audio file to start listening.": ["استورد ملفًا صوتيًا لتشغيله.", "Importa un audio para escucharlo.", "Importez un fichier audio pour l’écouter.", "Dinlemek için bir ses dosyası aktarın."],
        "Import audio": ["استيراد صوت", "Importar audio", "Importer un audio", "Ses içe aktar"],
        "Previous": ["السابق", "Anterior", "Précédent", "Önceki"],
        "Next": ["التالي", "Siguiente", "Suivant", "Sonraki"],
        "Play": ["تشغيل", "Reproducir", "Lire", "Oynat"],
        "Pause": ["إيقاف مؤقت", "Pausar", "Pause", "Duraklat"],
        "Recent files": ["الملفات الأخيرة", "Archivos recientes", "Fichiers récents", "Son dosyalar"],
        "Open": ["فتح", "Abrir", "Ouvrir", "Aç"],
        "No recent files": ["لا توجد ملفات حديثة", "Sin archivos recientes", "Aucun fichier récent", "Son dosya yok"]
    ]
}

enum ServiceTab: Hashable { case home, car, files, audio, account }

struct HomeDashboard: View {
    @Binding var tab: ServiceTab
    @ObservedObject private var library = ServiceLibrary.shared

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    NavigationLink {
                        VideoLibraryView()
                    } label: {
                        ZStack(alignment: .bottomLeading) {
                            Image("Background").resizable().scaledToFill()
                                .frame(height: 190).clipped()
                            LinearGradient(colors: [.clear, .black.opacity(0.72)], startPoint: .center, endPoint: .bottom)
                            HStack {
                                Label(VideoText.t("Videos"), systemImage: "play.rectangle.fill")
                                    .font(.title3.bold())
                                Spacer()
                                Image(systemName: "chevron.forward")
                            }
                            .foregroundStyle(.white).padding(18)
                        }
                        .frame(height: 190).clipShape(RoundedRectangle(cornerRadius: 24))
                    }
                    .buttonStyle(.plain)
                    NavigationLink { StreamView() } label: {
                        HStack {
                            Label(L10n.t("Mirror iPhone"), systemImage: "rectangle.on.rectangle")
                            Spacer()
                            Image(systemName: "chevron.forward")
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding().background(Color.drbCard, in: RoundedRectangle(cornerRadius: 16))
                    }.foregroundStyle(Color.drbAccent)
                    Text(ServiceText.t("Quick access")).font(.title3.bold())
                    HStack(spacing: 12) {
                        shortcut("Car", icon: "car.fill", to: .car)
                        shortcut("Files", icon: "folder.fill", to: .files)
                        shortcut("Audio", icon: "speaker.wave.2.fill", to: .audio)
                    }
                    NavigationLink { MirrorQualitySettingsView() } label: {
                        Label(ServiceText.t("Quality settings"), systemImage: "slider.horizontal.3")
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding().background(Color.drbCard, in: RoundedRectangle(cornerRadius: 16))
                    }.foregroundStyle(Color.drbAccent)
                    Text(ServiceText.t("Recent files")).font(.title3.bold())
                    if let item = library.items.first {
                        Button { tab = .files } label: {
                            Label(item.title, systemImage: item.kind.icon)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding().background(Color.drbCard, in: RoundedRectangle(cornerRadius: 16))
                        }.foregroundStyle(Color.drbAccent)
                    } else {
                        Text(ServiceText.t("No recent files")).foregroundStyle(.secondary)
                    }
                }.padding()
            }
            .navigationTitle(ServiceText.t("Home"))
        }
    }

    private func shortcut(_ title: String, icon: String, to destination: ServiceTab) -> some View {
        Button { tab = destination } label: {
            VStack(spacing: 10) {
                Image(systemName: icon).font(.title2)
                Text(L10n.t(title)).font(.subheadline.weight(.semibold))
            }
            .frame(maxWidth: .infinity, minHeight: 92)
            .background(Color.drbCard, in: RoundedRectangle(cornerRadius: 18))
        }.foregroundStyle(Color.drbAccent)
    }
}

struct CarStatusView: View {
    @ObservedObject private var carPlay = CarPlayState.shared
    @State private var carAudio = false
    @State private var showGuide = true

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    statusCard(icon: "car.fill", title: ServiceText.t("Car connection"),
                               detail: ServiceText.t(carAudio ? "Car audio route detected" : "No car audio route detected"),
                               active: carAudio)
                    statusCard(icon: "carplay", title: ServiceText.t("App CarPlay session"),
                               detail: ServiceText.t(carPlay.isConnected ? "Connected" : "Disconnected"),
                               active: carPlay.isConnected)
                    Button { refresh() } label: {
                        Label(ServiceText.t("Check connection"), systemImage: "arrow.clockwise")
                            .frame(maxWidth: .infinity).padding()
                    }
                    .buttonStyle(.borderedProminent).tint(Color.drbAccent)
                    DisclosureGroup(ServiceText.t("Connection guide"), isExpanded: $showGuide) {
                        VStack(alignment: .leading, spacing: 12) {
                            Text(ServiceText.t("Connect your iPhone using USB or wireless CarPlay."))
                            Text(ServiceText.t("Open CarPlay in your car settings and select your iPhone."))
                            Text(ServiceText.t("Check that Siri is enabled on the iPhone."))
                            Text(ServiceText.t("Check Settings > General > CarPlay > your car > Customize for drb carply."))
                            Text(ServiceText.t("CarPlay Video appears only in vehicles that support video playback. Park the vehicle before testing."))
                            Text(ServiceText.t("If the app is missing from Customize, confirm video support with your vehicle manufacturer."))
                        }.font(.subheadline).padding(.top, 10)
                    }
                    .padding().background(Color.drbCard, in: RoundedRectangle(cornerRadius: 18))
                }.padding()
            }
            .navigationTitle(L10n.t("Car"))
            .onAppear { refresh() }
            .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.routeChangeNotification)) { _ in refresh() }
        }
    }

    private func refresh() {
        carAudio = AVAudioSession.sharedInstance().currentRoute.outputs.contains { $0.portType == .carAudio }
    }

    private func statusCard(icon: String, title: String, detail: String, active: Bool) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon).font(.title2).foregroundStyle(Color.drbAccent)
            VStack(alignment: .leading, spacing: 5) {
                Text(title).font(.headline)
                Text(detail).font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer()
            Circle().fill(active ? Color.green : Color.orange).frame(width: 10, height: 10)
        }.padding().background(Color.drbCard, in: RoundedRectangle(cornerRadius: 18))
    }
}

struct FilesLibraryView: View {
    @ObservedObject private var library = ServiceLibrary.shared
    @ObservedObject private var audio = AudioPlayback.shared
    @State private var importing = false
    @State private var preview: LibraryItem?
    @State private var pendingDelete: LibraryItem?
    @State private var confirming = false

    var body: some View {
        NavigationStack {
            Group {
                if library.items.isEmpty {
                    emptyLibrary(icon: "folder", title: ServiceText.t("Your library is empty"),
                                 detail: ServiceText.t("Import PDF, images, videos or audio from Files."))
                } else {
                    List(library.items) { item in
                        Button { preview = item } label: {
                            Label(item.title, systemImage: item.kind.icon)
                                .foregroundStyle(Color.drbAccent)
                        }
                        .swipeActions {
                            Button(role: .destructive) { pendingDelete = item; confirming = true } label: {
                                Label(ServiceText.t("Remove"), systemImage: "trash")
                            }
                        }
                    }.listStyle(.insetGrouped)
                }
            }
            .navigationTitle(L10n.t("Files"))
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { importing = true } label: { Label(ServiceText.t("Import files"), systemImage: "plus") }
                }
            }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.pdf, .image, .movie, .audio],
                          allowsMultipleSelection: true) { result in
                switch result {
                case .success(let urls): library.importFiles(urls)
                case .failure: library.errorMessage = "Library operation failed"
                }
            }
            .sheet(item: $preview) { item in
                LibraryPreview(url: library.url(for: item)).ignoresSafeArea()
            }
            .confirmationDialog(ServiceText.t("Remove this copy?"), isPresented: $confirming,
                                titleVisibility: .visible, presenting: pendingDelete) { item in
                Button(ServiceText.t("Remove"), role: .destructive) {
                    if audio.current?.id == item.id { audio.stop() }
                    library.remove(item)
                }
                Button(L10n.t("Cancel"), role: .cancel) {}
            } message: { _ in Text(ServiceText.t("The original file is unaffected.")) }
            .alert(L10n.t("Close"), isPresented: Binding(
                get: { library.errorMessage != nil }, set: { if !$0 { library.errorMessage = nil } }
            )) { Button(L10n.t("Close")) { library.errorMessage = nil } } message: {
                Text(ServiceText.t(library.errorMessage ?? "Library operation failed"))
            }
        }
    }
}

private struct LibraryPreview: UIViewControllerRepresentable {
    let url: URL
    func makeCoordinator() -> Coordinator { Coordinator(url: url) }
    func makeUIViewController(context: Context) -> QLPreviewController {
        let controller = QLPreviewController()
        controller.dataSource = context.coordinator
        return controller
    }
    func updateUIViewController(_ controller: QLPreviewController, context: Context) {}
    final class Coordinator: NSObject, QLPreviewControllerDataSource {
        let url: URL
        init(url: URL) { self.url = url }
        func numberOfPreviewItems(in controller: QLPreviewController) -> Int { 1 }
        func previewController(_ controller: QLPreviewController, previewItemAt index: Int) -> QLPreviewItem { url as NSURL }
    }
}

struct AudioLibraryView: View {
    @ObservedObject private var library = ServiceLibrary.shared
    @ObservedObject private var audio = AudioPlayback.shared
    @State private var importing = false
    private var tracks: [LibraryItem] { library.items.filter { $0.kind == .audio } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let current = audio.current {
                        VStack(alignment: .leading, spacing: 12) {
                            Label(current.title, systemImage: "music.note").font(.headline)
                            Slider(value: Binding(get: { audio.position }, set: { audio.seek($0) }),
                                   in: 0...max(audio.duration, 0.01))
                                .tint(Color.drbAccent)
                            HStack(spacing: 24) {
                                Button { audio.skip(by: -1) } label: { Image(systemName: "backward.end.fill") }
                                    .accessibilityLabel(ServiceText.t("Previous"))
                                Button { audio.play(current) } label: {
                                    Label(ServiceText.t(audio.playing ? "Pause" : "Play"),
                                          systemImage: audio.playing ? "pause.fill" : "play.fill")
                                }.buttonStyle(.borderedProminent)
                                Button { audio.skip(by: 1) } label: { Image(systemName: "forward.end.fill") }
                                    .accessibilityLabel(ServiceText.t("Next"))
                            }.tint(Color.drbAccent)
                        }.padding().background(Color.drbCard, in: RoundedRectangle(cornerRadius: 18))
                    }
                    if tracks.isEmpty {
                        emptyLibrary(icon: "speaker.wave.2.fill", title: ServiceText.t("Audio library is empty"),
                                     detail: ServiceText.t("Import an audio file to start listening."))
                    } else {
                        ForEach(tracks) { track in
                            Button { audio.play(track) } label: {
                                HStack {
                                    Label(track.title, systemImage: "music.note")
                                    Spacer()
                                    Image(systemName: audio.current?.id == track.id && audio.playing ? "pause.fill" : "play.fill")
                                }.padding().background(Color.drbCard, in: RoundedRectangle(cornerRadius: 16))
                            }.foregroundStyle(Color.drbAccent)
                        }
                    }
                    Button { importing = true } label: {
                        Label(ServiceText.t("Import audio"), systemImage: "plus")
                    }.buttonStyle(.borderedProminent).tint(Color.drbAccent)
                }.padding()
            }
            .navigationTitle(L10n.t("Audio"))
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { importing = true } label: { Image(systemName: "plus") }
                        .accessibilityLabel(ServiceText.t("Import audio"))
                }
            }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.audio], allowsMultipleSelection: true) { result in
                switch result {
                case .success(let urls): library.importFiles(urls)
                case .failure: library.errorMessage = "Library operation failed"
                }
            }
            .alert(L10n.t("Close"), isPresented: Binding(
                get: { audio.errorMessage != nil || library.errorMessage != nil },
                set: { if !$0 { audio.errorMessage = nil; library.errorMessage = nil } }
            )) {
                Button(L10n.t("Close")) { audio.errorMessage = nil; library.errorMessage = nil }
            } message: {
                Text(ServiceText.t(audio.errorMessage ?? library.errorMessage ?? "Audio playback failed"))
            }
        }
    }
}

private func emptyLibrary(icon: String, title: String, detail: String) -> some View {
    VStack(spacing: 12) {
        Image(systemName: icon).font(.system(size: 46)).foregroundStyle(Color.drbAccent)
        Text(title).font(.title3.bold())
        Text(detail).font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
    }
    .frame(maxWidth: .infinity).padding(28)
}

struct MirrorQualitySettingsView: View {
    @ObservedObject private var receiver = MirrorReceiver.shared
    @AppStorage("drb.showPreview") private var showPreview = true

    private func name(_ quality: MirrorQuality) -> String {
        switch quality {
        case .low: return L10n.t("Fast")
        case .medium: return L10n.t("Balanced")
        case .high: return L10n.t("High")
        }
    }

    var body: some View {
        Form {
            Picker(L10n.t("Quality"), selection: $receiver.quality) {
                ForEach(MirrorQuality.allCases) { quality in
                    Text(name(quality)).tag(quality)
                }
            }.pickerStyle(.segmented)
            Toggle(L10n.t("Show preview"), isOn: $showPreview).tint(Color.drbAccent)
        }
        .navigationTitle(ServiceText.t("Quality settings"))
        .navigationBarTitleDisplayMode(.inline)
    }
}

enum VideoText {
    static func t(_ key: String) -> String {
        let values: [String: [String]] = [
            "Screen preview stays on iPhone. CarPlay Video only plays supported video files.": ["معاينة الشاشة تظهر على الآيفون. تدعم CarPlay Video تشغيل ملفات الفيديو على السيارات المتوافقة.", "Screen preview stays on iPhone. CarPlay Video only plays supported video files.", "La vista previa queda en el iPhone. CarPlay Video reproduce archivos de vídeo compatibles.", "L’aperçu reste sur l’iPhone. CarPlay Video lit les fichiers vidéo compatibles.", "Önizleme iPhone’da kalır. CarPlay Video uyumlu video dosyalarını oynatır."],
            "Videos": ["الفيديوهات", "Videos", "Vídeos", "Vidéos", "Videolar"],
            "Import video": ["استيراد فيديو", "Import video", "Importar vídeo", "Importer une vidéo", "Video içe aktar"],
            "No videos": ["لا توجد فيديوهات", "No videos", "Sin vídeos", "Aucune vidéo", "Video yok"],
            "Import a video in Files on your iPhone": ["استورد فيديو من الملفات على الآيفون", "Import a video in Files on your iPhone", "Importa un vídeo desde Archivos en el iPhone", "Importez une vidéo depuis Fichiers sur l’iPhone", "iPhone Dosyalar uygulamasından video aktarın"],
            "Video unavailable on this vehicle": ["الفيديو غير متاح في هذه السيارة", "Video unavailable on this vehicle", "Vídeo no disponible en este vehículo", "Vidéo indisponible dans ce véhicule", "Bu araçta video kullanılamıyor"],
            "CarPlay video requires a supported vehicle": ["يتطلب فيديو CarPlay سيارة تدعمه", "CarPlay video requires a supported vehicle", "CarPlay requiere un vehículo compatible", "CarPlay nécessite un véhicule compatible", "CarPlay video için desteklenen araç gerekir"],
            "Playing": ["قيد التشغيل", "Playing", "Reproduciendo", "Lecture", "Oynatılıyor"],
            "Play videos on supported CarPlay screens": ["شغّل الفيديو على شاشات CarPlay المدعومة", "Play videos on supported CarPlay screens", "Reproduce vídeos en pantallas CarPlay compatibles", "Lisez des vidéos sur les écrans CarPlay compatibles", "Desteklenen CarPlay ekranlarında video oynatın"]
        ]
        let index = ["ar": 0, "en": 1, "es": 2, "fr": 3, "tr": 4][UserDefaults.standard.string(forKey: "drb.language") ?? "ar"] ?? 1
        return values[key]?[index] ?? key
    }
}

struct VideoLibraryView: View {
    @ObservedObject private var library = ServiceLibrary.shared
    @State private var importing = false
    @State private var selected: LibraryItem?

    var body: some View {
        List {
            if library.items.filter({ $0.kind == .video }).isEmpty {
                Text(VideoText.t("Import a video in Files on your iPhone"))
                    .foregroundStyle(.secondary)
            }
            ForEach(library.items.filter { $0.kind == .video }) { item in
                Button { selected = item } label: {
                    Label(item.title, systemImage: "play.rectangle")
                }
            }
        }
        .navigationTitle(VideoText.t("Videos"))
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { importing = true } label: {
                    Label(VideoText.t("Import video"), systemImage: "plus")
                }
            }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.movie],
                      allowsMultipleSelection: true) { result in
            switch result {
            case .success(let urls): library.importFiles(urls)
            case .failure: break
            }
        }
        .sheet(item: $selected) { item in
            VideoPreviewPlayer(url: library.url(for: item))
        }
        .alert(L10n.t("Close"), isPresented: Binding(
            get: { library.errorMessage != nil }, set: { if !$0 { library.errorMessage = nil } }
        )) { Button(L10n.t("Close")) { library.errorMessage = nil } } message: {
            Text(ServiceText.t(library.errorMessage ?? "Library operation failed"))
        }
    }
}

private struct VideoPreviewPlayer: View {
    @State private var player: AVPlayer
    @Environment(\.dismiss) private var dismiss
    init(url: URL) { _player = State(initialValue: AVPlayer(url: url)) }
    var body: some View {
        VStack {
            VideoPlayer(player: player)
            Button(L10n.t("Close")) { dismiss() }.padding()
        }
        .onAppear { player.play() }
        .onDisappear { player.pause() }
    }
}
