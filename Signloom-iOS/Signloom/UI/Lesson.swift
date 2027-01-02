import SwiftUI

struct Lesson: View {
    @Environment(Session.self) private var app
    @FocusState private var typing: Bool
    @State private var focused = false
    @State private var card: TalkPad.Line?
    @State private var reply: TalkPad.Line?
    private var l: Interface { app.l }
    private var info: FrameInfo { app.player.info }

    @Environment(\.verticalSizeClass) private var vertical
    @Environment(\.dynamicTypeSize) private var typeSize
    var body: some View {
        GeometryReader { proxy in
            let wide = vertical == .compact
            let transportFirst = wide || typeSize >= .xxLarge || proxy.size.height < 660
            if wide && focused {
                VStack(spacing:6) {
                    Stage(focused:$focused)
                    HStack(spacing:12) {
                        CameraStrip().frame(maxWidth:proxy.size.width*0.48)
                        CompactPlayback()
                    }
                }.padding(.vertical,6).padding(.horizontal,10)
            } else {
                HStack(spacing:wide ? 0 : 12) {
                    if wide && !typing {
                        Stage(focused:$focused)
                            .padding(.leading,8).padding(.vertical,8)
                    }
                    ScrollViewReader { scroll in
                        ScrollView {
                            VStack(spacing:wide ? 9 : 12) {
                                if !focused {
                                    if !wide || !typing { Heading().id("top") }
                                    composer
                                    if typing { matches }
                                    else if info.serial == app.player.requested { matchingInfo }
                                }
                                if !typing {
                                    if !wide {
                                        Stage(focused:$focused)
                                            .frame(height:stageHeight(proxy.size))
                                            .id("lessonHands")
                                    }
                                    if info.available && app.player.state == .ready {
                                        if transportFirst { Transport() } else { currentGuide }
                                        CameraStrip()
                                        if transportFirst { currentGuide } else { Transport() }
                                    }
                                    if !focused && app.player.state == .ready { details }
                                }
                            }
                            .padding(.horizontal,wide ? 10 : 16)
                            .padding(.top,4).padding(.bottom,focused ? 8 : 28)
                        }
                        .scrollIndicators(.hidden)
                        .onChange(of:app.stageRequest) { _,_ in
                            if !wide && !typing { scroll.scrollTo("lessonHands",anchor:.top) }
                        }
                        .onChange(of:app.active) { _,_ in
                            typing=false
                            if !focused { scroll.scrollTo("top",anchor:.top) }
                        }
                    }
                    .frame(width:wide && !typing ? min(proxy.size.width*0.49,385) : nil)
                }
            }
        }
        .onChange(of:app.tab) { _,tab in if tab != .learn { typing=false } }
        .fullScreenCover(item:$card,onDismiss:{
            if let line=reply { reply=nil; app.requestReply(to:line) }
        }) { line in
            MessageBoard(line:line,l:l) {
                reply=line
                card=nil
            }.tint(Color.pine)
        }
        .privateBoard()
        .toolbar(focused ? .hidden : .visible,for:.tabBar)
        .background(Color.paper.ignoresSafeArea())
    }

    @ViewBuilder private var currentGuide: some View {
        if !focused {
            if !info.loops.isEmpty {
                SpellingLab()
            } else if app.profile.showFace, let cue=info.cue, cue.kind != "other" {
                LiveCue(cue:cue)
            } else if info.tokens.count == 1 {
                CurrentStep()
            }
        }
    }
    @ViewBuilder private var details: some View {
        if info.available {
            if let pair=app.currentDialogue { RolePractice(pair:pair) }
            LessonSequence()
            if app.profile.showFace, let cue=info.cue, cue.kind != "other" { FaceLesson(cue:cue) }
        }
        if !app.active.text.isEmpty {
            Button { showToFriend(app.active.text) } label: {
                HStack(spacing:9) {
                    Image(systemName:"textformat.size")
                    Text(l("大字给朋友看","Show as large text")).font(.subheadline.bold())
                    Spacer()
                    Image(systemName:"arrow.up.left.and.arrow.down.right").font(.footnote)
                }
                .foregroundStyle(Color.pine)
                .frame(minHeight:44).padding(.horizontal,15).padding(.vertical,3)
                .background(!info.available || info.partial ? Color.mintWash : Color.wash,in:RoundedRectangle(cornerRadius:15))
            }.buttonStyle(.plain).accessibilityIdentifier("showPhrase")
        }
        if !info.notes.isEmpty && (info.rescue.isEmpty || !info.available) {
            Label(info.notes,systemImage:info.partial ? "exclamationmark.circle" : "info.circle")
                .font(.footnote)
                .frame(maxWidth:.infinity,alignment:.leading)
                .foregroundStyle(info.partial ? Color.amber : Color.dimInk)
                .tile(info.partial ? .amberWash : .wash,radius:15,inset:13)
                .accessibilityIdentifier("feedback")
        }

        if info.available {
            LessonSteps()
            if !info.partial { Assessment().id(app.active.id) }
        }
        comparisonExamples
    }

    private func stageHeight(_ size: CGSize) -> CGFloat {
        if focused { return max(195, size.height - (typeSize.isAccessibilitySize ? 244 : 213)) }
        if typeSize.isAccessibilitySize { return max(244,min(350,size.height*0.38)) }
        if info.camera == .pair && size.width <= 707 { return max(346,min(485,size.height * 0.54)) }
        return max(277,min(405,size.height * 0.444))
    }

