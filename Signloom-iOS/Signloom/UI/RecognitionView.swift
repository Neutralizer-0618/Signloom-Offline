import SwiftUI

private extension QuizKind {
    func brief(_ l: Interface) -> String {
        switch self {
        case .expression: return l("看眉眼","Face cues")
        case .word: return l("猜词","Signs")
        case .phrase: return l("猜句子","Phrases")
        }
    }
}

struct QuizLaunchpad: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    private var stacked: Bool { typeSize.isAccessibilitySize }
    @Environment(Session.self) private var app
    var l: Interface { app.l }
    var body: some View {
        VStack(alignment:.leading,spacing:10) {
            SectionHeading(stacked ? l("辨认","Quiz") : l("看懂对方","Understand the signer"),app.language.short)
            Button { app.newQuiz(.expression) } label: {
                HStack(alignment:.center,spacing:12) {
                    if !stacked {
                        Image(systemName:"eyes").font(.system(size:27))
                            .foregroundStyle(Color.deep)
                            .frame(width:54,height:54)
                            .background(Color.leaf,in:Circle())
                    }
                    VStack(alignment:.leading,spacing:5) {
                        Text(stacked ? QuizKind.expression.brief(l) : QuizKind.expression.title(l)).font(.headline)
                        let count=app.library.contrasts(in:app.language).count
                        Text(stacked ? l("\(count) 组陈述和提问","\(count) pairs to compare") :
                             l("\(count) 组对照，分辨陈述和提问。","\(count) pairs of statements and questions.")).smallHint()
                    }
                    Spacer(minLength:0)
                    Image(systemName:"chevron.right").font(.system(size:16,weight:.bold)).accessibilityHidden(true)
                }.multilineTextAlignment(.leading).tile(.mintWash)
            }.accessibilityIdentifier("quiz.expression")
            let layout=stacked ? AnyLayout(VStackLayout(spacing:10)) : AnyLayout(HStackLayout(spacing:10))
            layout {
                ForEach([QuizKind.word,.phrase]) { mode in
                    Button { app.newQuiz(mode) } label: {
                        HStack {
                            Image(systemName:mode.symbol).font(.system(size:18,weight:.semibold)).accessibilityHidden(true)
                            Text(mode.title(l)).font(.subheadline.bold()).multilineTextAlignment(.leading)
                            Spacer(minLength:0)
                        }
                        .foregroundStyle(Color.pine)
                        .frame(maxWidth:.infinity,minHeight:29)
                        .tile(radius:16,inset:14)
                    }.accessibilityIdentifier("quiz."+mode.rawValue)
                }
            }
        }.buttonStyle(.plain)
    }
}

