import AppKit
import WebKit
import SwiftUI

/// Shows the child's screen (left, ~70% width) and camera (right, ~30%) side-by-side.
/// Uses WKWebView which natively renders MJPEG via <img> tags (no extra decoding needed).
class ViewerWindowController: NSWindowController, WKNavigationDelegate {
    let childName: String
    let host: String
    let port: Int
    private var webView: WKWebView?
    private var reconnectTimer: Timer?

    init(childName: String, host: String, port: Int) {
        self.childName = childName
        self.host      = host
        self.port      = port

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1100, height: 660),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "KidGuard — \(childName)"
        window.minSize = NSSize(width: 640, height: 400)
        super.init(window: window)

        buildWebView()
        window.center()
    }

    required init?(coder: NSCoder) { fatalError() }

    // MARK: - WebView setup

    private func buildWebView() {
        let cfg = WKWebViewConfiguration()
        cfg.preferences.setValue(true, forKey: "allowFileAccessFromFileURLs")

        let wv = WKWebView(frame: .zero, configuration: cfg)
        wv.navigationDelegate = self
        wv.setValue(false, forKey: "drawsBackground")   // transparent so window bg shows
        window?.contentView = wv
        webView = wv
        loadPage()
    }

    private func loadPage() {
        let html = viewerHTML(host: host, port: port, name: childName)
        // Base URL of nil is fine — all resources are inline or http://
        webView?.loadHTMLString(html, baseURL: nil)
    }

    // MARK: - WKNavigationDelegate

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        scheduleReconnect()
    }

    // MARK: - Reconnect

    private func scheduleReconnect() {
        reconnectTimer?.invalidate()
        reconnectTimer = Timer.scheduledTimer(withTimeInterval: 5, repeats: false) { [weak self] _ in
            self?.loadPage()
        }
    }

    deinit {
        reconnectTimer?.invalidate()
    }
}

// MARK: - HTML template

private func viewerHTML(host: String, port: Int, name: String) -> String {
    let base = "http://\(host):\(port)"
    return """
    <!DOCTYPE html>
    <html>
    <head>
    <meta charset="utf-8">
    <style>
      * { box-sizing: border-box; margin: 0; padding: 0; }
      html, body { width: 100%; height: 100%; background: #0d0d0d; font-family: -apple-system, sans-serif; }

      /* Header bar */
      #bar {
        display: flex; align-items: center; gap: 10px;
        height: 40px; padding: 0 16px;
        background: linear-gradient(90deg, #1a1a2e, #16213e);
        border-bottom: 1px solid #ffffff18;
      }
      #bar .dot { width: 10px; height: 10px; border-radius: 50%; background: #2ecc71; box-shadow: 0 0 6px #2ecc71; }
      #bar .label { color: #ecf0f1; font-size: 13px; font-weight: 600; letter-spacing: 0.3px; }
      #bar .sub   { color: #7f8c8d; font-size: 12px; }

      /* Streams */
      #streams {
        display: flex; width: 100%; height: calc(100% - 40px);
        gap: 4px; padding: 4px; background: #111;
      }
      .panel { flex: 1; background: #000; border-radius: 6px; overflow: hidden; position: relative; }
      .panel img { width: 100%; height: 100%; object-fit: contain; }
      .panel .tag {
        position: absolute; top: 8px; left: 8px;
        background: #00000088; color: #ecf0f1;
        font-size: 11px; font-weight: 600;
        padding: 2px 8px; border-radius: 4px; backdrop-filter: blur(4px);
      }
      .screen-panel { flex: 3; }
      .camera-panel { flex: 1; }

      /* Offline overlay */
      .offline {
        position: absolute; inset: 0;
        display: flex; flex-direction: column; align-items: center; justify-content: center;
        background: #000000cc; color: #ecf0f1;
        font-size: 14px; gap: 8px; display: none;
      }
      .offline svg { opacity: 0.4; }
    </style>
    </head>
    <body>
    <div id="bar">
      <div class="dot" id="dot"></div>
      <span class="label">KidGuard</span>
      <span class="sub">— \(name)</span>
    </div>
    <div id="streams">
      <div class="panel screen-panel">
        <span class="tag">📺 Screen</span>
        <img id="screenImg" src="\(base)/screen" onerror="imgError(this)" onload="imgOk(this)">
        <div class="offline" id="screenOff">
          <svg width="36" height="36" viewBox="0 0 24 24" fill="white">
            <path d="M1 1l22 22M9.5 4h5L17 6h3a2 2 0 012 2v9M5 4H3a2 2 0 00-2 2v10a2 2 0 002 2h14M1 20l2-2"/>
          </svg>
          Waiting for screen…
        </div>
      </div>
      <div class="panel camera-panel">
        <span class="tag">📷 Camera</span>
        <img id="cameraImg" src="\(base)/camera" onerror="imgError(this)" onload="imgOk(this)">
        <div class="offline" id="cameraOff">
          <svg width="36" height="36" viewBox="0 0 24 24" fill="white">
            <path d="M23 7l-7 5 7 5V7zM1 5h15a2 2 0 012 2v10a2 2 0 01-2 2H1a2 2 0 01-1-2V7a2 2 0 011-2z"/>
          </svg>
          Waiting for camera…
        </div>
      </div>
    </div>

    <script>
    function imgError(img) {
      var id = img.id === 'screenImg' ? 'screenOff' : 'cameraOff';
      document.getElementById(id).style.display = 'flex';
      document.getElementById('dot').style.background = '#e74c3c';
      document.getElementById('dot').style.boxShadow = '0 0 6px #e74c3c';
      // retry after 3 s
      setTimeout(function() { img.src = img.src.split('?')[0] + '?t=' + Date.now(); }, 3000);
    }
    function imgOk(img) {
      var id = img.id === 'screenImg' ? 'screenOff' : 'cameraOff';
      document.getElementById(id).style.display = 'none';
      document.getElementById('dot').style.background = '#2ecc71';
      document.getElementById('dot').style.boxShadow = '0 0 6px #2ecc71';
    }
    </script>
    </body>
    </html>
    """
}
