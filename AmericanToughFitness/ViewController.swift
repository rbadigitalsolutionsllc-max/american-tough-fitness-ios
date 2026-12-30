import UIKit
import WebKit
import AVFoundation

private let kSiteHost = "american-tough-fitness.onrender.com"
private let kSiteURL = URL(string: "https://american-tough-fitness.onrender.com/")!

/// One bottom tab of the app. `rootPage` is the site page the tab
/// opens; `pages` lists every site page that belongs to the tab, so
/// the tab stays highlighted while the member moves around inside
/// that section (the Fitness tab owns all the fitness sub-pages).
private struct GymTab {
    let title: String
    let symbol: String
    let rootPage: String
    let pages: [String]
}

private let kTabs: [GymTab] = [
    GymTab(title: "Home", symbol: "house.fill", rootPage: "home",
           pages: ["home"]),
    GymTab(title: "Memberships", symbol: "creditcard.fill", rootPage: "memberships",
           pages: ["memberships"]),
    GymTab(title: "Calendar", symbol: "calendar", rootPage: "calendar",
           pages: ["calendar"]),
    GymTab(title: "Shop", symbol: "bag.fill", rootPage: "shop",
           pages: ["shop"]),
    GymTab(title: "Fitness", symbol: "flame.fill", rootPage: "fitness",
           pages: ["fitness", "tracker", "timer", "nutrition", "measurements",
                   "programs", "buildprogram", "workoutplans"]),
    GymTab(title: "Account", symbol: "person.crop.circle.fill", rootPage: "account",
           pages: ["account", "admin", "more", "mydata", "request", "suggestions", "tools"]),
]

/// A tab's placeholder screen. All tabs share ONE web view (owned by
/// the tab bar controller), which moves to whichever tab is on
/// screen — so the member's sign-in, scroll position and place in
/// the app survive tab switches, exactly like using the site's own
/// navigation.
final class WebTabViewController: UIViewController {
    weak var host: GymTabBarController?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        host?.attachWebView(to: self)
    }
}

/// American Tough Fitness for iOS: a native tab bar over the live
/// gym site. One shared WKWebView shows the site; tapping a tab asks
/// the site to switch to that section (window.__gymGo), and the site
/// mirrors its current page into the URL hash so the highlighted tab
/// follows in-app navigation too.
final class GymTabBarController: UITabBarController, WKNavigationDelegate, WKUIDelegate, UITabBarControllerDelegate {

    private(set) var webView: WKWebView!
    private var urlObservation: NSKeyValueObservation?
    private var introPlayer: AVPlayer?
    private var introLayer: AVPlayerLayer?
    private var introEndObserver: NSObjectProtocol?
    private var introTap: UITapGestureRecognizer?
    private var retryView: UIView?

    override func viewDidLoad() {
        super.viewDidLoad()
        delegate = self
        view.backgroundColor = .black

        // Dark tab bar with the gym's cyan accent for the active tab.
        let cyan = UIColor(red: 0.13, green: 0.83, blue: 0.93, alpha: 1)
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = .black
        for layout in [appearance.stackedLayoutAppearance,
                       appearance.inlineLayoutAppearance,
                       appearance.compactInlineLayoutAppearance] {
            layout.selected.iconColor = cyan
            layout.selected.titleTextAttributes = [.foregroundColor: cyan]
            layout.normal.iconColor = .gray
            layout.normal.titleTextAttributes = [.foregroundColor: UIColor.gray]
        }
        tabBar.standardAppearance = appearance
        tabBar.scrollEdgeAppearance = appearance

        // The one shared web view.
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.websiteDataStore = .default()
        let wv = WKWebView(frame: .zero, configuration: config)
        wv.navigationDelegate = self
        wv.uiDelegate = self
        wv.allowsBackForwardNavigationGestures = true
        wv.scrollView.bounces = false
        wv.isOpaque = false
        wv.backgroundColor = .black
        wv.translatesAutoresizingMaskIntoConstraints = false
        webView = wv

        var controllers: [UIViewController] = []
        for (i, tab) in kTabs.enumerated() {
            let vc = WebTabViewController()
            vc.host = self
            vc.tabBarItem = UITabBarItem(title: tab.title,
                                         image: UIImage(systemName: tab.symbol),
                                         tag: i)
            controllers.append(vc)
        }
        viewControllers = controllers

        // Keep the highlighted tab in step when the member navigates
        // inside the page (the site mirrors its page into the hash).
        urlObservation = wv.observe(\.url, options: [.new]) { [weak self] _, _ in
            self?.syncTabToCurrentPage()
        }

        wv.load(URLRequest(url: kSiteURL))
        playIntro()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        introLayer?.frame = view.bounds
    }