struct RecognitionView: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    private var stacked: Bool { typeSize.isAccessibilitySize }
    private var actionLayout: AnyLayout {
        stacked ? AnyLayout(VStackLayout(spacing:9)) : AnyLayout(HStackLayout(spacing:9))
    }
    @Environment(Session.self) private var app
    let round: Quiz
    @State private var focus = false
    private var l: Interface { app.l }

    var body: some View {
        GeometryReader { bounds in
            ScrollViewReader { scroll in
                ScrollView {
                    VStack(alignment:.leading,spacing:13) {
                        HStack {
                            Button { app.closeQuiz() } label: { SquareIcon("xmark") }
                                .accessibilityLabel(l("退出辨认","Close quiz")).accessibilityIdentifier("quizClose")
                            Spacer()
                            Text(stacked ? round.kind.brief(l) : round.kind.title(l)).font(.headline)
                                .accessibilityLabel(round.kind.title(l)).accessibilityAddTraits(.isHeader)
                            Spacer()
                            Text("\(app.language.short)").font(.caption.bold()).foregroundStyle(Color.pine)
                                .padding(8).background(Color.mintWash,in:Capsule()).dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                        }.id("quizTop")
                        if !focus {
                            Text(stacked && round.isFace ? l("看眉眼，是陈述还是提问？","Statement or question?") : round.kind.prompt(l))
                                .font(.subheadline).foregroundStyle(Color.dimInk).fixedSize(horizontal:false,vertical:true)
                        }
                        Stage(focused:$focus,hiddenAnswer:!round.answered)
                            .frame(height:focus ? max(240,bounds.size.height-184) : min(348,max(285,bounds.size.height*0.392)))
                            .id("quizStage")
                        Transport(minimal:true)
                        if !focus {
                            if round.answered {
                                if stacked && round.isFace { comparison }
                                feedback
                            }
                            else { answers }
                        }
                    }.groupedPage()
                }.scrollIndicators(.hidden)
                .onChange(of:round.turn) { _,_ in scroll.scrollTo("quizTop",anchor:.top) }
                .onChange(of:round.compared) { _,choice in
                    if choice != nil && stacked && round.isFace {
                        scroll.scrollTo("quizStage",anchor:.top)
                    }
                }
            }
        }
        .background(Color.paper.ignoresSafeArea())
        .toolbar(.hidden,for:.tabBar)
    }

    var answers: some View {
        VStack(spacing:9) {
            ForEach(round.choices) { item in
                Button { app.answerQuiz(item) } label: {
                    HStack(spacing:14) {
                        Image(systemName:"circle").font(.system(size:20)).foregroundStyle(Color.pine).accessibilityHidden(true)
                        Text(item.title(l)).font(.body.weight(.semibold)).multilineTextAlignment(.leading)
                        Spacer(minLength:0)
                    }
                    .frame(minHeight:26)
                    .tile(radius:16,inset:14)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("answer."+item.id)
            }
            .disabled(!app.player.info.available)
            Button(l("还没看懂，查看答案","Show answer")) { app.answerQuiz(nil) }
                .font(.subheadline.weight(.medium))
                .frame(maxWidth:.infinity,minHeight:44)
                .accessibilityIdentifier("answerReveal")
        }
    }

    private var comparison: some View {
        actionLayout {
            ForEach(round.choices) { item in
                Button { app.compareExpression(item) } label: {
                    let title = item.id.hasSuffix(".0") ? l("陈述","Statement") : l("是非问","Question")
                    Text(title).frame(maxWidth:.infinity).tagLook(selected:round.compared == item.id)
                }.accessibilityIdentifier("compare."+item.id)
                    .accessibilityAddTraits(round.compared == item.id ? .isSelected : [])
            }
        }.buttonStyle(.plain)
    }

    @ViewBuilder var feedback: some View {
        let color = round.correct ? Color.pine : .amber
        HStack(alignment:.top,spacing:12) {
            if !stacked {
                Image(systemName:round.correct ? "checkmark.circle.fill" : "arrow.counterclockwise.circle.fill")
                    .font(.title2).foregroundStyle(color)
            }
            VStack(alignment:.leading,spacing:5) {
                Text(round.correct ? l("答对了","That's right") : l("已加入复习","Added to review"))
                    .font(.caption.bold()).foregroundStyle(color)
                Text(round.target.title(l)).font(.headline).accessibilityIdentifier("quizResult")
                if round.isFace {
                    Text(app.language == .asl ?
                         l("对比最后一个动作。这组示例里，问句在最后扬眉，陈述句保持自然。","Watch the last sign. In this example the question raises the brows at the end. The statement stays relaxed.") :
                         l("这个问句没有单独的疑问手势。试着从开头扬眉，对比自然的陈述。","This question has no separate question sign. Try raised brows throughout and compare with the statement."))
                        .smallHint()
                }
            }
            Spacer(minLength:0)
        }
        .tile(round.correct ? Color.mintWash : Color.amberWash)
        if round.isFace {
            if !stacked { comparison }
            Text(l("切换陈述和提问，比较同一瞬间的眉眼。","Switch between statement and question to compare the same instant."))
                .smallHint()
        } else {
            Text(l("已切换到同步对照，点重播看两种视角。","Replaying now shows both perspectives.")).smallHint()
        }
        actionLayout {
            Button(l("跟着练","Practice it")) { app.closeQuiz(studyTarget:true) }
                .frame(maxWidth:.infinity,minHeight:48)
                .font(.subheadline.bold())
                .accessibilityIdentifier("learnAnswer")
            Button { app.newQuiz(round.kind) } label: {
                Label(l("下一题","Next"),systemImage:"arrow.right")
            }.buttonStyle(SolidButton()).accessibilityIdentifier("nextRound")
        }
        Text(l("本轮答对 \(round.correctCount) / \(round.turn)","\(round.correctCount) of \(round.turn) correct")).smallHint()
    }
}
