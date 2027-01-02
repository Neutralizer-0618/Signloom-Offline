import Foundation

enum Demonstrator: String, Codable, CaseIterable { case man, woman }

enum Interface: String, Codable, CaseIterable {
    case zh, en, hant = "zh-Hant", es
    func callAsFunction(_ cn: String, _ en: String) -> String {
        switch self {
        case .zh: return cn
        case .hant: return Self.traditional(cn)
        case .en: return en
        case .es: return Self.spanish.message(en)
        }
    }
    // The original hand renderer has two source tracks. Display language is independent.
    var isEnglish: Bool { self == .en || self == .es }
    var locale: Locale { Locale(identifier: self == .zh ? "zh-Hans" : rawValue) }
    static var device: Self {
        let lang = Locale.preferredLanguages.first?.lowercased() ?? "en"
        if lang.hasPrefix("es") { return .es }
        if lang.hasPrefix("zh") {
            if ["hant","tw","hk","mo"].contains(where:lang.contains) { return .hant }
            return .zh
        }
        return .en
    }
    static func traditional(_ text: String) -> String {
        text.applyingTransform(StringTransform("Hans-Hant"),reverse:false) ?? text
    }
    static func simplified(_ text: String) -> String {
        guard text.unicodeScalars.contains(where:{(0x3400...0x9fff).contains($0.value)}) else { return text }
        var value = text.applyingTransform(StringTransform("Hant-Hans"),reverse:false) ?? text
        let terms = [("妳","你"),("捷运","地铁"),("港铁","地铁"),("公车","公交车"),("巴士","公交车"),
                     ("脚踏车","自行车"),("单车","自行车"),("返屋企","回家"),("饮水","喝水"),
                     ("饮咖啡","喝咖啡"),("食饭","吃饭"),("唔明白","不明白"),("唔明","不明白"),
                     ("唔想","不想"),("洗手间喺边","洗手间在哪里"),("多谢晒","谢谢"),("唔该晒","谢谢")]
        for (source,target) in terms where value.contains(source) {
            value=value.replacingOccurrences(of:source,with:target)
        }
        return value
    }
    struct Spanish: Decodable {
        let ui, groups, titles, steps: [String:String]
        func message(_ text: String) -> String {
            if let value=ui[text] { return value }
            guard text.contains(where:\.isNumber) else { return text }
            var parts=[String](), key=""
            var digits=""
            func flush() {
                if !digits.isEmpty { key += "{\(parts.count)}"; parts.append(digits); digits="" }
            }
            for c in text {
                if c.isNumber { digits.append(c) } else { flush(); key.append(c) }
            }
            flush()
            guard var pattern=ui[key] else { return text }
            for (i,value) in parts.enumerated() { pattern=pattern.replacingOccurrences(of:"{\(i)}",with:value) }
            return pattern
        }
    }
    static let spanish: Spanish = Bundle.main.url(forResource:"Spanish",withExtension:"json",subdirectory:"Engine")
        .flatMap { try? Data(contentsOf:$0) }.flatMap { try? JSONDecoder().decode(Spanish.self,from:$0) }
        ?? Spanish(ui:[:],groups:[:],titles:[:],steps:[:])
}

