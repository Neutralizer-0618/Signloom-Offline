import Foundation
import Observation
import SwiftUI

enum SectionTab: Hashable { case learn, discover, review, talk }
enum Destination: String, Identifiable {
    case settings, source3D, studio, about, focus
    var id: Self { self }
}

struct SavedLesson: Codable, Identifiable, Hashable {
    var lesson: Study
    var id: String { lesson.id }
    var level: Int = 0
    var due: Date = .now
    var lastReview: Date?
    var favorite = true
    mutating func rate(_ remembered: Bool, at now: Date, calendar: Calendar = .current) {
        // Rehearsing early must not skip the next scheduled repetition.
        if remembered && lastReview != nil && level>0 && due>now { return }
        level = remembered ? min(4,max(0,level))+1 : 0
        let schedule = [0,1,3,7,14,30]
        lastReview = now
        due = remembered ? (calendar.date(byAdding:.day,value:schedule[level],to:now) ?? now) : now
    }
}
struct Profile: Codable, Equatable {
    private var version = 1
    var ui: Interface = .device
    var language: SignLanguage = .asl
    var speed = 1.0
    var tone = 0
    var avatar: Demonstrator = .man
    var showFace = true
    var autoplay = true
    var saved: [SavedLesson] = []
    var recent: [Study] = []
    var rememberQueries = true
    var completed: Set<String> = []
    var hasPractice: Bool { !saved.isEmpty || !recent.isEmpty || !completed.isEmpty }
    init() {}
    init(from decoder: Decoder) throws {
        self.init()
        let c=try decoder.container(keyedBy:CodingKeys.self)
        let stored=try c.decodeIfPresent(Int.self,forKey:.version) ?? 1
        guard stored==version else {
            throw DecodingError.dataCorruptedError(forKey:.version,in:c,debugDescription:"Unsupported profile format")
        }
        ui=try c.decodeIfPresent(Interface.self,forKey:.ui) ?? ui
        language=try c.decodeIfPresent(SignLanguage.self,forKey:.language) ?? language
        if let value=try c.decodeIfPresent(Double.self,forKey:.speed), [0.25,0.5,1.0].contains(value) { speed=value }
        if let value=try c.decodeIfPresent(Int.self,forKey:.tone), (0...3).contains(value) { tone=value }
        avatar=try c.decodeIfPresent(Demonstrator.self,forKey:.avatar) ?? .man
        autoplay=try c.decodeIfPresent(Bool.self,forKey:.autoplay) ?? autoplay
        showFace=try c.decodeIfPresent(Bool.self,forKey:.showFace) ?? showFace
        rememberQueries=try c.decodeIfPresent(Bool.self,forKey:.rememberQueries) ?? rememberQueries
        completed=try c.decodeIfPresent(Set<String>.self,forKey:.completed) ?? []
        var ids=Set<String>()
        let history=try c.decodeIfPresent([Study].self,forKey:.recent) ?? []
        recent=Array(history.filter { !$0.text.isEmpty && ids.insert($0.id).inserted }.prefix(24))
        ids.removeAll()
        let cards=try c.decodeIfPresent([SavedLesson].self,forKey:.saved) ?? []
        saved=cards.filter { ids.insert($0.id).inserted }.map { card in
            var copy=card
            copy.level=min(5,max(0,card.level))
            return copy
        }
    }
}

struct LocalFile {
    let url: URL?
    static var app: Self {
        let root = FileManager.default.urls(for:.applicationSupportDirectory,in:.userDomainMask).first
        return Self(url:root?.appendingPathComponent("LocalPractice",isDirectory:true).appendingPathComponent("profile.json"))
    }
    func read() throws -> Profile {
        guard let url else { return .init() }
        do { return try JSONDecoder().decode(Profile.self,from:Data(contentsOf:url)) }
        catch CocoaError.fileReadNoSuchFile { return .init() }
    }
    func write(_ p: Profile) throws {
        guard let url else { return }
        var folder = url.deletingLastPathComponent()
        try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true)
        var flags = URLResourceValues()
        flags.isExcludedFromBackup = true
        try folder.setResourceValues(flags)
        try JSONEncoder().encode(p).write(to:url,options:[.atomic,.completeFileProtection])
    }
}

