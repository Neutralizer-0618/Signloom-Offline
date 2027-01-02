import SwiftUI
import WebKit
import Observation

struct SignToken: Decodable, Equatable {
    let id, label: String
    let selected, spelled: Bool
}
struct WordLoop: Decodable, Equatable {
    let label: String
    let start: Int
}
struct Part: Decodable, Equatable {
    let title, note: String
    let selected: Bool
}
struct FaceHint: Decodable, Equatable {
    let kind, pose, title, note, when: String
    let active: Bool
    let first,last: Int
    var hasTiming: Bool { first >= 0 }
}
struct Playback: Decodable, Equatable {
    var fraction: Double = 0
    var elapsed: Double = 0
    var duration: Double = 0
    var playing: Bool = false
}
struct LessonPhrase: Decodable, Equatable {
    let source, zh, en, es: String
    let start, end: Int // Zero-based sign indices, excluding end.
    func meaning(_ l: Interface) -> String { l == .es ? es : l(zh,en) }
}
struct LessonGrammar: Decodable, Equatable {
    let kind: String
    let roles: [String]
    var outing: String?
    var choices: [String]?
    var phrases: [LessonPhrase]?
}
struct MatchHint: Decodable, Equatable {
    let from, zh, en: String
}
struct WordSupport: Decodable, Equatable {
    let source, mode, value: String
}
struct FrameInfo: Decodable, Equatable {
    var rescue: [WordSupport] = []
    var avatar: Demonstrator = .man
    var changes: [MatchHint] = []
    var literal = false
    var grammar: LessonGrammar?
    var spellingNote = ""
    var serial = 0
    var lang: SignLanguage = .asl
    var query = ""
    var available = false
    var english = false
    var previewing = false
    var canZoomIn = true
    var canZoomOut = true
    var word = ""
    var gloss = ""
    var notes = ""
    var status = ""
    var tokens: [SignToken] = []
    var steps: [Part] = []
    var loops: [WordLoop] = []
    var excerpt: [Double] = []
    var cue: FaceHint?
    var camera: Viewpoint = .view
    var whole = true
    var canPlayAll = false
    var loop = false
    var practice = false
    var speed: Double = 1
    var transition = false
    var boundary = -1
    var spellingChoice = -1
    var loopChoice = false
    var positions: [Double] = []
    var current: Int { tokens.firstIndex(where:\.selected) ?? 0 }
    var partial: Bool { tokens.contains(where: { $0.id.isEmpty }) }
}

enum PlayerStatus: Equatable { case idle, loading, ready, failed }

/// WKWebView may use /var/... for an iOS bundle located under /private/var/...
/// Compare the same canonical representation on both sides, never just the filename.
enum EnginePage {
    static func matches(_ request: URL?, resource: URL?) -> Bool {
        guard let request, let resource, request.isFileURL, resource.isFileURL,
              request.user == nil, request.password == nil, request.port == nil,
              ["", "localhost"].contains(request.host?.lowercased() ?? "") else { return false }
        func canonical(_ file: URL) -> String {
            file.resolvingSymlinksInPath().standardizedFileURL.path
        }
        return canonical(request) == canonical(resource)
    }
}

enum RenderIssue: String {
    case resources, navigation, webContent, timeout, graphics, contextLost, data, command
    func title(_ l: Interface) -> String {
        switch self {
        case .resources: return l("缺少本地模型文件", "Local model files are missing")
        case .navigation: return l("无法打开本地练习页", "Couldn’t open the local lesson")
        case .webContent: return l("系统中断了播放器", "The system stopped the player")
        case .timeout: return l("加载双手超时", "Loading the hands timed out")
        case .graphics: return l("无法启动三维画面", "Couldn’t start the 3D view")
        case .contextLost: return l("三维绘制已中断", "3D rendering was interrupted")
        case .data: return l("无法读取动作数据", "Couldn’t read the sign data")
        case .command: return l("播放器未能执行操作", "The player couldn’t perform the action")
        }
    }
}

