import SwiftUI

struct RecallLaunchpad: View {
    @Environment(Session.self) private var app
    @Environment(\.dynamicTypeSize) private var textSize
    private var l: Interface { app.l }

    var body: some View {
        let personal=app.recallSelection
        let count=personal.isEmpty ? app.starterCards.count : personal.count
        let stacked=textSize >= .xxLarge
        VStack(alignment:.leading,spacing:10) {
            HStack {
                Image(systemName:"rectangle.on.rectangle.angled").font(.system(size:20))
                    .accessibilityHidden(true)
                Text(l("双向回忆","Recall")).font(.headline).accessibilityAddTraits(.isHeader)
                Spacer(minLength:0)
                Text("\(count)").font(.subheadline.bold().monospacedDigit())
                    .accessibilityLabel(l("\(count) 张卡","\(count) cards"))
                    .accessibilityIdentifier("recallCount")
            }.foregroundStyle(Color.pine)
            Text(personal.isEmpty ?
                 l("先试试三个入门词。练习后，这里会换成你的内容。","Start with three signs. Your practice will appear here.") :
                 l("先复习到期的内容，再练收藏和最近学过的句子。","Due items come first, then saved and recent practice."))
                .smallHint()
            let layout=stacked ? AnyLayout(VStackLayout(spacing:9)) : AnyLayout(HStackLayout(spacing:9))
            layout {
                ForEach(RecallDirection.allCases,id:\.self) { mode in
                    Button { app.beginRecall(mode) } label: {
                        HStack(spacing:7) {
                            Image(systemName:mode.icon).font(.system(size:17,weight:.semibold))
                            Text(mode.title(l)).font(.subheadline.weight(.semibold)).multilineTextAlignment(.leading)
                        }
                        .padding(9).frame(maxWidth:.infinity,minHeight:48)
                        .foregroundStyle(Color.pine)
                        .background(Color.mintWash,in:RoundedRectangle(cornerRadius:14))
                    }
                    .accessibilityIdentifier("recall."+mode.rawValue)
                }
            }.buttonStyle(.plain)
        }.tile()
    }
}