    @ViewBuilder private var matchingInfo: some View {
        let phrases = info.grammar?.phrases ?? []
        if !info.rescue.isEmpty {
            WordReview(info:info).id(info.serial)
        }
        if !info.spellingNote.isEmpty && !info.literal {
            VStack(alignment:.leading,spacing:4) {
                Label(l("指拼练习 · 仅示例词义","Fingerspelling · one word sense"),systemImage:"textformat.abc")
                    .font(.subheadline.weight(.semibold))
                Text(info.spellingNote).font(.callout)
                if app.language == .csl {
                    Text(l("多音字请核对读音。","Check the reading in context.")).font(.caption)
                }
            }.frame(maxWidth:.infinity,alignment:.leading).foregroundStyle(Color.dimInk)
                .tile(.wash,radius:15,inset:12).accessibilityIdentifier("spellingGuide")
        } else if info.literal || !info.changes.isEmpty || info.grammar?.outing != nil || !phrases.isEmpty {
            let meaning = info.grammar?.outing.flatMap(OutingMeaning.init(rawValue:))
            let choices = (info.grammar?.choices ?? []).compactMap(OutingMeaning.init(rawValue:))
            let canChoose = choices.count > 1 && meaning.map(choices.contains) == true
            VStack(alignment:.leading,spacing:4) {
                HStack {
                    if let meaning, !info.literal {
                        let heading = l == .es ? "Sentido aproximado" : l("近义练习","Closest meaning")
                        Text(canChoose ? heading : heading + " · " + meaning.title(l))
                            .font(.subheadline.bold()).fixedSize(horizontal:false,vertical:true)
                            .accessibilityIdentifier("outingMeaning")
                    } else if !info.literal && !phrases.isEmpty {
                        Text(l == .es ? "Por partes" : l("分段练习","Phrase by phrase"))
                            .font(.subheadline.bold()).accessibilityAddTraits(.isHeader)
                            .accessibilityIdentifier("phraseGuide")
                    } else {
                        Label(info.literal ? l("原句分词","Original lookup") : (info.grammar?.title(l) ?? l("词义匹配","Concept match")),
                              systemImage:info.literal ? "text.alignleft" : "arrow.triangle.branch")
                            .font(.subheadline.weight(.semibold))
                    }
                    Spacer()
                    Button(info.literal ? l("恢复匹配","Use matches") : l("查看原分词","Compare original")) {
                        app.player.send("literal")
                    }.font(.footnote.weight(.semibold)).frame(minHeight:44)
                        .accessibilityIdentifier("matchToggle")
                }
                if !info.literal {
                    if let meaning, canChoose {
                        OutingPicker(current:meaning,choices:choices,serial:info.serial)
                    }
                    if !phrases.isEmpty {
                        PhraseGuide(phrases:phrases).id(info.serial)
                    } else {
                        let summary = info.changes.map { item in
                            let target=l(item.zh,item.en)
                            return info.changes.count == 1 && item.from == info.query ? target : item.from + " → " + target
                        }.joined(separator:"  /  ")
                        Text(l == .es || meaning != nil ? info.tokens.map(\.label).joined(separator:" · ") : summary).font(.subheadline).foregroundStyle(Color.dimInk)
                            .fixedSize(horizontal:false,vertical:true).accessibilityIdentifier("matchSummary")
                        if meaning == nil {
                            Text(info.grammar?.tip(l,language:info.lang) ?? l("这段按词义练习，未核对整句语法。","Concept practice. Sentence grammar has not been verified."))
                                .font(.caption).foregroundStyle(Color.dimInk)
                        }
                    }
                    if let choice=MeaningChoice(info.query) {
                        Button { app.submit(choice.alternative) } label: {
                            Label(choice.weather ? l("改练「雨一直下」","Switch to continuing rain") : l("改练「你一直下来」","Switch to someone coming down"),
                                  systemImage:choice.weather ? "cloud.rain" : "person.fill")
                        }.frame(minHeight:44).font(.subheadline.bold()).accessibilityIdentifier("alternativeMeaning")
                    }
                    if info.grammar?.roles.contains("wish") == true && info.query.hasPrefix("我想") {
                        Button(l("这里指的是「我觉得」","I mean “I think”")) {
                            app.submit("我觉得"+String(info.query.dropFirst(2)))
                        }.font(.subheadline.bold()).frame(minHeight:44)
                            .accessibilityIdentifier("chooseThink")
                    }
                }
            }.foregroundStyle(Color.pine).tile(.mintWash,radius:15,inset:12)
        }
    }