// Only rewrite whole, recognized phrases. Unrecognized words stay visible for review.
// Keep interrogative punctuation and negation scope when selecting the English source track.
enum SpanishInput {
    static func key(_ s:String) -> String {
        s.lowercased().folding(options:[.diacriticInsensitive],locale:Locale(identifier:"es"))
            .components(separatedBy:CharacterSet.whitespacesAndNewlines.union(.punctuationCharacters))
            .filter { !$0.isEmpty }.joined(separator:" ") + (s.contains("?") || s.contains("¿") ? "?" : "")
    }
    static let examples: [String:String] = {
        var table = [String:String]()
        func link(_ text:String, _ query:String) {
            for form in text.split(separator:"|") { table[key(String(form))]=query }
        }
        for (weather,verb,ongoing,subj) in [("rain","llover","lloviendo","llueva"),("snow","nevar","nevando","nieve")] {
            for start in ["espero que ","ojalá ","ojalá que ","yo espero que ","deseo que "] {
                link(start+"siga "+ongoing+"|"+start+"no deje de "+verb+"|"+start+"continúe "+ongoing, "I hope it keeps \(weather)ing.")
                link(start+"deje de "+verb+"|"+start+"pare de "+verb, "I hope it stops \(weather)ing.")
                link(start+"mañana no "+subj+"|"+start+"no "+subj+" mañana","I hope it doesn't \(weather) tomorrow.")
                link(start+"mañana "+subj+"|"+start+subj+" mañana","I hope it \(weather)s tomorrow.")
            }
            link("sigue "+ongoing+"|no deja de "+verb,"It keeps \(weather)ing.")
            link("dejó de "+verb,"It stopped \(weather)ing.")
        }
        for (subject,en) in [("quiero","I want to"),("yo quiero","I want to"),("quisiera","I'd like to"),("me gustaría","I'd like to"),("no quiero","I don't want to"),("quieres","you want to"),("te gustaría","you would like to")] {
            for (es,action) in [("beber","drink"),("tomar","drink"),("comer","eat"),("aprender","learn")] {
                let nouns:[(String,String)]
                switch action {
                case "drink": nouns=[("agua","water"),("té","tea"),("café","coffee"),("leche","milk")]
                case "learn": nouns=[("lengua de señas","sign language"),("lenguaje de señas","sign language")]
                default: nouns=[("arroz","rice"),("una hamburguesa","a hamburger"),("fideos","noodles"),("pizza","pizza")]
                }
                for (noun,obj) in nouns {
                    let phrase="\(subject) \(es) \(noun)"
                    if subject=="quieres" || subject=="te gustaría" {
                        link(phrase+"?", "Do you want to \(action) \(obj)?")
                        link(phrase, "\(en) \(action) \(obj).")
                    } else { link(phrase,"\(en) \(action) \(obj).") }
                }
                if subject=="quieres" {
                    link("¿Qué quieres \(es)?","What do you want to \(action)?")
                    link("¿Qué quieres \(es) mañana?", "What do you want to \(action) tomorrow?")
                }
            }
        }
        link("¿Cómo estás?|¿Qué tal?", "How are you?")
        link("¿Me puedes ayudar?|¿Puedes ayudarme?", "Can you help me?")
        link("¿Dónde está el baño?|¿Dónde queda el baño?","Where is the bathroom?")
        link("Necesito ayuda","I need help.")
        link("No entiendo|No comprendo","I don't understand.")
        link("¿Quieres agua?","Do you want water?")
        link("Esperanza|Tener esperanza","hope")
        link("Lluvia","rain")
        link("Tengo sed","I am thirsty.")
        link("Tengo hambre","I am hungry.")
        link("Te extraño","I miss you.")
        link("¿Quieres aprender lengua de señas?","Do you want to learn sign language?")
        link("¿Puedes repetirlo?|¿Puedes repetir?","Can you repeat?")
        link("¿Dónde estás?","Where are you?")
        link("¿Adónde vas?|¿A dónde vas?","Where are you going?")
        link("¿Puedes escribirlo?","Can you write it down?")
        link("¿Qué quieres comer?","What do you want to eat?")
        link("¿Prefieres café o té?","Do you prefer coffee or tea?")
        link("¿Tienes tiempo mañana?","Are you free tomorrow?")
        link("¿Qué hora es?","What time is it?")
        link("Por favor más despacio|Más lento por favor","Please slow down.")
        for source in ["How would you like to communicate?","We can type to each other.","I'm learning to sign.",
                       "A little slower, please.","Could you show me again?","Want to get dinner tonight?"] {
            link(Interface.es("",source),source)
        }
        link("Quiero agua","I want water.")
        link("¿Cómo te llamas?","What is your name?")
        link("¿Dónde nos vemos?","Where do we meet?")
        link("¿Cuánto cuesta?","How much is it?")
        link("Gracias|Muchas gracias","Thank you.")
        link("Más despacio por favor","Please slow down.")
        return table
    }()
}


enum SignLanguage: String, Codable, CaseIterable, Identifiable {
    case asl, csl
    var id: Self { self }
    var short: String { rawValue.uppercased() }
    func name(_ l: Interface) -> String {
        self == .asl ? l("美国手语", "American Sign Language") : l("中国手语", "Chinese Sign Language")
    }
}

enum Viewpoint: String, CaseIterable, Identifiable, Codable {
    case view, face, pair
    var id: Self { self }
    var icon: String {
        switch self {
        case .view: return "eye"
        case .face: return "person.2"
        case .pair: return "rectangle.split.2x1"
        }
    }
    func label(_ l: Interface) -> String {
        switch self {
        case .view: return l("第一视角", "My view")
        case .face: return l("面对面", "Face to face")
        case .pair: return l("同步对照", "Compare")
        }
    }
}

