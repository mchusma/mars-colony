#if os(iOS)
import SwiftUI
import WebKit

/// City mode uses the same offline map and rules as the browser edition.
/// Each site has a separate save, independent of the original landing campaign.
struct CityGame: UIViewRepresentable {
    let site: String
    let ready: () -> Void
    let close: () -> Void

    final class Coordinator: NSObject, WKScriptMessageHandler {
        let key: String
        let ready: () -> Void
        let close: () -> Void

        init(site: String, ready: @escaping () -> Void, close: @escaping () -> Void) {
            let profile = ProcessInfo.processInfo.environment["COLONY_TEST_ID"] ?? "player"
            self.key = "city.v1.\(profile).\(site)"
            self.ready = ready
            self.close = close
        }

        func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
            guard message.frameInfo.isMainFrame, message.frameInfo.request.url?.isFileURL == true,
                  let body = message.body as? String else { return }
            if message.name == "saveCity" {
                UserDefaults.standard.set(body, forKey: key)
            } else if message.name == "cityReady" && body == "ready" {
                ready()
            } else if message.name == "closeCity" && body == "close" {
                close()
            }
            #if DEBUG && targetEnvironment(simulator)
            if message.name == "traceCity" {
                let url = URL.cachesDirectory.appendingPathComponent("city-touch.log")
                let trace = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
                try? (String(trace.suffix(4096)) + String(body.prefix(180)) + "\n")
                    .write(to: url, atomically: true, encoding: .utf8)
            }
            #endif
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(site: site, ready: ready, close: close) }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        let controller = configuration.userContentController
        let coordinator = context.coordinator
        controller.add(coordinator, name: "saveCity")
        controller.add(coordinator, name: "closeCity")
        controller.add(coordinator, name: "cityReady")
        // The inline artwork loads before the map draws its first frame.
        // Keep the arrival cover until WebKit has had a chance to paint.
        let arrival = """
        (() => {
            const reveal = () => requestAnimationFrame(() => requestAnimationFrame(() =>
                window.webkit.messageHandlers.cityReady.postMessage('ready')));
            if (document.readyState === 'complete') reveal();
            else addEventListener('load', reveal, {once: true});
        })();
        """
        controller.addUserScript(WKUserScript(source: arrival, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
        let state = ["colonySite": site, "citySave": UserDefaults.standard.string(forKey: coordinator.key) ?? ""]
        if let data = try? JSONEncoder().encode(state) {
            let script = "Object.assign(window, \(String(decoding: data, as: UTF8.self)))"
            controller.addUserScript(WKUserScript(source: script, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        }
        #if DEBUG && targetEnvironment(simulator)
        if ProcessInfo.processInfo.environment["COLONY_TEST_ID"] != nil {
            // Capture the actual WebKit hit target when a simulator tap fails.
            controller.add(coordinator, name: "traceCity")
            let trace = """
            (() => {
                const log = text => window.webkit.messageHandlers.traceCity.postMessage(text);
                addEventListener('error', e => log('Error ' + e.lineno + ' ' + e.message));
                addEventListener('load', () => log('City loaded ' + innerWidth + ' × ' + innerHeight));
                for (const type of ['pointerdown','touchstart','pointerup','click']) {
                    addEventListener(type, e => {
                        const b = e.target.closest('button') || e.target;
                        const p = e.touches?.[0] || e;
                        log([type,b.id || b.dataset.tool || b.dataset.do || b.tagName,p.clientX,p.clientY].join(' '));
                    }, {capture:true,passive:true});
                }
            })();
            """
            controller.addUserScript(WKUserScript(source: trace, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        }
        #endif
        let view = WKWebView(frame: .zero, configuration: configuration)
        view.scrollView.isScrollEnabled = false
        view.scrollView.delaysContentTouches = false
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