/// WKUserContentController keeps message handlers alive. It must not retain the player.
@MainActor
private final class WeakSink: NSObject, WKScriptMessageHandler {
    weak var owner: Player?
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.frameInfo.isMainFrame, let source=message.webView, source === owner?.renderer,
              let body = message.body as? [String:Any] else { return }
        owner?.receive(body)
    }
}

@MainActor
@Observable
final class Player: NSObject, WKNavigationDelegate {
    private(set) var state = PlayerStatus.idle
    private(set) var issue: RenderIssue?
    private(set) var info = FrameInfo()
    @ObservationIgnored private var sourceFrame = FrameInfo()
    @ObservationIgnored private var displayLanguage:Interface = .device
    @ObservationIgnored private var originalInput:String?
    func changeInterface(_ language:Interface) {
        displayLanguage=language
        setup["english"]=language.isEnglish
        if sourceFrame.serial == requested { info=sourceFrame.translated(language,original:originalInput) }
        send("interface",["english":language.isEnglish])
    }
    private(set) var time = Playback()
    @ObservationIgnored private(set) var renderer: WKWebView?
    @ObservationIgnored private var pending: [(String,[String:Any])] = []
    @ObservationIgnored private(set) var requested = 0
    @ObservationIgnored private var setup: [String:Any] = [:]
    @ObservationIgnored private var watchdog: Task<Void,Never>?
    @ObservationIgnored var didLoad: (() -> Void)?
    @ObservationIgnored var didChange: ((FrameInfo) -> Void)?

    static func resource(_ title: String, ext: String) -> URL? {
        Bundle.main.url(forResource: title, withExtension: ext, subdirectory: "Engine")
    }
    static func configuration() -> WKWebViewConfiguration {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        config.preferences.javaScriptCanOpenWindowsAutomatically = false
        config.allowsInlineMediaPlayback = true
        config.defaultWebpagePreferences.allowsContentJavaScript = true
        return config
    }

    // The native lesson and the full 3D studio use the same local resolver.
    static var lessonSearch: String? {
        guard let supportURL = Self.resource("Continuity",ext:"js"),
              let support = try? String(contentsOf:supportURL,encoding:.utf8),
              let lexicalURL = Self.resource("Lexicon",ext:"json"),
              let lexical = try? String(contentsOf:lexicalURL,encoding:.utf8),
              let termsURL = Self.resource("EverydayTerms",ext:"json"),
              let terms = try? String(contentsOf:termsURL,encoding:.utf8),
              let smartURL = Self.resource("SmartSearch",ext:"js"),
              let sentenceURL = Self.resource("SentencePlan",ext:"js"),
              let sentence = try? String(contentsOf:sentenceURL,encoding:.utf8),
              let wordsURL = Self.resource("Words",ext:"json"),
              let formsURL = Self.resource("WordForms",ext:"json"),
              let catalogURL = Self.resource("Library",ext:"json"),
              let catalog = try? String(contentsOf:catalogURL,encoding:.utf8),
              let phraseURL = Self.resource("PhraseForms",ext:"json"),
              let phrases = try? String(contentsOf:phraseURL,encoding:.utf8),
              let smart = try? String(contentsOf:smartURL,encoding:.utf8),
              let words = try? String(contentsOf:wordsURL,encoding:.utf8),
              let forms = try? String(contentsOf:formsURL,encoding:.utf8) else { return nil }
        return """
            \(sentence)
            \(smart)
            \(support)
            ;(()=>{
              const words=\(words), catalog=\(catalog);
              window.installSignloomSearch(words,\(forms),\(phrases),catalog);
              window.installWordSupport(\(lexical),\(terms),catalog,words);
            })();
            """
    }