enum Shelf: String, Codable, CaseIterable, Identifiable {
    case scene, sign, daily, menu, sample, face, vocabulary
    var id: Self { self }
    func title(_ l: Interface) -> String {
        switch self {
        case .scene: return l("日常对话", "Dialogues")
        case .sign: return l("手语词库", "Dictionary")
        case .daily: return l("生活用词", "Everyday")
        case .menu: return l("餐桌美食", "Food & drink")
        case .sample: return l("常用例句", "Phrases")
        case .vocabulary: return l("指拼词汇", "Spelling bank")
        case .face: return l("表情对照", "Face cues")
        }
    }
    var symbol: String {
        switch self {
        case .scene: return "bubble.left.and.bubble.right"
        case .sign: return "book.pages"
        case .daily: return "basket"
        case .menu: return "fork.knife"
        case .sample: return "text.quote"
        case .face: return "face.smiling"
        case .vocabulary: return "character.book.closed"
        }
    }
}

enum Coverage: String, Codable, Hashable {
    case direct, sequence, mixed, spelled, letter, digit, partial
    var includesSpelling: Bool { self == .mixed || self == .spelled || self == .letter }
    func title(_ l: Interface) -> String {
        switch self {
        case .direct: return l("单个动作", "One sign")
        case .sequence: return l("动作组合", "Sequence")
        case .mixed: return l("含指拼", "Some spelling")
        case .spelled: return l("全指拼", "Spelled")
        case .letter: return l("指拼", "Letter")
        case .digit: return l("数字", "Digit")
        case .partial: return l("部分缺词", "Partial")
        }
    }
}

struct Entry: Codable, Identifiable, Hashable {
    let id: String
    let shelf: Shelf
    let group: String
    let groupEN: String
    let zh: String
    let en: String
    let aliases: [String]
    let language: SignLanguage?
    let signID: String?
    let pairID: String?
    let reply: Bool?
    let asl: Coverage
    let csl: Coverage

    func title(_ l: Interface) -> String { l == .es ? (Interface.spanish.titles[id] ?? en) : l(zh,en) }
    func detail(_ l: Interface) -> String { l == .es ? en : l(en,zh) }
    func category(_ l: Interface) -> String { l == .es ? (Interface.spanish.groups[groupEN] ?? groupEN) : l(group,groupEN) }
    func coverage(_ lang: SignLanguage) -> Coverage { lang == .asl ? asl : csl }
    func applies(to lang: SignLanguage) -> Bool { language == nil || language == lang }
}

