import SwiftUI
import WebKit

public struct BrowserView: View {
    @Environment(\.khsColors) private var colors
    @Binding public var isFullscreen: Bool

    @StateObject private var model = BrowserWebModel()
    @State private var addressText: String = BrowserUrlPolicy.youtube
    @State private var showClearConfirm: Bool = false
    @State private var statusBanner: String?

    public init(isFullscreen: Binding<Bool>) {
        _isFullscreen = isFullscreen
    }

    public var body: some View {
        ZStack {
            VStack(spacing: 10) {
                if !isFullscreen {
                    addressBar
                    toolbarPills
                }

                if let statusBanner, !isFullscreen {
                    KhsStatusBanner(statusBanner, tone: .sky)
                        .padding(.horizontal, 16)
                }

                ZStack(alignment: .topTrailing) {
                    WebViewRepresentable(webView: model.webView)
                        .clipShape(RoundedRectangle(cornerRadius: isFullscreen ? 0 : KhsRadius.card, style: .continuous))
                        .overlay {
                            if !isFullscreen {
                                RoundedRectangle(cornerRadius: KhsRadius.card, style: .continuous)
                                    .stroke(colors.border, lineWidth: 1)
                            }
                        }

                    if isFullscreen {
                        HStack(spacing: 10) {
                            Button {
                                skipForward15()
                            } label: {
                                Text("+15s ⏩")
                                    .font(KhsFont.labelLarge)
                                    .foregroundStyle(colors.limeInk)
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 10)
                                    .background(colors.lime, in: Capsule())
                            }
                            .buttonStyle(.plain)

                            Button {
                                isFullscreen = false
                            } label: {
                                Text("Exit fullscreen")
                                    .font(KhsFont.labelMedium)
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 10)
                                    .background(Color.black.opacity(0.74), in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(16)
                    }
                }
                .padding(.horizontal, isFullscreen ? 0 : 16)
                .padding(.bottom, isFullscreen ? 0 : 8)
            }
        }
        .onAppear {
            if !model.hasLoadedInitial {
                model.open(BrowserUrlPolicy.youtube)
            }
            addressText = model.currentURL
        }
        .onChange(of: model.currentURL) { _, newURL in
            if !newURL.isEmpty {
                addressText = newURL
            }
        }
        .alert("Clear browsing data?", isPresented: $showClearConfirm) {
            Button("Cancel", role: .cancel) {}
            Button("Clear", role: .destructive) {
                model.clearBrowsingData {
                    statusBanner = "Cookies, cache, and YouTube login cleared"
                }
            }
        } message: {
            Text("This removes cookies, cache, and stored logins in WKWebsiteDataStore.")
        }
    }

    private var addressBar: some View {
        HStack(spacing: 8) {
            TextField("Website or search", text: $addressText)
                .font(KhsFont.bodyMedium)
                .foregroundStyle(colors.ink)
                .keyboardType(.URL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.go)
                .onSubmit { openAddress() }
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .background(colors.surface, in: RoundedRectangle(cornerRadius: KhsRadius.md, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: KhsRadius.md, style: .continuous)
                        .stroke(colors.border, lineWidth: 1)
                )

            Button {
                openAddress()
            } label: {
                Text("Go")
                    .font(KhsFont.labelLarge)
                    .foregroundStyle(colors.limeInk)
                    .padding(.horizontal, 18)
                    .frame(height: 44)
                    .background(colors.lime, in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.top, 4)
    }

    private var toolbarPills: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Button {
                    skipForward15()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "goforward.15")
                            .font(.system(size: 13, weight: .bold))
                        Text("+15s")
                            .font(KhsFont.labelLarge)
                    }
                    .foregroundStyle(colors.limeInk)
                    .padding(.horizontal, 14)
                    .frame(height: 38)
                    .background(colors.lime, in: Capsule())
                }
                .buttonStyle(.plain)

                navPill("Back", icon: "chevron.left", enabled: model.canGoBack) { model.goBack() }
                navPill("Next", icon: "chevron.right", enabled: model.canGoForward) { model.goForward() }
                navPill("Reload", icon: "arrow.clockwise") { model.reload() }
                navPill(model.desktopMode ? "Mobile" : "Desktop", icon: "desktopcomputer") {
                    model.toggleDesktopMode()
                }
                navPill("YouTube", icon: "play.rectangle") {
                    model.open(BrowserUrlPolicy.youtube)
                }
                navPill("Sign in", icon: "person.crop.circle") {
                    model.open(BrowserUrlPolicy.youtubeSignIn)
                }
                navPill("Fullscreen", icon: "arrow.up.left.and.arrow.down.right") {
                    isFullscreen = true
                }
                navPill("Help", icon: "questionmark.circle") {
                    model.loadOfflineHelp()
                }
                navPill("Clear Data", icon: "trash") {
                    showClearConfirm = true
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private func navPill(_ title: String, icon: String, enabled: Bool = true, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .semibold))
                Text(title)
                    .font(KhsFont.labelMedium)
            }
            .foregroundStyle(enabled ? colors.ink : colors.muted)
            .padding(.horizontal, 12)
            .frame(height: 38)
            .background(colors.surface, in: Capsule())
            .overlay(Capsule().stroke(colors.border, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }

    private func openAddress() {
        do {
            let normalized = try BrowserUrlPolicy.normalize(addressText)
            statusBanner = nil
            model.open(normalized)
        } catch {
            statusBanner = error.localizedDescription
        }
    }

    private func skipForward15() {
        model.seekMedia(seconds: 15) { found in
            if !found {
                statusBanner = "No active HTML5 video found on this page yet"
            } else {
                statusBanner = nil
            }
        }
    }
}

@MainActor
private final class BrowserWebModel: NSObject, ObservableObject, WKNavigationDelegate {
    @Published var currentURL: String = BrowserUrlPolicy.youtube
    @Published var canGoBack: Bool = false
    @Published var canGoForward: Bool = false
    @Published var desktopMode: Bool = false
    @Published var hasLoadedInitial: Bool = false