@MainActor
@Observable
final class Session {
    let player = Player()
    let library = Library.shared
    @ObservationIgnored let file: LocalFile
    var tab: SectionTab = .learn
    var quiz: Quiz?
    var recall: RecallRound?
    @ObservationIgnored var nextContrast: [SignLanguage:Int] = [:]
    @ObservationIgnored var beforeDrill: (lesson:Study,frame:FrameInfo?,position:Double,tab:SectionTab)?
    var destination: Destination?
    var profile: Profile {
        didSet {
            guard oldValue != profile, !storageProtected else { return }
            do { try file.write(profile) }
            catch { saveIssue = true }
        }
    }
    var saveIssue = false
    private(set) var storageProtected = false
    var storageNotice: String {
        l("旧记录暂时无法读取。为保护原文件，这次练习只在内存中保留。请解锁手机后重新打开，或使用兼容版本。",
          "Saved practice couldn't be read. This session is temporary to protect the existing file. Unlock your phone and reopen, or use a compatible version.")
    }
    var active: Study
    var search = ""
    var replyRequest: TalkPad.Line?
    func requestReply(to line: TalkPad.Line) {
        replyRequest=line
        tab = .talk
    }
    var prefersAll = true
    // Explicit jumps from below the player should bring both the sign and playback controls back.
    private(set) var stageRequest = 0
    func inspect(_ action: String, index: Int? = nil) {
        player.send(action,index.map { ["index":$0] } ?? [:])
        stageRequest &+= 1
    }
    var directOnly = false
    var wantsSideFace = false
    @ObservationIgnored private var requestedHistory: Study?
    var l: Interface { profile.ui }
    var language: SignLanguage { profile.language }
    var activeSaved: Bool { profile.saved.contains { $0.id == active.id && $0.favorite } }
    var currentReviews: [SavedLesson] { profile.saved.filter { $0.lesson.language == language } }
    var scheduled: [SavedLesson] { currentReviews.filter { $0.lastReview != nil }.sorted { $0.due < $1.due } }
    var due: [SavedLesson] { scheduled.filter { $0.due <= .now } }

    init(storage: LocalFile = .app) {
        var storage = storage
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-FreshProfile") { storage = .init(url:nil) }
        #endif
        file = storage
        var prefs: Profile
        do { prefs=try storage.read() }
        catch {
            prefs=Profile()
            storageProtected=true
            saveIssue=true
        }
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-StudyChinese") { prefs.ui = .zh }
        if ProcessInfo.processInfo.arguments.contains("-StudySpanish") { prefs.ui = .es }
        if ProcessInfo.processInfo.arguments.contains("-StudyTraditional") { prefs.ui = .hant }
        if ProcessInfo.processInfo.arguments.contains("-StudyEnglish") { prefs.ui = .en }
        #endif
        profile = prefs
        let example = Library.shared.byID["face.1"]
        let title = example?.title(prefs.ui) ?? "Do you want water?"
        active = Study(prefs.language,title,example)
        search = title
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-FreshProfile"),
           ProcessInfo.processInfo.arguments.contains("-ExampleDirection") {
            search="我希望你可以不停地下来"
        }
        if ProcessInfo.processInfo.arguments.contains("-FreshProfile"),
           ProcessInfo.processInfo.arguments.contains("-ExampleWordReview") {
            search="小林想吃麻辣烫"
        }
        if ProcessInfo.processInfo.arguments.contains("-FreshProfile"),
           ProcessInfo.processInfo.arguments.contains("-ExampleOuting") {
            search="什么时候可以出去转一转"
        }
        if ProcessInfo.processInfo.arguments.contains("-FreshProfile"),
           ProcessInfo.processInfo.arguments.contains("-ExampleCoffee") {
            search="let's grab a coffee in the afternoon to talk about what happened recently."
        }
        #endif
    }

