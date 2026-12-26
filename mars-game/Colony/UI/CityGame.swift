#if os(iOS)
import SwiftUI
import WebKit

/// City mode uses the same offline map and rules as the browser edition.
/// Each site has a separate save, independent of the original landing campaign.
struct CityGame: UIViewRepresentable {
    let site: String
    let close: () -> Void

    final class Coordinator: NSObject, WKScriptMessageHandler {
        let key: String
        let close: () -> Void

        init(site: String, close: @escaping () -> Void) {
            let profile = ProcessInfo.processInfo.environment["COLONY_TEST_ID"] ?? "player"
            self.key = "city.v1.\(profile).\(site)"
            self.close = close
        }

        func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
            guard message.frameInfo.isMainFrame, message.frameInfo.request.url?.isFileURL == true,
                  let body = message.body as? String else { return }
            if message.name == "saveCity" {
                UserDefaults.standard.set(body, forKey: key)
            } else if message.name == "closeCity" && body == "close" {
                close()
            }
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(site: site, close: close) }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        let controller = configuration.userContentController
        let coordinator = context.coordinator
        controller.add(coordinator, name: "saveCity")
        controller.add(coordinator, name: "closeCity")
        let state = ["colonySite": site, "citySave": UserDefaults.standard.string(forKey: coordinator.key) ?? ""]
        if let data = try? JSONEncoder().encode(state) {
            let script = "Object.assign(window, \(String(decoding: data, as: UTF8.self)))"
            controller.addUserScript(WKUserScript(source: script, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        }
        let view = WKWebView(frame: .zero, configuration: configuration)
        view.scrollView.isScrollEnabled = false
        view.scrollView.contentInsetAdjustmentBehavior = .never
        view.isOpaque = false
        if let url = Bundle.main.url(forResource: "City", withExtension: "html") {
            view.loadFileURL(url, allowingReadAccessTo: url)
        }
        return view
    }

    func updateUIView(_ view: WKWebView, context: Context) {}

    static func dismantleUIView(_ view: WKWebView, coordinator: Coordinator) {
        view.configuration.userContentController.removeAllScriptMessageHandlers()
    }
}
#endif
