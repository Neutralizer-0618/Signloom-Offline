import SwiftUI

struct DialogueGuide: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(Session.self) private var app
    let group: String?
    private var l: Interface { app.l }
    var body: some View {
        let journey=app.path(in:group)
        let count=journey.filter(app.isComplete).count
        let next=app.upcoming(in:journey)
        if let start=next ?? journey.first {
            Button { app.beginTurn(start,reply:false) } label: {
                VStack(alignment:.leading,spacing:12) {
                    let stacked=typeSize.isAccessibilitySize
                    let details=stacked ? AnyLayout(VStackLayout(alignment:.leading,spacing:4)) :
                        AnyLayout(HStackLayout(alignment:.firstTextBaseline))
                    details {
                        Group {
                            if stacked { Text(l("双人对话练习","Practice both roles")) }
                            else { Label(l("双人对话练习","Practice both roles"),systemImage:"bubble.left.and.bubble.right.fill") }
                        }.font(.subheadline.bold()).foregroundStyle(Color.leaf)
                            .fixedSize(horizontal:false,vertical:true)
                        if !stacked { Spacer(minLength:6) }
                        Text("\(count) / \(journey.count)").monospacedDigit().font(.subheadline.bold())
                            .lineLimit(1).minimumScaleFactor(0.8)
                            .accessibilityIdentifier("dialogueProgress")
                    }
                    ProgressView(value:Double(count),total:Double(journey.count))
                        .tint(Color.leaf).background(.white.opacity(0.14),in:Capsule())
                    Text(start.question.title(l)).font(.title3.bold())
                        .fixedSize(horizontal:false,vertical:true)
                    HStack {
                        Text(next == nil ? l("本组已练完，重新练习","All done. Practice again") :
                                l("先看对方，再练回答","Watch your friend, then reply")).font(.subheadline.weight(.medium))
                        Spacer(minLength:4)
                        Image(systemName:"arrow.right").font(.system(size:16,weight:.bold))
                            .foregroundStyle(Color.deep).frame(width:34,height:34).background(Color.leaf,in:Circle())
                    }
                }
                .foregroundStyle(.white).multilineTextAlignment(.leading)
                .padding(19).frame(maxWidth:.infinity)
                .background(Color.deep,in:RoundedRectangle(cornerRadius:24,style:.continuous))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("startDialogue")
            .accessibilityValue("\(count) / \(journey.count)")
        }
    }
}

struct RolePractice: View {
    @Environment(Session.self) private var app
    @Environment(\.dynamicTypeSize) private var textSize
    let pair: Dialogue
    private var l: Interface { app.l }
    private var reply: Bool { app.active.entryID==pair.response.id }
    var body: some View {
        let completed=app.isComplete(pair)
        let shown=reply ? pair.response : pair.question
        VStack(alignment:.leading,spacing:10) {
            HStack(alignment:.firstTextBaseline,spacing:8) {
                Label(reply ? l("轮到我回答","My reply") : l("看对方提问","Watch the question"),
                      systemImage:reply ? "hand.raised" : "person.2")
                    .font(.subheadline.bold())
                Spacer(minLength:0)
                Text(reply ? "2 / 2" : "1 / 2").font(.caption.bold().monospacedDigit())
            }.foregroundStyle(Color.pine)
            Text(shown.title(l)).font(.headline).accessibilityIdentifier("roleText")
            if !reply {
                Button { app.beginTurn(pair,reply:true) } label: {
                    Label(l("切到第一视角练回答","Practice my reply"),systemImage:"arrow.turn.down.right")
                }.buttonStyle(SolidButton()).accessibilityIdentifier("myTurn")
            } else {
                if completed {
                    Label(l("已练完这组对话","Conversation completed"),systemImage:"checkmark.circle.fill")
                        .foregroundStyle(Color.pine).font(.subheadline.bold())
                        .accessibilityIdentifier("completedPair")
                    if let next=app.upcoming(in:app.path(),after:pair) {
                        Button { app.beginTurn(next,reply:false) } label: {
                            Label(l("下一组对话","Next conversation"),systemImage:"arrow.right")
                        }.buttonStyle(SolidButton()).accessibilityIdentifier("nextDialogue")
                    } else {
                        Button(l("回到探索","Back to Explore")) { app.tab = .discover }
                            .buttonStyle(SolidButton()).accessibilityIdentifier("endDialogues")
                    }
                } else {
                    Button { app.complete(pair) } label: {
                        Label(l("这组我练完了","Mark both turns done"),systemImage:"checkmark")
                    }.buttonStyle(SolidButton()).accessibilityIdentifier("finishDialogue")
                }
                let layout = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment:.leading)) : AnyLayout(HStackLayout())
                layout {
                    Button(l("再看对方","Watch again")) { app.beginTurn(pair,reply:false) }
                        .frame(minHeight:44).accessibilityIdentifier("turnBack")
                    if completed {
                        if !textSize.isAccessibilitySize { Spacer() }
                        Button(l("撤销完成","Undo completion")) { app.complete(pair,false) }
                            .frame(minHeight:44).accessibilityIdentifier("undoDialogue")
                    }
                }.font(.subheadline.weight(.medium))
            }
        }.tile(.mintWash)
    }
}