    func start() {
        guard player.state == .idle || player.state == .failed else { return }
        player.didChange = { [weak self] model in
            guard let self, let item = self.requestedHistory, item == self.active else { return }
            self.requestedHistory = nil
            guard self.quiz==nil, self.recall==nil, model.available, self.profile.rememberQueries else { return }
            let recent = self.profile.recent.filter { $0.id != item.id }
            self.profile.recent = [item] + Array(recent.prefix(23))
        }
        let retry=player.state == .failed
        let previous = retry && player.info.serial==player.requested && player.info.available ? player.info : nil
        let position = player.time.fraction
        player.didLoad = { [weak self] in
            guard let self else { return }
            if retry {
                self.resumePlayer(previous:previous,position:position)
            } else if self.active.entryID == "face.1" {
                self.player.preview(self.active,self.l,speed:self.profile.speed)
            } else {
                self.player.play(self.active,self.l,camera:.view,whole:self.prefersAll,autoplay:false,speed:self.profile.speed)
            }
        }
        player.start(l,language,tone:profile.tone,speed:profile.speed,showFace:profile.showFace,avatar:profile.avatar)
    }
    /// Rebuild only the displayed lesson. Never auto-resume an interrupted drill or award credit.
    private func resumePlayer(previous: FrameInfo?, position: Double) {
        var item=active
        var camera=previous?.camera ?? .view
        var whole=previous?.whole ?? prefersAll
        if let quiz {
            let entry=quiz.compared.flatMap { library.byID[$0] } ?? quiz.target
            item=Study(language,entry.title(l),entry)
            player.send("recognition",["blind":!quiz.answered,"expression":quiz.isFace])
            player.send("portrait",["style":quiz.isFace || profile.showFace ? "both":"off"])
            if previous == nil { camera=quiz.answered && !quiz.isFace ? .pair : .face }
            whole=true
        } else if let round=recall, let card=round.current {
            item=card
            player.send("recognition",["blind":round.masked])
            player.send("portrait",["style":profile.showFace ? "both":"off"])
            if previous == nil { camera=round.direction.camera }
            whole=true
        }
        player.play(item,l,camera:camera,whole:whole,autoplay:false,speed:profile.speed)
        if let previous { player.restore(previous,at:position) }
    }
    func rememberBeforeDrill() {
        let visible = player.state == .ready && player.requested > 0 && player.info.serial == player.requested
        beforeDrill=(active,visible ? player.info : nil,player.time.fraction,tab)
        requestedHistory=nil
    }