    /// Moves the shared web view into the tab that's now on screen.
    func attachWebView(to vc: UIViewController) {
        webView.removeFromSuperview()
        vc.view.addSubview(webView)
        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: vc.view.topAnchor),
            webView.bottomAnchor.constraint(equalTo: vc.view.bottomAnchor),
            webView.leadingAnchor.constraint(equalTo: vc.view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: vc.view.trailingAnchor),
        ])
    }

    // MARK: - Tab taps and highlight sync

    func tabBarController(_ tabBarController: UITabBarController,
                          didSelect viewController: UIViewController) {
        // didSelect fires for real taps only (programmatic selection
        // from the hash sync below doesn't call it), so a tap here
        // always means "take me to that section".
        let tab = kTabs[viewController.tabBarItem.tag]
        webView.evaluateJavaScript("window.__gymGo && window.__gymGo('\(tab.rootPage)')",
                                   completionHandler: nil)
    }

    private func syncTabToCurrentPage() {
        guard let frag = webView.url?.fragment, !frag.isEmpty else { return }
        if let idx = kTabs.firstIndex(where: { $0.pages.contains(frag) }),
           idx != selectedIndex {
            selectedIndex = idx
        }
    }

    // MARK: - Load-screen video
    //
    // Plays once when the app is opened from scratch (cold start),
    // with its own sound, like the Android app. This controller is
    // created once per launch, so coming back to the app while it is
    // still open never replays it — guest or signed in.
    private func playIntro() {
        guard let url = Bundle.main.url(forResource: "intro", withExtension: "mp4") else { return }
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
        try? AVAudioSession.sharedInstance().setActive(true)

        let player = AVPlayer(url: url)
        let layer = AVPlayerLayer(player: player)
        layer.videoGravity = .resizeAspectFill
        layer.frame = view.bounds
        view.layer.addSublayer(layer)
        introPlayer = player
        introLayer = layer

        let tap = UITapGestureRecognizer(target: self, action: #selector(skipIntro))
        view.addGestureRecognizer(tap)
        introTap = tap

        introEndObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: player.currentItem, queue: .main
        ) { [weak self] _ in self?.endIntro() }
        player.play()
    }

    @objc private func skipIntro() { endIntro() }

    private func endIntro() {
        guard let layer = introLayer else { return }
        introPlayer?.pause()
        CATransaction.begin()
        CATransaction.setAnimationDuration(0.35)
        layer.opacity = 0
        CATransaction.setCompletionBlock { [weak self] in
            self?.introLayer?.removeFromSuperlayer()
            self?.introLayer = nil
            self?.introPlayer = nil
        }
        CATransaction.commit()
        if let obs = introEndObserver {
            NotificationCenter.default.removeObserver(obs)
            introEndObserver = nil
        }
        if let tap = introTap {
            view.removeGestureRecognizer(tap)
            introTap = nil
        }
    }

    // MARK: - Native link handling
    //
    // Phone numbers open the dialer, email opens Mail, texts open
    // Messages, and any link to a different website (the privacy
    // policy, social pages) opens in Safari — the member is never
    // trapped inside the app on somebody else's site. Links within
    // the gym site itself stay in the app.
    func webView(_ webView: WKWebView,
                 decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = navigationAction.request.url else {
            decisionHandler(.allow)
            return
        }
        let scheme = url.scheme?.lowercased() ?? ""
        if ["tel", "mailto", "sms"].contains(scheme) {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
            decisionHandler(.cancel)
            return
        }
        if scheme == "http" || scheme == "https" {
            if let host = url.host, host != kSiteHost {
                UIApplication.shared.open(url, options: [:], completionHandler: nil)
                decisionHandler(.cancel)
                return
            }
            if navigationAction.targetFrame == nil {
                // A "new window" link to our own site: just go there
                // in the same view.
                webView.load(navigationAction.request)
                decisionHandler(.cancel)
                return
            }
            decisionHandler(.allow)
            return
        }
        // Anything else (maps:, app links, …): hand it to iOS.
        if UIApplication.shared.canOpenURL(url) {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
        }
        decisionHandler(.cancel)
    }

    // MARK: - Camera for the barcode scanner
    //
    // The nutrition page's scanner uses getUserMedia inside the page.
    // Grant capture for the gym site's own origin only.
    @available(iOS 15.0, *)
    func webView(_ webView: WKWebView,
                 requestMediaCapturePermissionFor origin: WKSecurityOrigin,
                 initiatedByFrame frame: WKFrameInfo,
                 type: WKMediaCaptureType,
                 decisionHandler: @escaping (WKPermissionDecision) -> Void) {
        decisionHandler(origin.host == kSiteHost ? .grant : .deny)
    }

    // MARK: - Load failures: a plain retry screen, like Android

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        showRetry()
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        showRetry()
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        retryView?.removeFromSuperview()
        retryView = nil
    }

    private func showRetry() {
        if retryView != nil { return }
        let box = UIView()
        box.backgroundColor = .black
        box.translatesAutoresizingMaskIntoConstraints = false

        let label = UILabel()
        label.text = "Couldn't load American Tough Fitness.\nCheck your connection and try again."
        label.textColor = .white
        label.font = .systemFont(ofSize: 16, weight: .semibold)
        label.textAlignment = .center
        label.numberOfLines = 0
        label.translatesAutoresizingMaskIntoConstraints = false

        let button = UIButton(type: .system)
        button.setTitle("Retry", for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 17, weight: .bold)
        button.setTitleColor(UIColor(red: 0.02, green: 0.13, blue: 0.17, alpha: 1),
                             for: .normal)
        button.backgroundColor = UIColor(red: 0.13, green: 0.83, blue: 0.93, alpha: 1)
        button.layer.cornerRadius = 12
        button.translatesAutoresizingMaskIntoConstraints = false
        button.addTarget(self, action: #selector(retryLoad), for: .touchUpInside)

        box.addSubview(label)
        box.addSubview(button)
        view.addSubview(box)
        NSLayoutConstraint.activate([
            box.topAnchor.constraint(equalTo: view.topAnchor),
            box.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            box.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            box.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            label.centerXAnchor.constraint(equalTo: box.centerXAnchor),
            label.centerYAnchor.constraint(equalTo: box.centerYAnchor, constant: -40),
            label.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: 32),
            label.trailingAnchor.constraint(equalTo: box.trailingAnchor, constant: -32),
            button.centerXAnchor.constraint(equalTo: box.centerXAnchor),
            button.topAnchor.constraint(equalTo: label.bottomAnchor, constant: 24),
            button.widthAnchor.constraint(equalToConstant: 160),
            button.heightAnchor.constraint(equalToConstant: 50),
        ])
        retryView = box
    }

    @objc private func retryLoad() {
        retryView?.removeFromSuperview()
        retryView = nil
        if webView.url == nil {
            webView.load(URLRequest(url: kSiteURL))
        } else {
            webView.reload()
        }
    }

    // MARK: - JavaScript panels (alert / confirm / prompt from the page)

    func webView(_ webView: WKWebView,
                 runJavaScriptAlertPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo,
                 completionHandler: @escaping () -> Void) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler() })
        present(alert, animated: true)
    }

    func webView(_ webView: WKWebView,
                 runJavaScriptConfirmPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo,
                 completionHandler: @escaping (Bool) -> Void) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in completionHandler(false) })
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler(true) })
        present(alert, animated: true)
    }

    func webView(_ webView: WKWebView,
                 runJavaScriptTextInputPanelWithPrompt prompt: String,
                 defaultText: String?,
                 initiatedByFrame frame: WKFrameInfo,
                 completionHandler: @escaping (String?) -> Void) {
        let alert = UIAlertController(title: nil, message: prompt, preferredStyle: .alert)
        alert.addTextField { $0.text = defaultText }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in completionHandler(nil) })
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in
            completionHandler(alert.textFields?.first?.text)
        })
        present(alert, animated: true)
    }
}