    var composer: some View {
        @Bindable var model = app
        return HStack(spacing:6) {
            if !typeSize.isAccessibilitySize {
                Image(systemName:"magnifyingglass").font(.body.weight(.medium)).foregroundStyle(Color.dimInk)
            }
            TextField(l("输入中文或英文","Type a word or phrase"),text:$model.search,
                      axis:typeSize.isAccessibilitySize ? .vertical : .horizontal)
                .lineLimit(typeSize.isAccessibilitySize ? (typing ? 4 : 3) : 1)
                .focused($typing).font(.body.weight(.medium))
                .textInputAutocapitalization(.sentences).autocorrectionDisabled()
                .submitLabel(.search).onSubmit { start() }
                .accessibilityLabel(l("我想表达","What I want to say"))
                .accessibilityIdentifier("phrase")
                .onChange(of:typing) { _,new in if new { app.player.pause() } }
            if typing && !app.search.isEmpty {
                Button { app.search="" } label: { SquareIcon("xmark.circle.fill").foregroundStyle(Color.dimInk) }
                    .accessibilityLabel(l("清空","Clear")).accessibilityIdentifier("clearQuery")
            }
            Button(action:start) {
                Image(systemName:"arrow.right").font(.system(size:17,weight:.bold))
                    .frame(width:44,height:44).foregroundStyle(.white)
                    .background(Color.evergreen,in:RoundedRectangle(cornerRadius:14,style:.continuous))
            }
            .disabled(app.search.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty)
            .accessibilityLabel(l("开始学习","Study phrase")).accessibilityIdentifier("submit")
        }
        .buttonStyle(.plain)
        .padding(.leading,15).padding(.trailing,5).padding(.vertical,5)
        .background(Color.card,in:RoundedRectangle(cornerRadius:19,style:.continuous))
        .overlay(RoundedRectangle(cornerRadius:19,style:.continuous).stroke(typing ? Color.pine : Color.outline,lineWidth:1.3))
    }
    private func showToFriend(_ text:String) {
        let line=text.trimmingCharacters(in:.whitespacesAndNewlines)
        guard !line.isEmpty else { return }
        app.player.pause()
        typing=false
        card=TalkPad.Line(id:UUID(),byMe:true,text:line)
    }
    func start() {
        guard !app.search.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty else { return }
        typing=false
        app.submit(app.search)
    }
    var matches: some View {
        let results=app.library.search(app.search,language:app.language,limit:10)
        return VStack(spacing:4) {
            HStack {
                SectionHeading(l("找一句来练","Find a phrase"))
                if !app.search.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty {
                    Button { showToFriend(app.search) } label: {
                        SquareIcon("textformat.size").foregroundStyle(Color.pine)
                    }.accessibilityIdentifier("showDraft")
                    .accessibilityLabel(l("直接用大字展示输入内容","Show typed text without searching"))
                }
                Button(l("取消","Cancel")) { app.search=app.active.text;typing=false }
                    .frame(minHeight:44).accessibilityIdentifier("cancelSearch")
            }
            let hasText = !app.search.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty
            if hasText {
                Button(action:start) {
                    Label(l("练习我输入的原句","Practice what I typed"),systemImage:"play.circle.fill")
                        .frame(maxWidth:.infinity,alignment:.leading).frame(minHeight:44)
                        .font(.subheadline.bold()).foregroundStyle(Color.pine)
                }.accessibilityIdentifier("asTyped")
                if results.isEmpty {
                    Text(l("优先使用已学动作，生词可查看拼法或换个说法。","Use familiar signs first. Review spellings or rephrase unfamiliar terms."))
                        .smallHint().frame(maxWidth:.infinity,alignment:.leading)
                }
            }
            if !results.isEmpty {
                ForEach(results) { item in
                    EntryRow(entry:item,searchResult:true) { typing=false;app.study(item) }
                    Divider()
                }
            } else if !hasText {
                Text(l("可以直接输入一句话，或从这些例子开始。","Start with an example or type your own phrase."))
                    .smallHint().frame(maxWidth:.infinity,alignment:.leading).padding(.bottom,6)
                ForEach(app.library.list(app.language,.face).prefix(4)) { item in
                    EntryRow(entry:item) { typing=false;app.study(item) }
                }
            }
        }.tile()
    }
    var comparisonExamples: some View {
        VStack(alignment:.leading,spacing:6) {
            SectionHeading(l("换个语气试试","Try a different expression"))
            let pair=app.library.contrasts(in:app.language).first { pair in
                pair.contains { $0.id == app.active.entryID }
            }
            let base=app.library.list(app.language,.face).prefix(4)
            let suggestions=(pair ?? []) + base.filter { !(pair?.contains($0) ?? false) }
            ForEach(suggestions) { item in
                EntryRow(entry:item)
            }
        }.tile()
    }
}
struct LessonSequence: View {
    @Environment(Session.self) private var app
    var l: Interface { app.l }
    var info: FrameInfo { app.player.info }
    var body: some View {
        VStack(spacing:7) {
            HStack(spacing:10) {
                if info.canPlayAll {
                    Picker(l("练习模式","Practice mode"),selection:Binding(get:{info.whole},set:app.setMode)) {
                        Text(l("逐词练习","One sign")).tag(false)
                        Text(l("整句演示","Sentence")).tag(true)
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("mode")
                } else {
                    Text(info.partial ? l("练习已收录的词","Available signs") : l("单词练习","One sign"))
                        .font(.headline)
                    Spacer()
                }
                if info.tokens.count > 1 {
                    Text("\(info.current+1) / \(info.tokens.count)")
                        .font(.footnote.monospacedDigit()).foregroundStyle(Color.dimInk)
                }
                Button { app.markFavorite() } label: {
                    SquareIcon(app.activeSaved ? "bookmark.fill":"bookmark")
                        .foregroundStyle(Color.pine)
                }
                .accessibilityLabel(app.activeSaved ? l("取消收藏","Unsave") : l("收藏","Save"))
                .accessibilityIdentifier("save")
                .accessibilityAddTraits(app.activeSaved ? .isSelected : [])
            }
            if info.tokens.count > 1 {
            ScrollViewReader { scroll in
                ScrollView(.horizontal) {
                    HStack(spacing:8) {
                        ForEach(info.tokens.indices,id:\.self) { idx in
                            let token = info.tokens[idx]
                            Button { app.inspect("word",index:idx) } label: {
                                HStack(spacing:5) {
                                    if token.id.isEmpty { Image(systemName:"questionmark.circle") }
                                    if token.spelled || token.id.contains("@") { Image(systemName:"textformat.abc") }
                                    if let grammar=info.grammar {
                                        VStack(spacing:2) {
                                            Text(grammar.role(idx,app.l)).font(.caption2).opacity(0.88)
                                            Text(token.label)
                                        }
                                    } else { Text(token.label) }
                                }
                                .tagLook(selected:token.selected)
                            }.id(idx).accessibilityIdentifier("token.\(idx)")
                            .disabled(token.id.isEmpty).accessibilityAddTraits(token.selected ? .isSelected : [])
                        }
                    }
                }.scrollIndicators(.hidden)
                    .onChange(of:info.current,initial:true) { _,i in scroll.scrollTo(i,anchor:.center) }
            }
            }
            if info.whole && info.tokens.count>1 {
                HStack {
                    ClipPicker(spelling:false)
                    Spacer(minLength:5)
                    if info.transition {
                        Button(l("结束","End")) { app.player.press("join") }.accessibilityIdentifier("endTransition")
                    }
                }
            }
        }
        .tile(radius:20,inset:12)
    }
}
struct FaceLesson: View {
    @Environment(Session.self) private var app
    let cue: FaceHint
    private var l: Interface { app.l }
    var body: some View {
        VStack(alignment:.leading,spacing:9) {
            HStack(spacing:6) {
                Image(systemName:"face.smiling").font(.headline)
                Text(l("表情提示","Face cue")).font(.subheadline.bold())
                Spacer()
                Text(cue.when).font(.caption.weight(.semibold)).accessibilityIdentifier("cueWhen")
            }.foregroundStyle(Color.pine)
            Text(cue.title).font(.title3.bold()).accessibilityIdentifier("cueTitle")
            Text(cue.note).font(.subheadline).foregroundStyle(Color.dimInk).fixedSize(horizontal:false,vertical:true)
            if let source=CueAttribution.source(for:cue.kind, language:app.language) {
                Link(destination:source.url) {
                    Label(source.title,systemImage:"arrow.up.right.square")
                        .font(.caption.weight(.medium)).frame(minHeight:40)
                }.accessibilityHint(l("打开外部教学资料，需要联网。","External reference. Internet required."))
            }
            if cue.hasTiming {
                Button { app.inspect("cue") } label: {
                    Label(l("定位到表情动作","Jump to this cue"), systemImage:"scope")
                        .font(.subheadline.bold()).frame(minHeight:44)
                }.accessibilityIdentifier("cueJump")
            }
        }.frame(maxWidth:.infinity,alignment:.leading)
        .tile(cue.active ? .mintWash : .card)
    }
}
struct LessonSteps: View {
    @Environment(Session.self) private var app
    var body: some View {
        let info = app.player.info
        VStack(alignment:.leading,spacing:8) {
            SectionHeading(app.l("拆解动作","Step by step"),info.word)
            ForEach(info.steps.indices,id:\.self) { i in
                let part=info.steps[i]
                Button { app.inspect("part",index:i) } label: {
                    HStack(alignment:.top,spacing:12) {
                        Text(String(format:"%02d",i+1)).font(.caption.bold().monospacedDigit())
                            .frame(width:32,height:32)
                            .foregroundStyle(part.selected ? Color.white : Color.pine)
                            .background(part.selected ? Color.evergreen : Color.wash,in:Circle())
                        VStack(alignment:.leading,spacing:5) {
                            Text(part.title).font(.subheadline.bold()).foregroundStyle(Color.ink)
                            Text(part.note).smallHint()
                        }
                        Spacer(minLength:0)
                    }
                    .multilineTextAlignment(.leading)
                    .padding(10)
                    .background(part.selected ? Color.mintWash : .clear,in:RoundedRectangle(cornerRadius:14))
                }
                .buttonStyle(.plain).accessibilityAddTraits(part.selected ? .isSelected : [])
                .accessibilityIdentifier("part.\(i)")
            }
        }.tile()
    }
}



struct Assessment: View {
    @Environment(Session.self) private var app
    @Environment(\.dynamicTypeSize) private var size
    @State private var previous: SavedLesson?
    @State private var recorded: SavedLesson?
    private var l: Interface { app.l }
    private var current: SavedLesson? { app.profile.saved.first { $0.id==app.active.id } }

