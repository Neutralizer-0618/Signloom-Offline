import SwiftUI

struct Conversation: View {
    @Environment(Session.self) private var app
    @Environment(\.dynamicTypeSize) private var size
    @State private var pad=TalkPad()
    @State private var card: TalkPad.Line?
    @State private var wantsKeyboard=false
    @State private var confirmClear=false
    @FocusState private var typing: Bool
    private var l: Interface { app.l }

    var body: some View {
        ScrollViewReader { scroll in
            ScrollView {
                VStack(alignment:.leading,spacing:14) {
                    HStack {
                        Text(l("面对面交流","Talk")).font(.title.bold()).accessibilityAddTraits(.isHeader)
                        Spacer()
                        if !pad.lines.isEmpty || pad.hasDraft {
                            Button {
                                typing=false
                                confirmClear=true
                            } label: { Label(l("结束","End"),systemImage:"trash").font(.subheadline.weight(.medium)) }
                                .accessibilityLabel(l("结束并清空对话","End and clear chat"))
                                .frame(minHeight:44).accessibilityIdentifier("endChat")
                        } else {
                            Button { app.open(.settings) } label: { SquareIcon("slider.horizontal.3") }
                                .accessibilityLabel(l("设置","Settings")).accessibilityIdentifier("settings")
                        }
                    }.id("talkTop")
                    if !typing {
                        Label(l("打字或选短句，再给对方看。仅在这里暂留最近 12 句。","Type or pick a phrase to show. Only the last 12 lines stay here temporarily."),
                              systemImage:"lock").smallHint()
                    }
                    if let last=pad.lines.first {
                        recent(last,first:true)
                    }
                    VStack(alignment:.leading,spacing:8) {
                        HStack {
                            Button { pad.switchSpeaker() } label: {
                                Label(pad.byMe ? l("我来写","My turn") : l("朋友来写","Friend’s turn"),
                                      systemImage:"arrow.left.arrow.right")
                                    .font(.subheadline.weight(.semibold)).frame(minHeight:44)
                            }
                            .accessibilityIdentifier("speaker")
                            .accessibilityHint(l("切换写字的人","Change who is typing"))
                            Spacer()
                            if !pad.message.isEmpty {
                                Button(l("清空","Clear")) { pad.message="" }.font(.subheadline).frame(minHeight:44)
                                    .accessibilityIdentifier("clearDraft")
                            }
                        }
                        TextField(l("把想说的话写在这里","Type a message"),text:$pad.message,axis:.vertical)
                            .font(.title3.weight(.medium)).lineLimit(typing ? 2...5 : 3...6)
                            .focused($typing).autocorrectionDisabled().privacySensitive()
                            .accessibilityLabel(l("聊天内容","Message"))
                            .accessibilityIdentifier("message")
                        let layout = size.isAccessibilitySize ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout(spacing:16))
                        layout {
                            Button { practice(pad.trimmed) } label: {
                                Text(l("学这句","Practice")).font(.subheadline.bold()).frame(minHeight:44)
                            }.accessibilityIdentifier("learnMessage")
                            Button {
                                typing=false
                                card=pad.show()
                            } label: {
                                Label(l("给对方看","Show message"),systemImage:"textformat.size")
                            }.buttonStyle(SolidButton()).accessibilityIdentifier("showMessage")
                        }
                        .disabled(pad.trimmed.isEmpty)
                    }.tile().id("composer")
                    if !typing && !pad.lines.isEmpty {
                        Text(l("点已发的句子可再次放大。只有主动收藏或自评才会加入学习记录。",
                               "Tap any line to enlarge it. Only saving or rating a phrase adds it to your learning record.")).smallHint()
                        ForEach(pad.lines.dropFirst()) { line in recent(line,first:false) }
                    }
                    if pad.trimmed.isEmpty && !typing {
                        SectionHeading(l("常用短句","Quick phrases"))
                        ForEach(common.indices,id:\.self) { i in
                            Button {
                                pad.message=common[i]
                                scroll.scrollTo("composer",anchor:.center)
                            } label: {
                                HStack {
                                    Text(common[i]).multilineTextAlignment(.leading)
                                    Spacer()
                                    Image(systemName:"arrow.up.left").font(.subheadline)
                                }.tile(radius:15,inset:14)
                            }.buttonStyle(.plain).accessibilityIdentifier("quick.\(i)")
                        }
                    }
                }.padding(.top,4).groupedPage()
            }
            .scrollDismissesKeyboard(.immediately)
            .onChange(of:typing) { _,editing in
                if editing { scroll.scrollTo("composer",anchor:.bottom) }
            }
            .background(Color.paper.ignoresSafeArea())
            .fullScreenCover(item:$card,onDismiss:{
                if wantsKeyboard { wantsKeyboard=false; typing=true }
                else { scroll.scrollTo("talkTop",anchor:.top) }
            }) { line in
                MessageBoard(line:line,l:l) {
                    pad.reply(to:line)
                    wantsKeyboard=true
                    card=nil
                }.tint(Color.pine)
            }
            .confirmationDialog(l("清空本次对话和草稿？","Clear this conversation and draft?"),isPresented:$confirmClear,titleVisibility:.visible) {
                Button(l("结束对话","End conversation"),role:.destructive) { pad.end() }
                    .accessibilityIdentifier("confirmEndChat")
                Button(l("取消","Cancel"),role:.cancel) {}
            }
            .onChange(of:app.tab,initial:true) { _,tab in
                if tab != .talk { typing=false; return }
                if let request=app.replyRequest {
                    pad.reply(to:request)
                    app.replyRequest=nil
                    typing=true
                }
            }
        }
        .privateBoard()
    }

    func recent(_ line:TalkPad.Line,first:Bool) -> some View {
        Button { card=line } label: {
            HStack {
                VStack(alignment:.leading,spacing:5) {
                    Text(line.byMe ? l("我","Me") : l("朋友","Friend"))
                        .font(.caption.bold()).foregroundStyle(Color.pine)
                    Text(line.text).lineLimit(first ? 4 : 2).font(.body.weight(.medium))
                        .multilineTextAlignment(.leading).privacySensitive()
                        .accessibilityIdentifier(first ? "lastMessage":"priorMessage")
                }
                Spacer()
                Image(systemName:"arrow.up.left.and.arrow.down.right")
                    .font(.subheadline).foregroundStyle(Color.pine)
            }
            .tile(line.byMe ? .mintWash : .card,radius:17,inset:14)
        }.buttonStyle(.plain).accessibilityIdentifier(first ? "lastLine":"earlierLine")
    }
    func practice(_ text: String) {
        guard !text.isEmpty else { return }
        typing=false
        app.run(Study(app.language,text),remember:false)
    }
    var common:[String] {
        [l("你更喜欢怎么交流？","How would you like to communicate?"),
         l("我们可以打字交流。","We can type to each other."),
         l("我正在学手语。","I'm learning to sign."),
         l("请再慢一点。","A little slower, please."),
         l("可以再示范一次吗？","Could you show me again?"),
         l("今晚一起吃饭吗？","Want to get dinner tonight?")]
    }
}

