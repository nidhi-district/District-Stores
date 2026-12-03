// District Wrap (old "Your Year Out" story and 3D walk) is commented out.
// It was replaced by DistrictWrap.swift + DistrictWrap.html, rebuilt from scratch.
/*
import AVFoundation
import LinkPresentation
import SwiftUI
import UIKit
import WebKit

// MARK: - Entry

/// Opens the 3D walk, or the plain story for people using VoiceOver or Reduce Motion.
struct YearOutExperience: View {
    let onClose: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver

    var body: some View {
        if YearOutGameDebug.startsInStory || reduceMotion || voiceOver {
            YearOutStoryView(onClose: onClose)
        } else {
            YearOutGameView(onClose: onClose)
        }
    }
}

// MARK: - Screen

/// Your Year Out: one continuous 3D walk through the year, built in `year-out-game/` and bundled as one offline page.
/// The page asks for native things (close, share, haptics, music) over the `yearOut` message channel.
struct YearOutGameView: View {
    let onClose: () -> Void

    @State private var share: YearOutGameShare?
    @State private var loaded = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            Color(hex: 0x131316).ignoresSafeArea()
            YearOutGameWeb(isActive: scenePhase == .active, onLoaded: { loaded = true }, onMessage: handle)
                .ignoresSafeArea()
                .opacity(loaded ? 1 : 0)
            if !loaded {
                ProgressView()
                    .tint(.white)
                    .accessibilityLabel("Loading your year")
            }
        }
        .statusBarHidden()
        .animation(.easeOut(duration: 0.3), value: loaded)
        .sheet(item: $share) { item in
            YearOutGameShareSheet(item: item)
                .presentationDetents([.medium, .large])
                .ignoresSafeArea()
        }
    }

    private func handle(_ message: [String: Any]) {
        switch message["type"] as? String {
        case "close":
            onClose()
        case "share":
            guard let source = message["image"] as? String, let caption = message["caption"] as? String,
                  let comma = source.firstIndex(of: ","),
                  let data = Data(base64Encoded: String(source[source.index(after: comma)...])),
                  let image = UIImage(data: data) else { return }
            share = YearOutGameShare(image: image, caption: caption)
        case "haptic":
            playHaptic(message["style"] as? String)
        default:
            break
        }
    }

    private func playHaptic(_ style: String?) {
        switch style {
        case "success": UINotificationFeedbackGenerator().notificationOccurred(.success)
        case "heavy": UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        case "medium": UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        default: UIImpactFeedbackGenerator(style: .light).impactOccurred(intensity: 0.6)
        }
    }
}

// MARK: - Web view

private struct YearOutGameWeb: UIViewRepresentable {
    let isActive: Bool
    let onLoaded: () -> Void
    let onMessage: ([String: Any]) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        let content = configuration.userContentController
        content.add(WeakMessageHandler(context.coordinator), name: "yearOut")
        content.addUserScript(WKUserScript(source: YearOutGamePayload.script, injectionTime: .atDocumentStart, forMainFrameOnly: true))

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.isOpaque = false
        webView.backgroundColor = UIColor(red: 19 / 255, green: 19 / 255, blue: 22 / 255, alpha: 1)
        webView.scrollView.backgroundColor = webView.backgroundColor
        // The page moves through the journey itself, one finished move per swipe.
        webView.scrollView.isScrollEnabled = false
        webView.scrollView.bounces = false
        webView.scrollView.showsVerticalScrollIndicator = false
        webView.scrollView.showsHorizontalScrollIndicator = false
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.allowsLinkPreview = false
        #if DEBUG
        webView.isInspectable = true
        #endif
        context.coordinator.webView = webView
        if let url = Bundle.main.url(forResource: "YearOutGame", withExtension: "html") {
            webView.loadFileURL(url, allowingReadAccessTo: url)
        }
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        context.coordinator.parent = self
        context.coordinator.music.setActive(isActive)
    }

    static func dismantleUIView(_ webView: WKWebView, coordinator: Coordinator) {
        coordinator.music.shutDown()
        webView.configuration.userContentController.removeScriptMessageHandler(forName: "yearOut")
        webView.stopLoading()
    }

    @MainActor
    final class Coordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
        var parent: YearOutGameWeb
        weak var webView: WKWebView?
        let music = YearOutGameMusic()

        init(parent: YearOutGameWeb) {
            self.parent = parent
            super.init()
            music.onChange = { [weak self] state in self?.send(state) }
        }

        func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
            guard let body = message.body as? [String: Any] else { return }
            if body["type"] as? String == "music" {
                if body["stop"] as? Bool == true {
                    music.mute()
                } else if body["pause"] as? Bool == true {
                    music.setActive(false)
                } else {
                    music.play(trackID: body["id"] as? Int ?? 0)
                }
            } else {
                parent.onMessage(body)
            }
        }

        /// Tells the page what is playing, for the Now Playing chip.
        private func send(_ state: YearOutGameMusic.NowPlaying?) {
            let payload: [String: Any] = state.map { ["playing": true, "title": $0.title, "artist": $0.artist] } ?? ["playing": false]
            guard let data = try? JSONSerialization.data(withJSONObject: payload),
                  let json = String(data: data, encoding: .utf8) else { return }
            webView?.evaluateJavaScript("window.__yearOutMusic && window.__yearOutMusic(\(json)); void 0")
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            parent.onLoaded()
            music.play(trackID: 0)
        }

        /// The bundled page is the only thing this view may show.
        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            decisionHandler(action.request.url?.isFileURL == true ? .allow : .cancel)
        }

        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { webView.reload() }
    }
}

/// WebKit holds its message handlers strongly, which would otherwise keep the screen alive after closing.
private final class WeakMessageHandler: NSObject, WKScriptMessageHandler {
    private weak var target: WKScriptMessageHandler?

    init(_ target: WKScriptMessageHandler) { self.target = target }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        target?.userContentController(controller, didReceive: message)
    }
}

// MARK: - Music

/// Plays the bundled soundtrack, and crossfades to a section's song using Apple's official 30-second preview.
/// iOS ignores volume on web audio, so this lives on the native side.
@MainActor
final class YearOutGameMusic {
    struct NowPlaying: Equatable {
        let title: String
        let artist: String
    }

    private struct Preview {
        let url: URL
        let now: NowPlaying
    }

    private struct Lookup: Decodable {
        struct Item: Decodable {
            let previewUrl: URL?
            let trackName: String?
            let artistName: String?
        }
        let results: [Item]
    }

    var onChange: ((NowPlaying?) -> Void)?

    private let bedVolume: Float = 0.42
    private let songVolume: Float = 0.82
    private var bed: AVAudioPlayer?
    private var song: AVQueuePlayer?
    private var looper: AVPlayerLooper?
    private var songID = 0
    private var wanted = 0
    private var muted = false
    private var active = true
    private var previews: [Int: Preview] = [:]
    private var lookup: Task<Void, Never>?
    private var fades: [ObjectIdentifier: Task<Void, Never>] = [:]

    func play(trackID: Int) {
        wanted = trackID
        muted = false
        guard active else { return }
        try? AVAudioSession.sharedInstance().setCategory(.ambient)
        try? AVAudioSession.sharedInstance().setActive(true)
        lookup?.cancel()

        guard trackID != 0 else {
            endSong()
            startBed()
            onChange?(nil)
            return
        }
        if trackID == songID, let song {
            song.play()
            fade(song, to: songVolume)
            bed?.setVolume(0, fadeDuration: 0.8)
            if let preview = previews[trackID] { onChange?(preview.now) }
            return
        }
        if let preview = previews[trackID] {
            startSong(preview, id: trackID)
            return
        }
        lookup = Task { [weak self] in
            let preview = await Self.fetchPreview(id: trackID)
            guard let self, !Task.isCancelled, self.wanted == trackID, !self.muted, self.active else { return }
            guard let preview else {
                // Offline or unavailable: stay on the soundtrack.
                self.endSong()
                self.startBed()
                self.onChange?(nil)
                return
            }
            self.previews[trackID] = preview
            self.startSong(preview, id: trackID)
        }
    }

    func mute() {
        muted = true
        lookup?.cancel()
        endSong()
        bed?.setVolume(0, fadeDuration: 0.5)
        onChange?(nil)
    }

    func setActive(_ isActive: Bool) {
        guard isActive != active else { return }
        active = isActive
        if isActive {
            if !muted { play(trackID: wanted) }
        } else {
            lookup?.cancel()
            song?.pause()
            bed?.pause()
        }
    }

    func shutDown() {
        lookup?.cancel()
        fades.values.forEach { $0.cancel() }
        fades.removeAll()
        song?.pause()
        looper?.disableLooping()
        looper = nil
        song = nil
        songID = 0
        bed?.stop()
        bed = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    private func startBed() {
        if bed == nil, let asset = NSDataAsset(name: "yo_soundtrack"),
           let player = try? AVAudioPlayer(data: asset.data, fileTypeHint: AVFileType.wav.rawValue) {
            player.numberOfLoops = -1
            player.volume = 0
            player.prepareToPlay()
            bed = player
        }
        if bed?.isPlaying != true { bed?.play() }
        bed?.setVolume(bedVolume, fadeDuration: 0.9)
    }

    private func startSong(_ preview: Preview, id: Int) {
        endSong()
        let item = AVPlayerItem(url: preview.url)
        let player = AVQueuePlayer()
        player.volume = 0
        looper = AVPlayerLooper(player: player, templateItem: item)
        song = player
        songID = id
        player.play()
        fade(player, to: songVolume)
        bed?.setVolume(0, fadeDuration: 0.8)
        onChange?(preview.now)
    }

    private func endSong() {
        guard let old = song else { return }
        let oldLooper = looper
        song = nil
        looper = nil
        songID = 0
        fade(old, to: 0) {
            old.pause()
            oldLooper?.disableLooping()
        }
    }

    private func fade(_ player: AVPlayer, to target: Float, then finish: (@MainActor () -> Void)? = nil) {
        let key = ObjectIdentifier(player)
        fades[key]?.cancel()
        let start = player.volume
        fades[key] = Task { [weak self] in
            let steps = 18
            for step in 1...steps {
                try? await Task.sleep(for: .milliseconds(50))
                if Task.isCancelled { return }
                player.volume = start + (target - start) * Float(step) / Float(steps)
            }
            finish?()
            self?.fades[key] = nil
        }
    }

    private static func fetchPreview(id: Int) async -> Preview? {
        var components = URLComponents(string: "https://itunes.apple.com/lookup")
        components?.queryItems = [URLQueryItem(name: "id", value: String(id)), URLQueryItem(name: "country", value: "in")]
        guard let url = components?.url,
              let (data, _) = try? await URLSession.shared.data(from: url),
              let item = (try? JSONDecoder().decode(Lookup.self, from: data))?.results.first,
              let preview = item.previewUrl, preview.scheme == "https" else { return nil }
        return Preview(url: preview, now: NowPlaying(title: shortTitle(item.trackName ?? ""), artist: item.artistName ?? ""))
    }

    /// "Waka Waka (This Time for Africa) [Official…]" reads as "Waka Waka".
    private static func shortTitle(_ title: String) -> String {
        let end = title.firstIndex { $0 == "(" || $0 == "[" } ?? title.endIndex
        return title[..<end].trimmingCharacters(in: .whitespaces)
    }
}

// MARK: - Data for the page

private enum YearOutGamePayload {
    private struct Year: Encodable {
        let name, year, link: String
    }

    static var script: String {
        let year = Year(name: YearOutData.name, year: YearOutData.year, link: YearOutData.link)
        let json = (try? JSONEncoder().encode(year)).flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
        return "window.__YEAR_OUT__ = \(json);" + YearOutGameDebug.script
    }
}

// MARK: - Sharing

private struct YearOutGameShare: Identifiable {
    let id = UUID()
    let image: UIImage
    let caption: String
}

private struct YearOutGameShareSheet: UIViewControllerRepresentable {
    let item: YearOutGameShare

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [YearOutGameImageSource(image: item.image), item.caption], applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

/// Puts the poster itself, with a title, at the top of the share sheet.
private final class YearOutGameImageSource: NSObject, UIActivityItemSource {
    private let image: UIImage

    init(image: UIImage) { self.image = image }

    func activityViewControllerPlaceholderItem(_ controller: UIActivityViewController) -> Any { image }

    func activityViewController(_ controller: UIActivityViewController,
                                itemForActivityType activityType: UIActivity.ActivityType?) -> Any? { image }

    func activityViewControllerLinkMetadata(_ controller: UIActivityViewController) -> LPLinkMetadata? {
        let metadata = LPLinkMetadata()
        metadata.title = "My \(YearOutData.year) on District"
        metadata.imageProvider = NSItemProvider(object: image)
        metadata.iconProvider = NSItemProvider(object: image)
        return metadata
    }
}

// MARK: - Debug launch arguments

/// Debug builds accept `-openYearOutGame`, plus `-yearOutPage <0…11>` to open on one card of the journey (11 is the look back).
/// `-openYearOut` still opens the story itself.
enum YearOutGameDebug {
    @MainActor private static var launchHandled = false

    @MainActor static func wantedAtLaunch() -> Bool {
        #if DEBUG
        guard !launchHandled, ProcessInfo.processInfo.arguments.contains("-openYearOutGame") else { return false }
        launchHandled = true
        return true
        #else
        return false
        #endif
    }

    static var startsInStory: Bool {
        #if DEBUG
        return ProcessInfo.processInfo.arguments.contains("-openYearOut")
        #else
        return false
        #endif
    }

    fileprivate static var script: String {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        guard let index = args.firstIndex(of: "-yearOutPage"), index + 1 < args.count, let page = Int(args[index + 1]) else { return "" }
        return "window.__YEAR_OUT_DEBUG__ = { page: \(page) };"
        #else
        return ""
        #endif
    }
}

*/