    var body: some View {
        VStack(alignment:.leading,spacing:12) {
            if let recorded, current?.lastReview == recorded.lastReview {
                HStack(alignment:.top) {
                    Label(recorded.level==0 ? l("已加入待练","Ready to retry") : l("已记录","Practice saved"),
                          systemImage:"checkmark.circle.fill")
                        .font(.headline).foregroundStyle(Color.pine)
                    Spacer()
                    Button(l("撤销","Undo")) {
                        app.undoReview(of:app.active,previous:previous,recorded:recorded)
                        self.recorded=nil
                    }.accessibilityIdentifier("undoGrade").frame(minHeight:44)
                }
                if recorded.level>0 {
                    Text(l("下次复习 ","Next review ") + recorded.due.formatted(.dateTime.month().day().hour().minute().locale(l.locale)))
                        .smallHint().accessibilityIdentifier("reviewDate")
                }
                if let next=app.due.first(where:{$0.id != app.active.id}) {
                    Button { app.run(next.lesson,camera:.face) } label: {
                        Label(l("下一条待练","Next review"),systemImage:"arrow.right")
                    }.buttonStyle(SolidButton()).accessibilityIdentifier("nextDue")
                } else {
                    Button(l("查看复习","Go to review")) { app.tab = .review }
                        .frame(minHeight:44).accessibilityIdentifier("seeReviews")
                }
            } else {
                SectionHeading(l("自己能做出来吗？","Can you sign it on your own?"))
                let row = size >= .xxLarge ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout())
                row {
                    Button(l("还要再练","Practice again")) { grade(false) }
                        .frame(maxWidth:.infinity,minHeight:48)
                        .background(Color.wash,in:RoundedRectangle(cornerRadius:15)).accessibilityIdentifier("gradeAgain")
                    Button(l("我学会了","Got it")) { grade(true) }.buttonStyle(SolidButton()).accessibilityIdentifier("gradeGood")
                }.font(.subheadline.bold())
                if let date=current?.due, current?.lastReview != nil, date > .now {
                    Text(l("提前练习不会推迟下次复习。","Practicing early keeps your current review date.")).smallHint()
                }
            }
        }
        .tile()
    }
    func grade(_ good: Bool) {
        guard recorded == nil || current?.lastReview != recorded?.lastReview else { return }
        previous=current
        app.rate(app.active,good:good)
        recorded=current
    }
}