    func start(_ l: Interface, _ language: SignLanguage, tone: Int, speed: Double, showFace: Bool = true, avatar: Demonstrator = .man) {
        displayLanguage=l
        guard state == .idle || state == .failed else { return }
        issue = nil
        state = .loading
        guard let page = Self.resource("Signloom-Hands",ext:"html"),
              let avatarURL=Self.resource("Avatar",ext:"js"),
              let drawing=try? String(contentsOf:avatarURL,encoding:.utf8),
              let jsURL = Self.resource("Bridge",ext:"js"),
              let search = Self.lessonSearch,
              let cssURL = Self.resource("Mobile",ext:"css"),
              let js = try? String(contentsOf:jsURL,encoding:.utf8),
              let css = try? String(contentsOf:cssURL,encoding:.utf8),
              let encodedCSS = try? JSONEncoder().encode(css) else {
            fail(.resources)
            return
        }
        setup = ["avatar":avatar.rawValue,"english":l.isEnglish,"lang":language.rawValue,"tone":tone,"speed":speed,"showFace":showFace]
        let config = Self.configuration()
        let channel = WeakSink()
        channel.owner = self
        let content = config.userContentController
        content.add(channel,name:"signloom")
        let style = String(decoding:encodedCSS, as: UTF8.self)
        let prepare = """
            try { localStorage.setItem('signloom.ui','\(l.isEnglish ? "en" : "zh")'); } catch {}
            """
        let finish = """
            (()=>{const s=document.createElement('style');s.textContent=\(style);document.head.appendChild(s)})();
            \(search)
            \(drawing)
            \(js)
            """
        content.addUserScript(.init(source:prepare,injectionTime:.atDocumentStart,forMainFrameOnly:true))
        content.addUserScript(.init(source:finish,injectionTime:.atDocumentEnd,forMainFrameOnly:true))
        let web = WKWebView(frame:.zero,configuration:config)
        web.isOpaque = false
        web.backgroundColor = .clear
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.scrollView.isScrollEnabled = false
        web.isAccessibilityElement = false
        web.accessibilityElementsHidden = true
        web.navigationDelegate = self
        renderer = web
        if let html=PracticePage.lesson() {
            web.load(html,mimeType:"text/html",characterEncodingName:"utf-8",baseURL:page)
        } else {
            web.loadFileURL(page,allowingReadAccessTo:page.deletingLastPathComponent())
        }
        watchdog = Task { [weak self] in
            try? await Task.sleep(for:.seconds(18))
            if !Task.isCancelled, self?.state == .loading { self?.fail(.timeout) }
        }
    }
    private func fail(_ reason: RenderIssue) {
        guard state != .failed else { return }
        issue = reason
        #if DEBUG
        print("[Signloom] failure=\(reason.rawValue)")
        #endif
        watchdog?.cancel()
        renderer?.stopLoading()
        renderer?.configuration.userContentController.removeScriptMessageHandler(forName:"signloom")
        renderer?.navigationDelegate = nil
        renderer = nil
        state = .failed
        time.playing = false
        pending.removeAll()
    }
    fileprivate func receive(_ body: [String:Any]) {
        guard let event = body["event"] as? String else { return }
        switch event {
        case "unavailable": fail(.graphics)
        case "lost": fail(.contextLost)
        case "ready":
            guard state == .loading else { return }
            watchdog?.cancel()
            state = .ready
            send("setup",setup)
            if !pending.contains(where: { $0.0 == "study" || $0.0 == "preview" }) { didLoad?() }
            let queue = pending
            pending.removeAll()
            for (name, payload) in queue { send(name,payload) }
        case "model","time":
            guard let data = body["data"], let raw = try? JSONSerialization.data(withJSONObject:data) else { return }
            do {
                if event == "time" {
                    guard (body["serial"] as? Int) == requested else { return }
                    let new = try JSONDecoder().decode(Playback.self,from:raw)
                    if time != new { time = new }
                } else {
                    let source = try JSONDecoder().decode(FrameInfo.self,from:raw)
                    guard source.serial == requested else { return }
                    sourceFrame=source
                    let new=source.translated(displayLanguage,original:originalInput)
                    #if DEBUG
                    if new.available && info.serial == 0 && new.serial > 0 {
                        print("[Signloom] local lesson ready")
                        fflush(stdout)
                    }
                    #endif
                    if !new.available { time = .init() }
                    if info != new { info = new; didChange?(new) }
                }
            } catch { fail(.data) }
        default: break
        }
    }

