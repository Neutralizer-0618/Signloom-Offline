import Foundation

enum QuizKind: String, CaseIterable, Identifiable {
    case expression, word, phrase
    var id: Self { self }
    var symbol: String {
        switch self {
        case .expression: return "eyes"
        case .word: return "hand.raised"
        case .phrase: return "text.bubble"
        }
    }
    func title(_ l: Interface) -> String {
        switch self {
        case .expression: return l("看眉眼，辨语气","Read the expression")
        case .word: return l("看手猜词","Guess a sign")
        case .phrase: return l("看手猜句子","Guess a phrase")
        }
    }
    func prompt(_ l: Interface) -> String {
        switch self {
        case .expression: return l("手势相同。看对方的眉眼，判断是在陈述还是提问。","Same signs, different brows. Is it a statement or a question?")
        case .word: return l("对方在打哪个词？可以慢放再看。","What is the signer saying? Slow down or replay as needed.")
        case .phrase: return l("看完一整句，再选出对方的意思。","Watch the whole phrase before choosing its meaning.")
        }
    }
}

/// Every trial has one explicit target. A tap to compare after revealing never counts as another attempt.
struct Quiz {
    let kind: QuizKind
    let choices: [Entry]
    let target: Entry
    var answer: String?
    var compared: String?
    var turn: Int
    var correctCount: Int
    var answered: Bool { answer != nil }
    var correct: Bool { answer == target.id }
    var isFace: Bool { kind == .expression }

    static func create(_ kind: QuizKind, language: SignLanguage, after last: Quiz? = nil,
                       library: Library = .shared, contrastIndex: Int = 0) -> Self? {
        let pool: [Entry]
        switch kind {
        case .expression:
            let pairs=library.contrasts(in:language)
            guard !pairs.isEmpty else { return nil }
            pool=pairs[max(0,contrastIndex) % pairs.count]
        case .word:
            let words = ["hello","thanks","goodbye","sorry","mother","father","love","eat","drink","water",
                         "book","school","work","friend","happy","help","sign","slow","teacher","student","apple","coffee"]
            let prefix = language == .asl ? "sign." : "sign.cn:"
            pool = words.compactMap { library.byID[prefix+$0] }
        case .phrase:
            pool=library.list(language,.sample,directOnly:true).filter {
                guard let position=Int($0.id.dropFirst(7)) else { return false }
                return position<30 && $0.coverage(language) == .sequence
            }
        }
        let count=kind == .expression ? 2 : 3
        // For two choices, always alternating the correct answer would leak the next answer.
        guard pool.count>=count,let target=pool.filter({ kind == .expression || $0.id != last?.target.id }).randomElement() else { return nil }
        let fillers=pool.filter { $0.id != target.id }.shuffled().prefix(count-1)
        let choices=kind == .expression ? pool : ([target]+fillers).shuffled()
        return Quiz(kind:kind,choices:choices,target:target,turn:(last?.turn ?? 0)+1,correctCount:last?.correctCount ?? 0)
    }
}

@MainActor
extension Session {
    func newQuiz(_ kind: QuizKind) {
        guard recall == nil else { return }
        let contrastIndex=nextContrast[language] ?? 0
        guard let next = Quiz.create(kind,language:language,after:quiz,contrastIndex:contrastIndex) else { return }
        if kind == .expression { nextContrast[language]=contrastIndex+1 }
        if quiz == nil { rememberBeforeDrill() }
        quiz = next
        tab = .learn
        player.send("recognition",["blind":true,"expression":kind == .expression])
        player.send("portrait",["style":(kind == .expression || profile.showFace) ? "both":"off"])
        let task=Study(language,next.target.title(l),next.target)
        player.play(task,l,camera:.face,whole:true,autoplay:profile.autoplay,speed:profile.speed)
    }
    func answerQuiz(_ candidate: Entry?) {
        guard var round=quiz,!round.answered else { return }
        player.send("recognition",["blind":false,"expression":round.isFace])
        round.answer=candidate?.id ?? "reveal"
        if round.correct { round.correctCount += 1 }
        round.compared=round.target.id
        quiz=round
        let task=Study(language,round.target.title(l),round.target)
        if !round.correct || currentReviews.contains(where: { $0.id==task.id }) {
            rate(task,good:round.correct)
        }
        player.pause()
        if round.isFace { compareExpression(round.target) }
        else { player.press("pair") }
    }
    func compareExpression(_ item: Entry) {
        guard let round=quiz,round.isFace,round.answered,round.choices.contains(item) else { return }
        quiz?.compared=item.id
        // Move to the same instant of the last sign for every validated pair, regardless of length.
        player.play(Study(language,item.title(l),item),l,camera:.face,whole:true,autoplay:false,speed:profile.speed)
        player.send("compareEnd")
    }
    func closeQuiz(studyTarget: Bool = false) {
        guard let round=quiz else { return }
        quiz=nil
        restorePriorLesson(studyTarget:studyTarget ? round.target : nil)
    }

    func restorePriorLesson(studyTarget: Entry? = nil) {
        guard let previous=beforeDrill else { return }
        beforeDrill=nil
        player.send("recognition",["blind":false])
        player.pause()
        player.send("portrait",["style":profile.showFace ? "both":"off"])
        if let studyTarget {
            study(studyTarget,camera:.view,autoplay:profile.autoplay)
        } else {
            tab=previous.tab
            if let old=previous.frame {
                player.play(previous.lesson,l,camera:old.camera,whole:old.whole,autoplay:false,speed:profile.speed)
                player.restore(old,at:previous.position)
            } else if previous.lesson.entryID == "face.1" {
                player.preview(previous.lesson,l,speed:profile.speed)
            } else {
                player.play(previous.lesson,l,camera:.view,whole:prefersAll,autoplay:false,speed:profile.speed)
            }
        }
    }
}