    func open(_ sheet: Destination) {
        player.pause()
        destination = sheet
    }
    func setInterface(_ value: Interface) {
        if let item = active.entry {
            if search == active.text { search = item.title(value) }
            active.text = item.title(value)
        }
        profile.ui = value
        player.changeInterface(value)
    }
    func setAvatar(_ value: Demonstrator) {
        profile.avatar=value
        player.send("avatar",["value":value.rawValue])
    }
    func setLanguage(_ value: SignLanguage) {
        guard language != value else { return }
        profile.language = value
        let draft = search == active.text ? nil : search
        let corresponding = active.entry.flatMap { library.equivalent($0,in:value) }
        // An unmatched fingerspelling entry should re-plan the letters, not the English prefix "Spell".
        let literal = active.entry?.coverage(active.language) == .letter ? active.entry?.zh : nil
        let query = corresponding?.title(l) ?? literal ?? active.text
        var next=Study(value,query,corresponding)
        next.spanishInput=active.spanishInput
        next.outingSense=active.outingSense
        run(next,camera:player.info.camera,autoplay:false,remember:false,revealPlayer:false)
        if let draft { search = draft }
    }
    func study(_ entry: Entry, camera: Viewpoint? = nil, autoplay: Bool? = nil) {
        run(Study(language,entry.title(l),entry),camera:camera ?? (entry.reply == false ? .face : .view),autoplay:autoplay)
    }
    func submit(_ phrase: String) {
        let q = phrase.trimmingCharacters(in:.whitespacesAndNewlines)
        guard !q.isEmpty else { return }
        run(Study(language,q),camera:player.info.camera)
    }
    func selectOuting(_ sense: String, serial: Int) {
        let frame=player.info
        guard player.state == .ready, serial == player.requested, frame.serial == serial,
              frame.available, !frame.literal, quiz == nil, recall == nil,
              let choices=frame.grammar?.choices, choices.contains(sense),
              frame.grammar?.outing != sense, OutingMeaning(rawValue:sense) != nil else { return }
        var next=active
        next.outingSense = sense == choices.first ? nil : sense
        run(next,camera:frame.camera)
    }
    func run(_ study: Study, camera: Viewpoint = .view, autoplay: Bool? = nil, remember: Bool = true,
             revealPlayer: Bool = true) {
        profile.language = study.language
        var localized = study
        if let entry=study.entry { localized.text = entry.title(l) }
        else if l == .es && localized.spanishInput == nil { localized.spanishInput = true }
        active = localized
        search = localized.text
        if revealPlayer { tab = .learn }
        requestedHistory = remember && profile.rememberQueries ? localized : nil
        player.play(localized,l,camera:camera,whole:prefersAll,autoplay:autoplay ?? profile.autoplay,speed:profile.speed)
    }
    func clearPractice() {
        requestedHistory=nil
        var updated=profile
        updated.saved=[]
        updated.completed=[]
        updated.recent=[]
        profile=updated
    }
    func changeRate(_ speed: Double) {
        profile.speed = speed
        player.send("speed",["value":speed])
    }
    func setMode(_ whole: Bool) {
        prefersAll = whole
        player.press(whole ? "sentence" : "single")
        stageRequest &+= 1
    }
    func markFavorite() {
        if let i = profile.saved.firstIndex(where: { $0.id == active.id }) {
            if profile.saved[i].favorite { removeBookmark(active) }
            else { profile.saved[i].favorite = true }
        } else { profile.saved.insert(SavedLesson(lesson:active), at:0) }
    }
    func removeBookmark(_ lesson: Study) {
        guard let i=profile.saved.firstIndex(where: { $0.id==lesson.id }) else { return }
        if profile.saved[i].lastReview != nil { profile.saved[i].favorite = false }
        else { profile.saved.remove(at:i) }
    }
    func endSchedule(_ lesson: Study) {
        guard let i=profile.saved.firstIndex(where: { $0.id==lesson.id }) else { return }
        if profile.saved[i].favorite { profile.saved[i] = SavedLesson(lesson:lesson) }
        else { profile.saved.remove(at:i) }
    }
    func undoReview(of lesson: Study, previous: SavedLesson?, recorded: SavedLesson) {
        guard let i=profile.saved.firstIndex(where: { $0.id==lesson.id }),
              recorded.id==lesson.id, profile.saved[i].lastReview==recorded.lastReview else { return }
        if var previous, previous.id==lesson.id, previous.lastReview != nil {
            previous.favorite=profile.saved[i].favorite
            profile.saved[i]=previous
        } else { endSchedule(lesson) }
    }
    func rate(_ lesson: Study, good: Bool, now:Date = .now) {
        var saved = profile.saved
        if let i = saved.firstIndex(where:{ $0.id == lesson.id }) {
            saved[i].rate(good,at:now)
        } else {
            var item = SavedLesson(lesson:lesson,favorite:false)
            item.rate(good,at:now)
            saved.append(item)
        }
        profile.saved = saved
    }
}