    func send(_ name: String, _ option: [String:Any] = [:]) {
        guard let web = renderer, state == .ready else {
            guard state != .failed else { return }
            // While WebKit starts, a newer selection supersedes old playback commands.
            // Retain language, portrait, quiz and skin preferences in their original order.
            let preferences=["avatar","skin","interface","portrait","recognition"]
            if name=="study" || name=="preview" { pending.removeAll { !preferences.contains($0.0) } }
            if preferences.contains(name) || ["pause","speed","seek"].contains(name) {
                pending.removeAll { $0.0==name }
            }
            if pending.count<24 || name=="pause" || preferences.contains(name) { pending.append((name,option)) }
            return
        }
        // User text stays in structured arguments and is never part of the script.
        web.callAsyncJavaScript("window.signloomNative.perform(command, payload); return true",
                                arguments:["command":name, "payload":option],in:nil,in:.page) { [weak self,weak web] result in
            if case .failure = result, let self, self.renderer === web { self.fail(.command) }
        }
    }
    func restore(_ old:FrameInfo, at fraction:Double) {
        send("restore",["serial":requested, "fraction":fraction,"camera":old.camera.rawValue,
                        "previewing":old.previewing,"whole":old.whole,"index":old.current,"loop":old.loopChoice,
                        "transition":old.transition,"boundary":old.boundary,"spellingChoice":old.spellingChoice])
    }
    func press(_ id: String) { send("press",["id":id]) }
    func pause() { if state == .ready || state == .loading { send("pause") } }
    func seek(_ value: Double) { send("seek",["value":value]) }
    /// Setup has serial zero. The first published frame must already have the
    /// selected language and the expression cue, even when a drill starts early.
    func preview(_ study: Study, _ l: Interface, speed: Double) {
        requested += 1
        displayLanguage=l
        originalInput=study.entry == nil ? study.text : nil
        var payload: [String:Any] = ["serial":requested,"query":study.source(l),"lang":study.language.rawValue,
                                     "english":l.isEnglish,"speed":speed]
        if let sense=study.outingSense { payload["outingSense"]=sense }
        send("preview",payload)
    }
    func play(_ study: Study, _ l: Interface, camera: Viewpoint, whole: Bool, autoplay: Bool, speed: Double) {
        requested += 1
        displayLanguage=l
        originalInput=study.entry == nil ? study.text : nil
        var payload: [String:Any] = [
            "serial": requested,
            "lang":study.language.rawValue,"query":study.source(l),"english":l.isEnglish,
            "camera":camera.rawValue,"whole":whole,"autoplay":autoplay,"speed":speed
        ]
        if let id = study.entryID { payload["entry"] = id }
        if let direct = study.entry?.signID { payload["sign"] = direct }
        if let sense=study.outingSense { payload["outingSense"]=sense }
        send("study",payload)
    }
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { if webView === renderer { fail(.webContent) } }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        if webView === renderer { fail(.navigation) }
    }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        if webView === renderer { fail(.navigation) }
    }
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        let file = Self.resource("Signloom-Hands",ext:"html")
        let allowed = EnginePage.matches(action.request.url, resource:file)
        decisionHandler(allowed ? .allow : .cancel)
        if !allowed && state == .loading && webView === renderer && action.targetFrame?.isMainFrame == true {
            fail(.navigation)
        }
    }
}

struct HandsRenderer: UIViewRepresentable {
    let web: WKWebView
    func makeUIView(context: Context) -> WKWebView { web }
    func updateUIView(_ webView: WKWebView, context: Context) {}
}