struct LiveCue: View {
    @Environment(Session.self) private var app
    @State private var showDetail = false
    @Environment(\.dynamicTypeSize) private var typeSize
    let cue: FaceHint
    var l: Interface { app.l }
    var body: some View {
        Button {
            if cue.hasTiming { app.player.send("cue") }
            else { app.player.pause();showDetail=true }
        } label: {
            HStack(spacing:10) {
                if !typeSize.isAccessibilitySize {
                    Image(systemName:cue.active ? "face.smiling.fill" : "face.smiling")
                        .font(.title3)
                }
                VStack(alignment:.leading,spacing:2) {
                    Text(cue.title).font(.subheadline.bold())
                    Text(cue.when).font(.caption.weight(.medium)).foregroundStyle(Color.dimInk)
                }
                Spacer(minLength:4)
                HStack(spacing:5) {
                    if !typeSize.isAccessibilitySize {
                        Text(cue.hasTiming ? l("定位","Jump") : l("说明","About")).font(.caption.bold())
                    }
                    Image(systemName:cue.hasTiming ? "scope":"info.circle")
                        .font(.subheadline.weight(.medium))
                }
                .fixedSize()
            }
            .multilineTextAlignment(.leading)
            .foregroundStyle(Color.pine)
            .frame(minHeight:44)
            .padding(.horizontal,14).padding(.vertical,5)
            .background(cue.active ? Color.mintWash : Color.wash,in:RoundedRectangle(cornerRadius:16))
        }.buttonStyle(.plain)
        .accessibilityIdentifier("liveCue")
        .accessibilityLabel(cue.title + " · " + cue.when)
        .accessibilityHint(cue.hasTiming ? l("定位并暂停到表情动作","Jump directly to this cue and pause") : l("查看说明","About the guide"))
        .sheet(isPresented:$showDetail) {
            NavigationStack {
                ScrollView {
                    FaceLesson(cue:cue).padding()
                    Text(l("表情由规则推断，仅供练习。重要表达请和熟练的手语使用者确认。","Cues are rule-based. Check important meanings with a fluent signer."))
                        .smallHint().padding(.horizontal)
                }.background(Color.paper)
                .navigationTitle(l("表情说明","About this cue")).navigationBarTitleDisplayMode(.inline)
                .toolbar { Button(l("完成","Done")) { showDetail=false } }
            }.presentationDetents([.medium,.large])
        }
    }
}