    let webView: WKWebView
    private var offlineHelpDir: URL?

    override init() {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.allowsInlineMediaPlayback = true
        config.allowsPictureInPictureMediaPlayback = true
        config.allowsAirPlayForMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        self.webView = WKWebView(frame: .zero, configuration: config)
        super.init()
        webView.navigationDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        applyUserAgent()
    }

    func open(_ rawUrl: String) {
        guard let normalized = try? BrowserUrlPolicy.normalize(rawUrl),
              let url = URL(string: normalized) else { return }
        hasLoadedInitial = true
        currentURL = normalized
        webView.load(URLRequest(url: url))
    }

    func goBack() { webView.goBack() }
    func goForward() { webView.goForward() }
    func reload() { webView.reload() }

    func toggleDesktopMode() {
        desktopMode.toggle()
        applyUserAgent()
        webView.reload()
    }

    private func applyUserAgent() {
        if desktopMode {
            webView.customUserAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 14_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Safari/605.1.15"
        } else {
            webView.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Mobile/15E148 Safari/604.1"
        }
    }

    func seekMedia(seconds: Double, completion: @escaping (Bool) -> Void) {
        let js = """
        (function(delta){
          function findVideos(root){
            var list=[];
            try{
              root.querySelectorAll('video,audio').forEach(function(el){list.push(el);});
              root.querySelectorAll('*').forEach(function(el){
                if(el.shadowRoot){list=list.concat(findVideos(el.shadowRoot));}
              });
            }catch(e){}
            return list;
          }
          var vids=findVideos(document);
          var v=vids.find(function(x){return !x.paused&&x.readyState>0;})
            ||vids.find(function(x){return x.readyState>0&&x.duration>0;})
            ||vids[0];
          if(!v)return false;
          var cur=Number(v.currentTime)||0;
          var dur=isFinite(v.duration)&&v.duration>0?v.duration:(cur+Math.max(delta,0));
          v.currentTime=Math.max(0,Math.min(dur,cur+delta));
          return true;
        })(\(seconds))
        """
        webView.evaluateJavaScript(js) { result, _ in
            completion((result as? Bool) == true)
        }
    }

    func loadOfflineHelp() {
        let fm = FileManager.default
        let dir = fm.temporaryDirectory.appendingPathComponent("carscreen-offline-help", isDirectory: true)
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)

        let files: [(String, String, String)] = [
            ("browser-help", "html", "Web"),
            ("browser-about", "html", "Web"),
            ("test-pattern", "mp4", "Media")
        ]
        for (name, ext, sub) in files {
            if let src = Bundle.main.url(forResource: name, withExtension: ext, subdirectory: sub)
                ?? Bundle.main.url(forResource: name, withExtension: ext) {
                let dst = dir.appendingPathComponent("\(name).\(ext)")
                if !fm.fileExists(atPath: dst.path) {
                    try? fm.copyItem(at: src, to: dst)
                }
            }
        }
        offlineHelpDir = dir
        let helpFile = dir.appendingPathComponent("browser-help.html")
        hasLoadedInitial = true
        currentURL = "Offline Browser Help"
        webView.loadFileURL(helpFile, allowingReadAccessTo: dir)
    }

    func clearBrowsingData(completion: @escaping () -> Void) {
        let store = WKWebsiteDataStore.default()
        store.fetchDataRecords(ofTypes: WKWebsiteDataStore.allWebsiteDataTypes()) { records in
            store.removeData(ofTypes: WKWebsiteDataStore.allWebsiteDataTypes(), for: records) {
                Task { @MainActor in
                    completion()
                }
            }
        }
    }

    // MARK: - WKNavigationDelegate

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        canGoBack = webView.canGoBack
        canGoForward = webView.canGoForward
        if let url = webView.url, url.scheme != "file" {
            currentURL = url.absoluteString
        }
    }

    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
    ) {
        guard let url = navigationAction.request.url else {
            decisionHandler(.cancel)
            return
        }
        if url.isFileURL, let offlineHelpDir, url.path.hasPrefix(offlineHelpDir.path) {
            decisionHandler(.allow)
            return
        }
        if BrowserUrlPolicy.isWebUrl(url.absoluteString) {
            decisionHandler(.allow)
            return
        }
        decisionHandler(.cancel)
    }
}

private struct WebViewRepresentable: UIViewRepresentable {
    let webView: WKWebView
    func makeUIView(context: Context) -> WKWebView { webView }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
