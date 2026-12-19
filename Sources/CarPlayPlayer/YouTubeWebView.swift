import SwiftUI
import WebKit

/// YouTube IFrame Player API 嵌在 WKWebView。
/// 只用官方嵌入播放，不下載、不抽取音訊、不繞過 YouTube。
struct YouTubeWebView: UIViewRepresentable {
    @ObservedObject var viewModel: PlayerViewModel

    func makeCoordinator() -> Coordinator {
        Coordinator(viewModel: viewModel)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.userContentController.add(context.coordinator, name: "playerState")

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.scrollView.isScrollEnabled = false
        viewModel.webView = webView
        webView.loadHTMLString(Self.html, baseURL: URL(string: "https://www.youtube.com"))
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKScriptMessageHandler {
        private let viewModel: PlayerViewModel

        init(viewModel: PlayerViewModel) {
            self.viewModel = viewModel
        }

        func userContentController(
            _ userContentController: WKUserContentController,
            didReceive message: WKScriptMessage
        ) {
            guard let body = message.body as? [String: Any],
                  let type = body["type"] as? String else { return }
            Task { @MainActor in
                switch type {
                case "ready":
                    viewModel.handlePlayerReady()
                case "state":
                    if let state = body["state"] as? Int {
                        viewModel.handlePlayerState(state)
                    }
                default:
                    break
                }
            }
        }
    }

    private static let html = """
    <!doctype html>
    <html>
    <head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <style>
      html, body { margin: 0; padding: 0; background: #000; height: 100%; }
      #player { width: 100%; height: 100%; }
    </style>
    </head>
    <body>
    <div id="player"></div>
    <script src="https://www.youtube.com/iframe_api"></script>
    <script>
      var player;
      function post(msg) {
        window.webkit.messageHandlers.playerState.postMessage(msg);
      }
      function onYouTubeIframeAPIReady() {
        player = new YT.Player('player', {
          width: '100%',
          height: '100%',
          playerVars: { playsinline: 1, rel: 0, controls: 1 },
          events: {
            onReady: function() { post({type: 'ready'}); },
            onStateChange: function(e) { post({type: 'state', state: e.data}); }
          }
        });
      }
    </script>
    </body>
    </html>
    """
}