struct CurrentStep: View {
    @Environment(Session.self) private var app
    var body: some View {
        let steps=app.player.info.steps
        if let index=steps.firstIndex(where:\.selected) {
            HStack(spacing:8) {
                Text(steps[index].title).font(.subheadline.bold()).frame(maxWidth:.infinity,alignment:.leading)
                ForEach(steps.indices,id:\.self) { i in
                    Button { app.player.send("part",["index":i]) } label: {
                        Text("\(i+1)").font(.subheadline.weight(.semibold))
                            .foregroundStyle(index==i ? Color.white : Color.pine)
                            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                            .frame(width:31,height:31)
                            .background(index==i ? Color.evergreen : Color.card,in:Circle())
                            .frame(width:44,height:44)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel(steps[i].title)
                    .accessibilityHint(steps[i].note)
                    .accessibilityIdentifier("jump.\(i)")
                    .accessibilityAddTraits(index==i ? .isSelected : [])
                }
            }
            .padding(.leading,15).padding(.trailing,6).padding(.vertical,5)
            .background(Color.mintWash,in:RoundedRectangle(cornerRadius:16))
        }
    }
}
struct SpellingLab: View {
    @Environment(Session.self) private var app
    var l: Interface { app.l }
    var body: some View {
        let p=app.player
        HStack(spacing:10) {
            Image(systemName:"textformat.abc").font(.title3)
            VStack(alignment:.leading,spacing:2) {
                if p.info.lang == .asl, let item = p.info.rescue.first(where: { $0.mode == "pinyin" }) {
                    Text(l == .es ? "Solo pinyin · comprueba el significado" : l("含拼音，请先核对词义","Includes pinyin · check meaning")).font(.subheadline.bold())
                    Text(item.source + " → " + item.value).font(.caption)
                } else {
                    Text(l("含指拼","Includes spelling")).font(.subheadline.bold())
                    Text(l("选一段半速循环","Loop a word at ½ speed")).font(.caption)
                }
            }
            Spacer()
            if p.info.transition {
                Button(l("退出片段","End clip")) { p.press("join") }.accessibilityIdentifier("exitExcerpt").frame(minHeight:44)
            } else {
                ClipPicker(spelling:true)
            }
        }.font(.subheadline.bold()).foregroundStyle(Color.amber)
            .padding(.horizontal,14).padding(.vertical,5)
            .background(Color.amberWash,in:RoundedRectangle(cornerRadius:15))
    }
}

// A playing phrase can change its current word while a system menu is tracking a tap.
// Capture the available clips first. Resolve the user's choice only after dismissal.
private struct ClipPicker: View {
    struct Options: Identifiable {
        let id: Int
        let labels: [String]
    }
    @Environment(Session.self) private var app
    @Environment(\.dynamicTypeSize) private var typeSize
    let spelling: Bool
    @State private var options: Options?
    @State private var selection: (Int,Int)?
    private var l: Interface { app.l }
    private var title: String {
        spelling ? l("选择指拼词","Choose a word") : l("专练词间衔接","Practice transitions")
    }
    var body: some View {
        Button {
            let frame=app.player.info
            let names=spelling ? frame.loops.map(\.label) :
                zip(frame.tokens,frame.tokens.dropFirst()).map { $0.label+" → "+$1.label }
            guard frame.available, frame.serial==app.player.requested, !names.isEmpty else { return }
            app.player.pause()
            selection=nil
            options=Options(id:frame.serial,labels:names)
        } label: {
            if spelling {
                HStack(spacing:6) {
                    Text(l("选词","Word"))
                    Image(systemName:"chevron.down").font(.caption.bold())
                }.frame(minWidth:44,minHeight:44)
            } else {
                Label(title,systemImage:"arrow.left.arrow.right")
                    .font(.subheadline.weight(.medium)).frame(minHeight:44)
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(spelling ? "spellMenu":"transition")
        .accessibilityLabel(title)
        .sheet(item:$options,onDismiss:playSelection) { sheet in
            NavigationStack {
                List {
                    Section {
                        ForEach(sheet.labels.indices,id:\.self) { i in
                            Button {
                                selection=(sheet.id,i)
                                options=nil
                            } label: {
                                HStack(spacing:12) {
                                    Text(String(format:"%02d",i+1))
                                        .font(.subheadline.monospacedDigit().bold())
                                        .foregroundStyle(Color.dimInk)
                                        .accessibilityHidden(true)
                                    Text(sheet.labels[i]).font(.body.weight(.semibold))
                                        .foregroundStyle(Color.ink)
                                    Spacer()
                                    Image(systemName:"play.circle.fill").font(.title2).foregroundStyle(Color.pine)
                                        .accessibilityHidden(true)
                                }
                                .frame(minHeight:44).contentShape(Rectangle())
                            }
                            .accessibilityLabel(sheet.labels[i])
                            .accessibilityIdentifier((spelling ? "spell.":"boundary.")+String(i))
                        }
                    } header: {
                        Text(spelling ? l("只循环这个词，速度 0.5×","Loop just this word at ½ speed") :
                                l("半速对照相邻的两个动作","Compare adjacent signs at ½ speed"))
                            .textCase(nil).font(.subheadline).foregroundStyle(Color.dimInk)
                    }
                }
                .scrollContentBackground(.hidden).background(Color.paper)
                .navigationTitle(title).navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement:.cancellationAction) {
                        Button(l("取消","Cancel")) { options=nil }.accessibilityIdentifier("clipCancel")
                    }
                }
            }
            .presentationDetents(typeSize.isAccessibilitySize ? [.large] : [.medium,.large])
            .presentationDragIndicator(.visible)
            .tint(Color.pine)
        }
    }
    private func playSelection() {
        defer { selection=nil }
        guard let (serial,index)=selection,
              app.player.state == .ready, app.tab == .learn, app.quiz == nil,
              app.player.requested==serial,app.player.info.serial==serial else { return }
        app.inspect(spelling ? "spell" : "join",index:index)
    }
}

private struct PhraseGuide: View {
    @Environment(Session.self) private var app
    let phrases: [LessonPhrase]
    private var l: Interface { app.l }

