import SwiftUI
import WebKit

/// Keep keyboard text distinct from a dictionary display label (e.g. "Spell A").
struct StudioSelection {
    var is3D: Bool
    var language: SignLanguage
    var l: Interface
    var text: String
    var exactSign: String
    var outingSense: String
    var spelling: Bool
    var speed: Double
    var tone: Int
    var autoplay: Bool
    var camera: Viewpoint

    @MainActor init(is3D: Bool, app: Session) {
        self.is3D=is3D
        language=app.language
        l=app.l
        let entry=app.active.entry
        exactSign=entry?.signID ?? ""
        outingSense=app.active.outingSense ?? ""
        let kind=entry?.coverage(app.language)
        spelling=kind == .letter
        if kind == .digit, let number=entry?.aliases.first {
            text=number
        } else if kind == .letter, let name=entry?.zh {
            text=name
        } else {
            text=app.active.source(l)
        }
        autoplay=app.profile.autoplay
        speed=is3D ? app.profile.speed : max(0.5,app.profile.speed)
        tone=app.profile.tone
        camera=app.player.info.camera
    }

    var arguments: [String:Any] {
        ["model":is3D, "english":l.isEnglish, "lang":language.rawValue, "q":text,
         "sign":exactSign, "outingSense":outingSense, "letters":spelling, "rate":speed, "tone":tone,
         "autoplay":autoplay, "camera":camera.rawValue]
    }

    static let apply = """
        const $ = key=>document.getElementById(key);
        const eng = document.documentElement.lang === 'en';
        if (eng!==english) $(model?'uiLanguage':'uiLang').click();
        if (model) {
            if (!$('error')?.hidden || document.body.classList.contains('noWebGL')) return false;
            const language=document.querySelector('[data-lang="'+lang+'"]');
            if (language?.getAttribute('aria-pressed')!=='true') language?.click();
            document.querySelectorAll('[data-tone]')[tone]?.click();
            if (sign) {
                history.replaceState(null,'','#'+sign);
                window.dispatchEvent(new HashChangeEvent('hashchange'));
            } else if (q) {
                $('phrase').value=q;
                window.signloomSense=outingSense;
                try { $('compose').requestSubmit(); }
                finally { window.signloomSense=''; }
            }
            if (['view','face','pair'].includes(camera)) $(camera)?.click();
            [...document.querySelectorAll('[data-speed]')].find(b=>Number(b.dataset.speed)===Number(rate))?.click();
        } else {
            $('target').value=lang;
            $('target').dispatchEvent(new Event('change'));
            if (q) {
                $('input').value=q;
                $('input').dispatchEvent(new Event('input'));
                if (letters) $('modeSpell').click();
                $('generate').click();
            }
            const option=[...$('speed').options].find(o=>Number(o.value)===Number(rate));
            if (option) { $('speed').value=option.value; $('speed').dispatchEvent(new Event('change')); }
        }
        const playing = () => ['Pause','暂停'].includes($('play').getAttribute('aria-label'));
        if (!autoplay && playing()) $('play').click();
        return true;
        """
}

struct StudioSheet: View {
    let is3D: Bool
    @Environment(Session.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var outgoing: URL?
    @State private var status=PlayerStatus.loading
    @State private var revision=0
    @State private var useFallback=false
    var body: some View {
        let l=app.l
        let three=is3D && !useFallback
        NavigationStack {
            ZStack {
                if status != .failed {
                    StudioWeb(selection:StudioSelection(is3D:three,app:app),outgoing:$outgoing,status:$status)
                        .id(revision).opacity(status == .ready ? 1 : 0)
                }
                if status == .loading {
                    ProgressView(l("正在打开离线工作室…","Opening the offline studio…"))
                } else if status == .failed {
                    VStack(spacing:14) {
                        Image(systemName:"arrow.clockwise.circle").font(.largeTitle)
                        Text(l("工作室暂时不可用","Studio unavailable")).font(.headline)
                        Button(l("再试一次","Try again")) { revision+=1;status = .loading }
                            .buttonStyle(SolidButton(compact:true))
                        if three {
                            Button(l("改用 2D 工作室","Use 2D studio")) { useFallback=true;revision+=1;status = .loading }
                                .frame(minHeight:44)
                        }
                    }.padding()
                }
            }
            .task(id:revision) {
                do { try await Task.sleep(for:.seconds(22)) } catch { return }
                if status == .loading { status = .failed }
            }
            .navigationTitle(three ? l("3D 双手工作室","3D studio"):l("2D 工作室","2D studio"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement:.confirmationAction) { Button(l("完成","Done")) { dismiss() }.accessibilityIdentifier("studioDone") }
            }
            .confirmationDialog(l("用浏览器打开外部资料？","Open reference in the browser?"),isPresented: Binding(get:{outgoing != nil},set:{ if !$0 {outgoing=nil} }),titleVisibility:.visible) {
                if let url=outgoing { Link(url.host ?? "Open",destination:url) }
            }
        }
    }
}

struct StudioWeb: UIViewRepresentable {
    var selection: StudioSelection
    @Binding var outgoing: URL?
    @Binding var status: PlayerStatus

    func makeCoordinator() -> Coordinator { Coordinator(self) }
    func makeUIView(context: Context) -> WKWebView {
        buildView(using:context.coordinator)
    }
    @MainActor func buildView(using coordinator:Coordinator) -> WKWebView {
        let config=Player.configuration()
        if selection.is3D, let search=Player.lessonSearch {
            config.userContentController.addUserScript(.init(source:search,injectionTime:.atDocumentEnd,forMainFrameOnly:true))
        }
        let web=WKWebView(frame:.zero,configuration:config)
        web.navigationDelegate=coordinator
        if let file=coordinator.page {
            if selection.is3D, let page=PracticePage.lesson() {
                web.load(page,mimeType:"text/html",characterEncodingName:"utf-8",baseURL:file)
            } else {
                web.loadFileURL(file,allowingReadAccessTo:file.deletingLastPathComponent())
            }
        } else { Task { @MainActor in status = .failed } }
        return web
    }
    func updateUIView(_ view: WKWebView, context: Context) {}
    static func dismantleUIView(_ uiView: WKWebView, coordinator: Coordinator) {
        uiView.navigationDelegate=nil
        uiView.stopLoading()
    }
    @MainActor final class Coordinator: NSObject, WKNavigationDelegate {
        let parent: StudioWeb
        var page: URL? { Player.resource(parent.selection.is3D ? "Signloom-Hands":"Signloom",ext:"html") }
        init(_ parent: StudioWeb) { self.parent=parent }
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            webView.callAsyncJavaScript(StudioSelection.apply,arguments:parent.selection.arguments,in:nil,in:.page) { [weak self] result in
                guard let self else { return }
                if case let .success(ok)=result, ok as? Bool == true { parent.status = .ready }
                else { parent.status = .failed }
            }
        }
        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { parent.status = .failed }
        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error:Error) { parent.status = .failed }
        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error:Error) { parent.status = .failed }

        func webView(_ webView: WKWebView,decidePolicyFor action: WKNavigationAction,decisionHandler:@escaping (WKNavigationActionPolicy)->Void) {
            if let url=action.request.url {
                if EnginePage.matches(url, resource:page) {
                    decisionHandler(.allow)
                    return
                }
                if action.navigationType == .linkActivated && ["https","http"].contains(url.scheme) {
                    parent.outgoing=url
                }
            }
            decisionHandler(.cancel)
        }
    }
}