final class Library {
    static let shared = Library()
    let entries: [Entry]
    let byID: [String: Entry]
    private let spanishIndex: [SignLanguage:[String:String]]
    func spanishQuery(_ value:String, language:SignLanguage) -> String? {
        let key=SpanishInput.key(value)
        return SpanishInput.examples[key] ?? spanishIndex[language]?[key]
    }
    private let indexed: [(Entry,[String])]
    // Duplicates from everyday and menu shelves are kept for lessons and bookmarks.
    // The map is proven by both interfaces of the in-bundle renderer, per language.
    private let searchMap: [String:[String:String]]
    private static let ignored = CharacterSet.whitespacesAndNewlines.union(.punctuationCharacters)
    static func normalize(_ value: String) -> String {
        value.folding(options: [.diacriticInsensitive,.caseInsensitive,.widthInsensitive],locale: Locale(identifier:"en_US_POSIX"))
            .components(separatedBy:ignored).joined().lowercased()
    }
    init(bundle: Bundle = .main) {
        let file = bundle.url(forResource:"Library", withExtension:"json", subdirectory:"Engine")
        let data = file.flatMap { try? Data(contentsOf:$0) }
        let original = data.flatMap { try? JSONDecoder().decode([Entry].self, from:$0) } ?? []
        let extra = bundle.url(forResource:"Contrasts",withExtension:"json",subdirectory:"Engine")
            .flatMap { try? Data(contentsOf:$0) }.flatMap { try? JSONDecoder().decode([Entry].self,from:$0) } ?? []
        let additions = bundle.url(forResource:"Words",withExtension:"json",subdirectory:"Engine")
            .flatMap { try? Data(contentsOf:$0) }.flatMap { try? JSONDecoder().decode([Entry].self,from:$0) } ?? []
        var forms = bundle.url(forResource:"WordForms",withExtension:"json",subdirectory:"Engine")
            .flatMap { try? Data(contentsOf:$0) }.flatMap { try? JSONDecoder().decode([String:[String]].self,from:$0) } ?? [:]
        let fragments = bundle.url(forResource:"PhraseForms",withExtension:"json",subdirectory:"Engine")
            .flatMap { try? Data(contentsOf:$0) }
            .flatMap { try? JSONDecoder().decode([String:[String:String]].self,from:$0) } ?? [:]
        for (language, phrases) in fragments where language != "_spell" {
            let prefix = language == "csl" ? "sign.cn:" : "sign."
            for (variants, id) in phrases where !id.contains(" ") {
                forms[prefix+id,default:[]] += variants.split(separator:"|").map(String.init)
            }
        }
        let rows=original+extra+additions
        entries = rows
        byID = Dictionary(rows.map { ($0.id,$0) }, uniquingKeysWith: { a,_ in a })
        searchMap = bundle.url(forResource:"SearchMap",withExtension:"json",subdirectory:"Engine")
            .flatMap { try? Data(contentsOf:$0) }
            .flatMap { try? JSONDecoder().decode([String:[String:String]].self,from:$0) } ?? [:]
        var spans = [SignLanguage:[String:String]]()
        for lang in SignLanguage.allCases {
            var map = [String:String](), conflicts = Set<String>()
            for entry in rows where entry.applies(to:lang) {
                let key=SpanishInput.key(entry.title(.es))
                if entry.shelf == .vocabulary && map[key] != nil { continue }
                if let prev=map[key], SpanishInput.key(prev) != SpanishInput.key(entry.en) { conflicts.insert(key) }
                else { map[key]=entry.en }
            }
            spans[lang]=map.filter { !conflicts.contains($0.key) }
        }
        spanishIndex=spans
        indexed = rows.map { item in
            let aliases = item.aliases + (forms[item.id] ?? [])
            return (item, ([item.zh,item.en,item.title(.es)] + aliases).map(Self.normalize))
        }
    }
    func list(_ sign: SignLanguage, _ shelf: Shelf, group: String? = nil, directOnly: Bool = false) -> [Entry] {
        entries.filter { item in
            guard item.shelf == shelf, item.applies(to: sign), group == nil || item.group == group else { return false }
            if item.reply == true { return false }
            if directOnly {
                if item.coverage(sign).includesSpelling { return false }
                if let id = item.pairID, byID[id]?.coverage(sign).includesSpelling == true { return false }
            }
            return true
        }
    }
    /// These pairs passed offline checks for identical manual sequences in both interface languages.
    func contrasts(in language: SignLanguage) -> [[Entry]] {
        list(language,.face).compactMap { statement in
            guard statement.id == "face.0" || (statement.id.hasPrefix("contrast.") && statement.id.hasSuffix(".0")),
                  let question=byID[String(statement.id.dropLast())+"1"], question.applies(to:language) else { return nil }
            return [statement,question]
        }
    }
    /// Look up the *other language's* entry, without moving its actual handshape across languages.
    func equivalent(_ item: Entry, in language: SignLanguage) -> Entry? {
        guard !item.applies(to:language) else { return item }
        guard let sign = item.signID else { return nil }
        let key = sign.hasPrefix("cn:") ? String(sign.dropFirst(3)) : sign
        let id = "sign." + (language == .csl ? "cn:" : "") + key
        if let other = byID[id], other.zh == item.zh || other.en == item.en { return other }
        let exact = entries.filter { $0.language == language && $0.zh == item.zh && $0.en == item.en }
        return exact.count == 1 ? exact[0] : nil
    }

    func equivalentForPractice(_ item: Entry, in language: SignLanguage) -> Entry {
        guard let id=searchMap[language.rawValue]?[item.id], let target=byID[id],
              target.language==language, target.shelf == .sign,
              target.zh==item.zh, target.en.lowercased()==item.en.lowercased(),
              [.sample,.daily,.menu].contains(item.shelf), item.coverage(language) == .direct,
              target.coverage(language) == .direct else { return item }
        return target
    }