    var body: some View {
        let info = app.player.info
        let current = info.current
        let active = phrases.firstIndex { $0.start <= current && current < $0.end }
        ScrollViewReader { scroll in
            ScrollView(.horizontal,showsIndicators:false) {
                HStack(spacing:8) {
                    ForEach(phrases.indices,id:\.self) { index in
                        let phrase = phrases[index]
                        let gloss = phrase.meaning(l)
                        let showSource = phrase.source.localizedCaseInsensitiveCompare(gloss) != .orderedSame
                        let selected = index == active
                        Button {
                            app.player.send("word",["index":phrase.start])
                        } label: {
                            VStack(alignment:.leading,spacing:3) {
                                if showSource {
                                    Text(phrase.source).font(.caption.weight(.medium))
                                }
                                Text(gloss).font(.subheadline.bold())
                            }
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth:230,alignment:.leading)
                            .fixedSize(horizontal:false,vertical:true)
                            .padding(.horizontal,12).padding(.vertical,7)
                            .frame(minWidth:44,minHeight:44)
                            .foregroundStyle(selected ? Color.white : Color.pine)
                            .background(selected ? Color.evergreen : Color.card,in:RoundedRectangle(cornerRadius:12))
                        }
                        .buttonStyle(.plain)
                        .disabled(!info.tokens.indices.contains(phrase.start) || info.tokens[phrase.start].id.isEmpty)
                        .accessibilityLabel(showSource ? phrase.source + " → " + gloss : gloss)
                        .accessibilityHint(l == .es ? "Ir a la primera seña de esta parte" : l("跳到这段的第一个动作","Jump to the first sign in this phrase"))
                        .accessibilityAddTraits(selected ? .isSelected : [])
                        .accessibilityIdentifier("phrase.\(index)")
                        .id(index)
                    }
                }
            }
            .onChange(of:active,initial:true) { _,index in
                if let index { scroll.scrollTo(index,anchor:.center) }
            }
        }
        Text(l == .es ? "Las señas son aproximadas. Toca una parte para ir a su primera seña." :
                l("这里用意思相近的手势练习。点按短语可跳到对应动作。","The signs approximate each phrase’s meaning. Tap a phrase to jump to its first sign."))
            .font(.caption).foregroundStyle(Color.dimInk).fixedSize(horizontal:false,vertical:true)
    }
}

private struct OutingPicker: View {
    @Environment(Session.self) private var app
    let current: OutingMeaning
    let choices: [OutingMeaning]
    let serial: Int

    var body: some View {
        ViewThatFits(in:.horizontal) {
            HStack(spacing:6) { buttons }.fixedSize(horizontal:true,vertical:false)
            VStack(alignment:.leading,spacing:4) { buttons }
        }
    }

    private var buttons: some View {
        ForEach(choices,id:\.rawValue) { meaning in
            let selected = meaning == current
            Button { app.selectOuting(meaning.rawValue,serial:serial) } label: {
                HStack(spacing:5) {
                    if selected { Image(systemName:"checkmark").accessibilityHidden(true) }
                    Text(meaning.title(app.l)).fixedSize(horizontal:false,vertical:true)
                }
                .font(.subheadline.weight(.semibold)).padding(.horizontal,12).padding(.vertical,7)
                .frame(minHeight:44).foregroundStyle(selected ? Color.white : Color.pine)
                .background(selected ? Color.evergreen : Color.card,in:RoundedRectangle(cornerRadius:12))
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(selected ? .isSelected : [])
            .accessibilityIdentifier("outing."+meaning.rawValue)
        }
    }
}

private extension LessonGrammar {
    func title(_ l:Interface) -> String {
        switch kind {
        case "wh": l("问具体信息","Asking for details")
        case "polar": l("是非问句","Yes/no question")
        case "negative": l("否定范围","What is negated")
        case "wish": l("表达愿望","Making a wish")
        case "weather": l("天气变化","Weather")
        case "time": l("先交代时间","Time first")
        default: l("日常句型","Practice pattern")
        }
    }

    func role(_ index:Int, _ l:Interface) -> String {
        guard roles.indices.contains(index) else { return "" }
        switch roles[index] {
        case "person": return l("谁","Who")
        case "wish": return l("愿望","Wish")
        case "denial": return l("否定","Negative")
        case "event": return l("事件","Event")
        case "aspect": return l("变化","Change")
        case "time": return l("时间","When")
        case "intent": return l("意向","Intent")
        case "action": return l("动作","Action")
        case "quality": return l("特征","Detail")
        case "goal": return l("目的地","Goal")
        case "topic": return l == .es ? "Tema" : l("话题","Topic")
        case "company": return l("一起","Together")
        case "question": return l("疑问","Ask")
        default: return l("对象","What")
        }
    }