extension FrameInfo {
    func translated(_ ui:Interface, original:String?) -> FrameInfo {
        var frame=self
        if let original { frame.query=original }
        guard ui == .es || ui == .hant else { return frame }
        let es = ui == .es
        func localized(_ text:String) -> String {
            es ? (Interface.spanish.steps[text] ?? Interface.spanish.message(text)) : Interface.traditional(text)
        }
        frame.tokens=tokens.map { token in
            let label = es && !token.spelled ? Interface.spanish.titles["sign."+token.id] : nil
            return SignToken(id:token.id,label:label ?? localized(token.label), selected:token.selected,spelled:token.spelled)
        }
        frame.word=frame.tokens.first(where:\.selected)?.label ?? localized(word)
        if es, let token=frame.tokens.first(where:\.selected) {
            let key=token.id.replacingOccurrences(of:"cn:",with:"")
            let compact=["hope":"Esperanza","textMessage":"Enviar SMS","interpreter":"Intérprete",
                         "captions":"Subtítulos","hairDryer":"Secarse el pelo","baozi":"Baozi",
                         "morning":"Por la mañana","tomorrow":"Mañana","wait":"Esperar"]
            frame.word=compact[key] ?? frame.word
        }
        frame.steps=steps.map { part in
            Part(title:localized(part.title),note:localized(part.note),selected:part.selected)
        }
        if !notes.isEmpty {
            if es {
                let missing=tokens.filter{$0.id.isEmpty}.map(\.label).joined(separator:", ")
                if !missing.isEmpty { frame.notes="Se conserva «\(missing)» como texto. Descríbelo con palabras o muestra el original." }
                else if !available { frame.notes="No se encontró un ejercicio. Prueba con una frase más corta." }
                else if tokens.contains(where:\.spelled) { frame.notes="Incluye deletreo. Comprueba el significado antes de practicar." }
                else { frame.notes=localized(notes) }
            } else { frame.notes=localized(notes) }
        }
        frame.spellingNote=localized(spellingNote)
        frame.status=localized(status)
        if es {
            frame.status=frame.status.replacingOccurrences(of:"Get ready",with:"Prepárate")
                .replacingOccurrences(of:"Your turn",with:"Tu turno")
                .replacingOccurrences(of:"All 3 rounds complete",with:"Completaste las 3 rondas")
                .replacingOccurrences(of:"Round ",with:"Ronda ")
                .replacingOccurrences(of:" of 3",with:" de 3")
        }
        if let c=cue {
            if es { frame.cue=c.spanish() }
            else { frame.cue=FaceHint(kind:c.kind,pose:c.pose,title:localized(c.title),note:localized(c.note),
                                      when:localized(c.when),active:c.active,first:c.first,last:c.last) }
        }
        return frame
    }
}

extension FaceHint {
    func spanish() -> FaceHint {
        let text:(String,String)
        switch kind {
        case "raise": text=("Levanta las cejas","Alza un poco ambas cejas durante la parte marcada de la pregunta.")
        case "wh": text=("Frunce las cejas","Baja y junta un poco las cejas al hacer la seña interrogativa.")
        case "no": text=("Niega con la cabeza","Mueve suavemente la cabeza de lado a lado en la parte negativa.")
        case "cslNo": text=("Fíjate en la negación","Acompaña la seña negativa con un pequeño movimiento de cabeza.")
        case "cslWh": text=("Observa la seña interrogativa","Mira a la otra persona mientras haces la seña de pregunta.")
        case "cslYes": text=("Prueba a levantar las cejas","En esta pregunta sin seña interrogativa aparte, levanta un poco las cejas de principio a fin.")
        case "other","statement": text=("Sin indicación específica","Prueba una pregunta para ver cómo cambia la expresión.")
        case "checkNo": text=("¿Qué se niega?","Confirma con alguien que domine la lengua dónde empieza y acaba la negación.")
        case "checkCSL": text=("Revisa la pregunta","Busca una seña de pregunta independiente antes de decidir cuándo levantar las cejas.")
        case "split": text=("Una idea a la vez","Cada parte puede llevar una expresión distinta. Prueba con una sola frase corta.")
        case "partial": text=("Revisa las señas","Faltan señas o se usa deletreo. No podemos indicar el momento con precisión.")
        case "greeting": text=("Observa el saludo","Al saludar con «¿Cómo estás?» puedes levantar las cejas. Compara con una pregunta sobre cómo hacer algo.")
        default: text=("Revisa el ejemplo","Verifica esta expresión con alguien que domine la lengua de señas.")
        }
        let time=first==last ? "Seña \(first+1)" : "Señas \(first+1)–\(last+1)"
        let timing=hasTiming ? ((active ? "Ahora · " : "")+time) : "Guía de práctica"
        return FaceHint(kind:kind,pose:pose,title:text.0,note:hasTiming && !active ? "Relaja el rostro fuera de la parte marcada." : text.1,
                        when:timing,active:active,first:first,last:last)
    }
}