struct RecallView: View {
    @Environment(Session.self) private var app
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.verticalSizeClass) private var vertical
    @State private var focus=false
    let round: RecallRound
    private var l: Interface { app.l }
    private var stacked: Bool { textSize >= .xxLarge }
    private var horizontal: Bool { vertical == .compact && !textSize.isAccessibilitySize }
    private var writing: Bool { round.direction == .sign && !round.revealed }

    var body: some View {
        VStack(spacing:6) {
            header
            ScrollViewReader { scroll in
                GeometryReader { proxy in
                    ScrollView {
                        VStack(alignment:.leading,spacing:12) {
                            Color.clear.frame(height:1).id("cardTop")
                            if let word=round.current {
                                let showHands = !writing && app.cardComplete
                                let divided=horizontal && showHands && !focus
                                let layout=divided ? AnyLayout(HStackLayout(alignment:.top,spacing:16)) :
                                    AnyLayout(VStackLayout(alignment:.leading,spacing:12))
                                layout {
                                    if showHands {
                                        VStack(spacing:7) {
                                            Stage(focused:$focus,hiddenAnswer:round.masked)
                                                .frame(height:height(proxy.size))
                                            Transport(minimal:true)
                                        }
                                        .frame(width:divided ? (proxy.size.width-36)*0.55 : nil)
                                    }
                                    if !focus {
                                        controls(word)
                                    }
                                }
                            } else { summary }
                        }.groupedPage()
                    }
                    .onChange(of:round.results.count) { _,_ in focus=false;scroll.scrollTo("cardTop",anchor:.top) }
                    .onChange(of:round.revealed) { _,_ in scroll.scrollTo("cardTop",anchor:.top) }
                    .onChange(of:app.player.state) { _,state in if state != .ready { focus=false } }
                }
            }
        }.background(Color.paper.ignoresSafeArea())
        .privateBoard()
        .toolbar(.hidden,for:.tabBar)
    }

    private func height(_ size:CGSize) -> CGFloat {
        if focus { return max(180,size.height-126) }
        if horizontal { return max(174,size.height-125) }
        return round.revealed ? min(337,max(244,size.height*0.405)) : min(385,max(268,size.height*0.475))
    }
    private var header: some View {
        VStack(spacing:3) {
            HStack {
                Button { app.finishRecall() } label: { SquareIcon("xmark") }
                    .accessibilityLabel(l("退出回忆练习","Close recall")).accessibilityIdentifier("recallClose")
                Spacer(minLength:4)
                Text(round.direction.title(l)).font(.headline).accessibilityAddTraits(.isHeader)
                Spacer(minLength:4)
                Text("\(min(round.cards.count,round.results.count+1)) / \(round.cards.count)")
                    .font(.subheadline.monospacedDigit()).foregroundStyle(Color.dimInk)
                    .accessibilityIdentifier("recallPosition")
            }
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            ProgressView(value:Double(round.results.count),total:Double(round.cards.count)).tint(Color.pine)
        }.padding(.horizontal,16)
    }

    @ViewBuilder private func controls(_ card: Study) -> some View {
        VStack(alignment:.leading,spacing:13) {
            if app.player.state == .failed {
                Text(l("暂时无法播放这张卡。","The player could not load."))
                Button(l("重新加载","Reload")) { app.start() }.buttonStyle(SolidButton())
                    .accessibilityIdentifier("recallRetry")
            } else if !app.cardLoaded {
                ProgressView(l("准备中","Preparing")).frame(maxWidth:.infinity,minHeight:160)
            } else if !app.cardComplete {
                prompt(card)
                Label(l("动作不完整。这张卡不计入自评。","Some signs are missing. This card won't be rated."),
                      systemImage:"info.circle").foregroundStyle(Color.amber).tile(.amberWash)
                Button(l("跳过这张","Skip card")) { app.recordCard(nil) }.buttonStyle(SolidButton())
                    .accessibilityIdentifier("recallSkip")
            } else if round.revealed {
                prompt(card)
                if !horizontal { CameraStrip() }
                grade
            } else {
                if writing {
                    prompt(card)
                    Label(l("先自己打一遍，再打开示范核对手形和表情。","Try signing first, then check your hands and expression against the example."),
                          systemImage:"hand.raised").smallHint()
                } else {
                    Text(l("你看懂了吗？可以慢放，也可以重播。","What did they sign? Slow down or replay if needed.")).smallHint()
                }
                Button { app.revealCard() } label: {
                    Label(writing ? l("看示范","Show example") : l("查看原句","Reveal answer"),
                          systemImage:writing ? "play.fill" : "text.bubble")
                }.buttonStyle(SolidButton()).accessibilityIdentifier("revealCard")
            }
            if !round.results.isEmpty { undo }
        }.frame(maxWidth:.infinity,alignment:.leading)
    }

    private func prompt(_ card: Study) -> some View {
        VStack(alignment:.leading,spacing:8) {
            Text(writing ? l("轮到你了","Your turn") : l("原句","Answer"))
                .font(.subheadline.bold()).foregroundStyle(Color.pine)
            Text(card.reviewName(l)).font(writing ? .largeTitle.bold() : .title2.bold())
                .fixedSize(horizontal:false,vertical:true)
                .accessibilityIdentifier("recallText").privacySensitive()
            if let other=card.entry?.detail(l) { Text(other).smallHint() }
            if app.cardComplete && app.player.info.tokens.contains(where:\.spelled) {
                let allSpelled=app.player.info.tokens.allSatisfy(\.spelled)
                Label(allSpelled ? l("这张卡全程使用指拼。","This card uses fingerspelling throughout.") :
                    l("这句话包含指拼。","Part of this phrase is fingerspelled."),systemImage:"textformat.abc")
                    .font(.footnote.weight(.medium)).foregroundStyle(Color.amber)
                    .accessibilityIdentifier("recallSpelling")
            }
        }.frame(maxWidth:.infinity,alignment:.leading).tile(.mintWash)
    }
    private var grade: some View {
        let layout=stacked ? AnyLayout(VStackLayout(spacing:8)) : AnyLayout(HStackLayout(spacing:8))
        return VStack(alignment:.leading,spacing:7) {
            Text(l("自己评一评","How did you do?")).font(.subheadline.weight(.medium))
            layout {
                Button { app.recordCard(false) } label: {
                    Label(l("还要再练","Practice again"),systemImage:"arrow.counterclockwise")
                        .font(.subheadline.bold()).padding(9).frame(maxWidth:.infinity,minHeight:50)
                        .background(Color.mintWash,in:RoundedRectangle(cornerRadius:16))
                }.accessibilityIdentifier("recallAgain")
                Button { app.recordCard(true) } label: {
                    Label(l("记住了","Got it"),systemImage:"checkmark")
                }.buttonStyle(SolidButton()).accessibilityIdentifier("recallKnown")
            }
        }
    }
    private var undo: some View {
        Button { app.undoCard() } label: {
            Label(l("撤销上一张","Undo last card"),systemImage:"arrow.uturn.backward")
                .font(.subheadline.weight(.medium)).frame(maxWidth:.infinity,minHeight:44)
        }.accessibilityIdentifier("undoCard")
    }
    private var summary: some View {
        VStack(alignment:.leading,spacing:16) {
            VStack(alignment:.leading,spacing:10) {
                Image(systemName:"checkmark.circle").font(.system(size:40)).foregroundStyle(Color.leaf)
                Text(l("本轮完成","Round complete")).font(.title.bold()).accessibilityIdentifier("recallSummary")
                Text(l("记住 \(round.known) 张，再练 \(round.retry.count) 张。","Got it · \(round.known)    Practice again · \(round.retry.count)"))
                    .font(.headline)
                if round.skipped>0 {
                    Text(l("跳过 \(round.skipped) 张，未计入复习。","Skipped \(round.skipped) without rating."))
                }
            }.padding(22).frame(maxWidth:.infinity,alignment:.leading).foregroundStyle(.white)
                .background(Color.deep,in:RoundedRectangle(cornerRadius:24))
            if !round.retry.isEmpty {
                Button(l("只重练没记住的","Practice missed cards")) { app.repeatMissedCards() }
                    .buttonStyle(SolidButton()).accessibilityIdentifier("recallMissed")
            }
            if !round.rated.isEmpty {
                Button { app.flipRecallDirection() } label: {
                    Label(round.direction == .read ? l("换我打这一组","Sign these cards") : l("看对方打这一组","Read these cards"),
                          systemImage:"arrow.left.arrow.right")
                }.buttonStyle(SolidButton()).accessibilityIdentifier("recallFlip")
                if round.skipped>0 {
                    Text(l("只带上这一轮已自评的卡片。","Only the cards you rated carry over.")).smallHint()
                }
            }
            Button(l("回到复习","Back to review")) { app.finishRecall() }
                .font(.headline).frame(maxWidth:.infinity,minHeight:50)
                .background(Color.mintWash,in:RoundedRectangle(cornerRadius:16))
                .accessibilityIdentifier("recallFinish")
            undo
        }
    }
}