struct MessageBoard: View {
    let line: TalkPad.Line
    let l: Interface
    let reply: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var flip=false
    @ScaledMetric private var fontSize: CGFloat = 46
    var body: some View {
        VStack(spacing:14) {
            HStack {
                Button { dismiss() } label: { SquareIcon("xmark") }
                    .accessibilityLabel(l("关闭","Close")).accessibilityIdentifier("closeBoard")
                Spacer()
                Button { flip.toggle() } label: {
                    Label(flip ? l("转回来","Turn back") : l("转向对方","Rotate"),systemImage:"arrow.triangle.2.circlepath")
                        .font(.subheadline.weight(.semibold)).frame(minHeight:44)
                }.accessibilityIdentifier("rotateBoard").accessibilityAddTraits(flip ? .isSelected : [])
            }
            GeometryReader { area in
                ScrollView {
                    Text(line.text).font(.system(size:min(79,fontSize),weight:.semibold,design:.rounded))
                        .foregroundStyle(Color.ink).padding(.vertical,16)
                        .frame(maxWidth:.infinity,minHeight:area.size.height,alignment:.leading)
                        .accessibilityIdentifier("boardText").privacySensitive()
                }
            }
            Button(l("写回复","Write a reply"),action:reply).buttonStyle(SolidButton())
                .accessibilityIdentifier("reply")
        }
        .padding(.horizontal,24).padding(.vertical,12)
        .rotationEffect(.degrees(flip ? 180 : 0))
        .background(Color.paper.ignoresSafeArea())
        .privateBoard()
    }
}

private struct BoardPrivacy: ViewModifier {
    @Environment(\.scenePhase) private var phase
    func body(content:Content) -> some View {
        content.overlay {
            if phase != .active {
                ZStack { Color.paper.ignoresSafeArea(); BrandMark(size:68) }
            }
        }
    }
}
extension View {
    func privateBoard() -> some View { modifier(BoardPrivacy()) }
}