    func tip(_ l:Interface, language: SignLanguage) -> String {
        switch kind {
        case "wh":
            return language == .asl
                ? l("这里把疑问词留到最后，打出它时试着微微收眉。","Here the question word comes last. Try furrowing your brows on it.")
                : l("这句把要问的信息留到末尾。留意目光和对方的反应。","Here the question word comes last. Watch the other signer’s gaze and response.")
        case "polar":
            return language == .asl
                ? l("这句在等对方回答是或否。试着在句尾抬眉。","This asks for yes or no. Try raising your brows toward the end.")
                : l("这句在等对方确认。没有手动疑问标记时，可留意贯穿问句的扬眉。","Look for confirmation. Without a manual question marker you may see raised brows throughout.")
        case "negative":
            if let index=roles.firstIndex(of:"denial"),roles.indices.contains(index+1) {
                if roles[index+1] == "wish" { return l("这里否定的是愿望本身，请和后面事件的否定分开练习。","The wish itself is negated, separately from the event.") }
                if roles[index+1] == "event" { return l("这里否定的是后面的事件，愿望本身是肯定的。","The event is negated. The wish itself is positive.") }
            }
            return l("先找出被否定的意思，再配合表情练习。","Find the idea being negated, then practise the expression.")
        case "wish", "weather":
            if roles.contains("aspect") && roles.contains("action") {
                return l("先观察动作方向，再练表示持续的部分。","Follow the direction, then practise the sign for continuing.")
            }
            if roles.contains("aspect") { return l("看最后一个动作，分辨是持续还是停止。","Watch the final sign for continuing or stopping.") }
            if roles.contains("wish") { return l("先分清愿望和事件，再把动作连起来。","Separate the wish from the event, then connect the signs.") }
            return l("先确定时间，再描述天气。","Set the time, then describe the weather.")
        default:
            if roles.contains("goal") { return l("先认出目的地和移动方向，再连起来练。","Identify the goal and direction, then connect the signs.") }
            if roles.contains("time") { return l("先定时间，再看谁要做什么。","Set the time, then watch who does what.") }
            return l("观察每个动作在句中的作用，再连起来练。","Notice each sign’s role, then practise the sequence.")
        }
    }
}


// Ask before switching a personal subject to a weather event. Never infer
// rain from a single character such as 下 in 下班 or 写下来.
struct MeaningChoice {
    let alternative: String
    let weather: Bool
    init?(_ text:String) {
        let s=Interface.simplified(text).filter { !$0.isWhitespace }
        if s.range(of:#"^((我)?(希望|盼望|期盼))?(可以|能)?(不停[的地]?|一直|继续|持续)下[。！.!]?$"#,options:.regularExpression) != nil {
            let lead=s.range(of:#"^((我)?(希望|盼望|期盼))"#,options:.regularExpression)?.upperBound ?? s.startIndex
            weather=true
            alternative=String(s[..<lead])+"雨"+String(s[lead...])
            return
        }
        guard s.range(of:#"^(我)?(希望|盼望|期盼)(你|妳|雨)(可以|能)?(不停[的地]?|一直|继续|持续)下[来去]?[。！.!]?$"#,options:.regularExpression) != nil else { return nil }
        weather=s.contains("你") || s.contains("妳")
        let base=s.trimmingCharacters(in:.punctuationCharacters)
        let suffix=base.hasSuffix("下来") || base.hasSuffix("下去")
        let root=suffix ? String(base.dropLast()) : base
        alternative=weather ? root.replacingOccurrences(of:"你",with:"雨").replacingOccurrences(of:"妳",with:"雨") : root.replacingOccurrences(of:"雨",with:"你")+"来"
    }
}

private struct WordReview: View {
    @Environment(Session.self) private var app
    let info: FrameInfo
    @State private var editing=false
    @State private var draft=""
    private var l: Interface { app.l }
    private func title(_ mode:String) -> String {
        switch mode {
        case "gloss": return l("英文释义指拼","English spelling suggestion")
        case "pinyin": return l("拼音指拼 · 请核对读音","Pinyin spelling · check the reading")
        case "text": return l("保留为文字","Kept as text")
        default: return l("字母指拼","Letter spelling")
        }
    }
    private var prompts: [String] {
        var seen=Set<String>()
        return info.rescue.compactMap { item in
            let line=item.source+(item.value.isEmpty ? "" : " → "+item.value)
            return seen.insert(line).inserted ? title(item.mode)+"   "+line : nil
        }
    }
    var body: some View {
        VStack(alignment:.leading,spacing:5) {
            HStack {
                Label(l("核对用词","Review words"),systemImage:"textformat.abc").font(.subheadline.bold())
                Spacer()
                Button(l("换个说法","Rephrase")) { app.player.pause();draft=info.query;editing=true }
                    .frame(minHeight:44).font(.subheadline.bold()).accessibilityIdentifier("revisePhrase")
            }
            Text(prompts.first ?? "").font(.callout).textSelection(.enabled)
                .fixedSize(horizontal:false,vertical:true).accessibilityIdentifier("firstSupport")
            if prompts.count>1 {
                DisclosureGroup(l("查看其余词语","Show other words")) {
                    ForEach(prompts.dropFirst(),id:\.self) { line in
                        Text(line).font(.callout).frame(maxWidth:.infinity,alignment:.leading).textSelection(.enabled)
                    }
                }.font(.subheadline)
            }
            if info.rescue.contains(where:{$0.mode != "text"}) {
                Text(l("指拼只练拼法，整句语法和词义需核对。","Fingerspelling shows letters. Check the meaning and sentence structure."))
                    .font(.caption).foregroundStyle(Color.dimInk)
            }
        }
        .frame(maxWidth:.infinity,alignment:.leading).foregroundStyle(Color.pine).tile(.mintWash,radius:15,inset:12)
        .alert(l("换个说法","Rephrase"),isPresented:$editing) {
            TextField(l("练习内容","Practice phrase"),text:$draft).autocorrectionDisabled()
            Button(l("重新练习","Practise again")) { app.submit(draft) }
                .disabled(draft.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty)
            Button(l("取消","Cancel"),role:.cancel) {}
        } message: {
            Text(l("可以换成近义词，或用字母写出名字的读音。","Try another word or type the name as you would spell it."))
        }
    }
}