    func search(_ value: String, language: SignLanguage, directOnly: Bool = false, limit: Int = 60) -> [Entry] {
        let q=Self.normalize(Interface.simplified(value))
        guard !q.isEmpty else { return [] }
        var ranks = [[Entry]](repeating: [],count:4)
        for (e,words) in indexed where e.applies(to:language) && (!directOnly || !e.coverage(language).includesSpelling) {
            if words.prefix(3).contains(q) { ranks[e.shelf == .vocabulary ? 1 : 0].append(e) }
            else if words.contains(q) { ranks[1].append(e) }
            else if words.contains(where: { $0.hasPrefix(q) }) { ranks[2].append(e) }
            else if words.contains(where: { $0.contains(q) }) { ranks[3].append(e) }
        }
        // Apply the result limit after resolving aliases, so the second copy of
        // a term never pushes a different useful result out of the suggestion list.
        var seen=Set<String>()
        var results=[Entry]()
        guard limit > 0 else { return [] }
        for rank in ranks {
            for item in rank {
                let row=equivalentForPractice(item,in:language)
                if seen.insert(row.id).inserted { results.append(row) }
                if results.count==limit { return results }
            }
        }
        return results
    }
}

// Values from the local sentence planner. Old profiles can still decode a
// saved exercise if a future version retires one of these display labels.
enum OutingMeaning: String {
    case social, walk, meet, chat, relax, outing, solo, coffee, meal, movie, sport
    func title(_ l: Interface) -> String {
        let words: (String, String, String)
        switch self {
        case .social: words = ("一起出去玩", "Hang out", "Salir juntos")
        case .walk: words = ("出去走走", "Take a walk", "Dar un paseo")
        case .meet: words = ("见个面", "Meet up", "Quedar")
        case .chat: words = ("聊聊天", "Chat", "Charlar")
        case .relax: words = ("放松一下", "Unwind", "Relajarse")
        case .outing: words = ("出门", "Go out", "Salir")
        case .solo: words = ("独自出门", "Go out alone", "Salir a solas")
        case .coffee: words = ("喝咖啡", "Have coffee", "Tomar café")
        case .meal: words = ("吃顿饭", "Have a meal", "Comer")
        case .movie: words = ("看电影", "Watch a movie", "Ver una película")
        case .sport: words = ("做运动", "Exercise", "Hacer ejercicio")
        }
        return l == .es ? words.2 : l(words.0,words.1)
    }
}

struct Study: Codable, Hashable, Identifiable {
    var language: SignLanguage
    var text: String
    var entryID: String?
    // Remember the input language when reviewing an earlier free-text exercise.
    var spanishInput: Bool?
    // Only a deliberate change of meaning creates a separate review card.
    // Keep the original ID for every existing bookmark and default reading.
    var outingSense: String?
    var id: String {
        let choice = outingSense.map { "sense." + $0 + "." } ?? ""
        return language.rawValue + ":" + choice + (entryID ?? "text." + text)
    }
    var entry: Entry? { entryID.flatMap { Library.shared.byID[$0] } }
    func source(_ l:Interface) -> String {
        if let entry { return l.isEnglish ? entry.en : entry.zh }
        return (spanishInput ?? (l == .es)) ? (Library.shared.spanishQuery(text,language:language) ?? Interface.simplified(text)) : Interface.simplified(text)
    }
    func name(_ l: Interface) -> String { entry?.title(l) ?? text }
    func reviewName(_ l: Interface) -> String {
        guard let sense = outingSense.flatMap(OutingMeaning.init(rawValue:)) else { return name(l) }
        return name(l) + " · " + sense.title(l)
    }
    init(_ language: SignLanguage, _ query: String, _ entry: Entry? = nil) {
        self.language = language
        text = query
        entryID = entry?.id
    }
}

struct CueAttribution {
    let title: String
    let url: URL

    static func source(for cue: String, language: SignLanguage) -> CueAttribution? {
        let details: (String,String)
        switch (language,cue) {
        case (.asl,"raise"):
            details=("ASL University · Yes / No","https://www.lifeprint.com/asl101/pages-layout/yesnofacial%20expression.htm")
        case (.asl,"wh"),(.asl,"greeting"):
            details=("ASL University · WH questions","https://www.lifeprint.com/asl101/topics/wh-questions-in-asl.htm")
        case (.asl,"no"):
            details=("Boston University · ASL","https://www.cs.bu.edu/fac/betke/papers/2005-024-tracking-occlusion-ASL.pdf#page=2")
        case (.csl,"cslYes"),(.csl,"cslWh"),(.csl,"checkCSL"):
            details=("Lin · Sign Language & Linguistics","https://www.benjamins.com/catalog/sll.19001.lin")
        case (.csl,"cslNo"):
            details=("Yang & Fischer · Sign Language & Linguistics","https://benjamins.com/catalog/sll.5.2.05yan")
        default: return nil
        }
        guard let url=URL(string:details.1) else { return nil }
        return CueAttribution(title:details.0,url:url)
    }
}
