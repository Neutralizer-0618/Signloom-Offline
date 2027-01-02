import SwiftUI

struct Stage: View {
    @Environment(Session.self) private var app
    @Binding var focused: Bool
    @State private var portraitOnly = false
    var hiddenAnswer = false
    var player: Player { app.player }
    var info: FrameInfo { player.info }
    var l: Interface { app.l }

    var body: some View {
        ZStack {
            Color.deep
            if let web = player.renderer, player.state != .failed {
                HandsRenderer(web:web)
                    .id(ObjectIdentifier(web))
                    .opacity(player.state == .ready && info.available ? 1 : 0)
            }
            switch player.state {
            case .idle, .loading:
                ProgressView(l("正在准备双手…","Preparing hands…"))
                    .tint(.leaf).foregroundStyle(.white).font(.subheadline)
            case .failed:
                VStack(spacing:12) {
                    Image(systemName:"hand.raised").font(.largeTitle)
                    Text(player.issue?.title(l) ?? l("三维模型暂时不可用","3D is unavailable"))
                        .font(.headline).multilineTextAlignment(.center)
                    Button(l("重新加载","Try again")) { portraitOnly=false;app.start() }.buttonStyle(.bordered)
                        .accessibilityIdentifier("retryRenderer")
                    Button(l("打开二维工作室","Open the 2D studio")) { app.open(.studio) }
                        .accessibilityIdentifier("fallback")
                }
                .foregroundStyle(.white).tint(.leaf)
            case .ready:
                if info.available {
                    stageTools
                } else {
                    VStack(spacing:12) {
                        Image(systemName:"text.magnifyingglass").font(.largeTitle)
                        Text(info.query.utf16.count > 1500 ? l("分成短句练习","Practise in short phrases") :
                            l("试试用文字描述，或展示原文","Describe it in words or show the original"))
                            .font(.headline).multilineTextAlignment(.center).padding(.horizontal)
                        Button(l("去词库找一找","Browse the library")) {
                            if app.recall != nil { app.finishRecall() }
                            if app.quiz != nil { app.closeQuiz() }
                            app.tab = .discover
                        }
                    }.foregroundStyle(.white)
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius:24,style:.continuous))
        .accessibilityElement(children:.contain).accessibilityIdentifier("stage")
        .onDisappear { if portraitOnly { toggleFace() } }
        .onChange(of:sideFace,initial:true) { _,side in
            player.send("beside",["enabled":side])
        }
        .onChange(of:app.quiz?.answer) { _,_ in portraitOnly=false }
        .onChange(of:app.quiz?.turn) { _,_ in portraitOnly=false }
        .onChange(of:app.profile.showFace) { _,visible in if !visible { portraitOnly=false } }
        .onChange(of:info.serial) { _,_ in
            if portraitOnly { portraitOnly=false;player.send("portrait",["style":app.profile.showFace || faceTest ? "both" : "off"]) }
        }
    }

    func toggleFace() {
        portraitOnly.toggle()
        player.send("portrait",["style":portraitOnly ? "face" : "both"])
    }
    private var faceTest: Bool { app.quiz?.isFace == true }
    private var sideAllowed: Bool {
        player.state == .ready && info.available && app.quiz == nil && portraitVisible && info.camera != .pair
    }
    private var sideFace: Bool { sideAllowed && app.wantsSideFace }
    private var portraitVisible: Bool {
        (app.profile.showFace || faceTest) && info.cue != nil && info.cue?.kind != "greeting"
    }
    @ViewBuilder private var faceAction: some View {
        Button(action:toggleFace) {
            if portraitOnly {
                Image(systemName:"hand.raised").font(.title3).foregroundStyle(.white)
                    .frame(width:44,height:44).background(.white.opacity(0.14),in:Circle())
            } else {
                Color.clear.contentShape(Circle())
            }
        }
        .accessibilityIdentifier("portrait")
        .accessibilityLabel(portraitOnly ? l("回到双手","Show hands") : l("放大表情","Enlarge expression"))
        .accessibilityValue(hiddenAnswer ? "" : info.cue?.title ?? "")
    }
    @ViewBuilder private var stageTools: some View {
        GeometryReader { bounds in
            let rail: CGFloat = faceTest ? 60 : 78
            if (faceTest || sideFace) && !portraitOnly && portraitVisible {
                let diameter = min(bounds.size.width*0.34,bounds.size.height*0.54)
                faceAction.frame(width:diameter,height:diameter)
                    .position(x:bounds.size.width*0.80,y:(bounds.size.height-rail)/2)
            }
            VStack(spacing:0) {
                Spacer(minLength:0)
                HStack(spacing:bounds.size.width < 350 ? 3 : 8) {
                    if portraitVisible && (!(faceTest || sideFace) || portraitOnly) {
                        faceAction.frame(width:60,height:60)
                    }
                    if !info.status.isEmpty {
                        Text(info.status)
                            .font(.subheadline.bold()).foregroundStyle(Color.leaf)
                            .lineLimit(2).minimumScaleFactor(0.78)
                            .accessibilityIdentifier("countdown")
                    } else if !hiddenAnswer {
                        VStack(alignment:.leading,spacing:2) {
                            Text(info.word).font(.headline).foregroundStyle(.white).lineLimit(2)
                                .minimumScaleFactor(0.8).accessibilityIdentifier("word")
                            Text(info.gloss).font(.caption.weight(.semibold)).tracking(0.55)
                                .foregroundStyle(Color.leaf).lineLimit(1)
                        }
                        .padding(.leading,4).accessibilityElement(children:.contain)
                    } else {
                        Text(faceTest ? l("点头像放大","Tap the face to zoom") : l("面对面观察","Watch the signer"))
                            .font(.subheadline.weight(.medium)).foregroundStyle(Color.leaf)
                    }
                    Spacer(minLength:0)
                    if sideAllowed && !portraitOnly && info.status.isEmpty {
                        Button { app.wantsSideFace.toggle() } label: {
                            SquareIcon(sideFace ? "person.crop.rectangle.fill":"person.crop.rectangle")
                                .foregroundStyle(sideFace ? Color.deep : Color.white)
                                .background(sideFace ? Color.leaf : Color.clear,in:Circle())
                        }
                        .accessibilityLabel(l("手势与表情并排","Hands and face side by side"))
                        .accessibilityHint(l("和双手共用进度，点头像还能单看表情。","Compare both at the same moment. Tap the face for a close-up."))
                        .accessibilityIdentifier("faceBeside")
                        .accessibilityAddTraits(sideFace ? .isSelected : [])
                    }
                    if info.practice && (info.status.hasPrefix("轮到你了") || info.status.hasPrefix("Your turn") || info.status.hasPrefix("Tu turno") || info.status.hasPrefix("輪到你了")) {
                        Button { player.send("doneTurn") } label: {
                            SquareIcon("checkmark.circle.fill").foregroundStyle(Color.leaf)
                        }
                        .accessibilityLabel(l("我练好了，继续","I'm ready, continue"))
                        .accessibilityIdentifier("doneTurn")
                    } else if !portraitOnly {
                        Menu {
                            Section(l("拖动旋转 · 双指缩放","Drag to rotate · Pinch to zoom")) {
                                Button { player.press("in") } label: { Label(l("放大","Zoom in"),systemImage:"plus.magnifyingglass") }
                                    .accessibilityIdentifier("zoomIn").disabled(!info.canZoomIn)
                                    .menuActionDismissBehavior(.disabled)
                                Button { player.press("out") } label: { Label(l("缩小","Zoom out"),systemImage:"minus.magnifyingglass") }
                                    .accessibilityIdentifier("zoomOut").disabled(!info.canZoomOut)
                                    .menuActionDismissBehavior(.disabled)
                                Button { player.press("reset") } label: { Label(l("还原视角和缩放","Reset zoom and angle"),systemImage:"scope") }
                                    .accessibilityIdentifier("resetView")
                            }
                        } label: {
                            SquareIcon("plus.magnifyingglass").foregroundStyle(.white)
                        }
                        .accessibilityIdentifier("zoomMenu")
                        .accessibilityLabel(l("旋转与缩放","Rotation and zoom"))
                    }
                    Button { focused.toggle() } label: {
                        SquareIcon(focused ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right")
                            .foregroundStyle(.white).background(.white.opacity(0.1),in:Circle())
                    }
                    .accessibilityIdentifier("expand")
                    .accessibilityLabel(focused ? l("退出全屏","Exit full screen") : l("全屏练习","Full screen"))
                }
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .padding(.horizontal,13)
                .frame(height:rail)
            }
        }.buttonStyle(.plain)
    }
}

struct CameraStrip: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(Session.self) private var app
    var body: some View {
        let info = app.player.info
        HStack(spacing:3) {
            ForEach(Viewpoint.allCases) { item in
                let active = info.camera == item
                Button {
                    app.player.press(item.rawValue)
                } label: {
                    HStack(spacing:5) {
                        if typeSize >= .xxLarge {
                            Image(systemName:item.icon).font(.system(size:21,weight:.semibold))
                        } else {
                            Image(systemName:item.icon).font(.footnote.weight(.medium))
                            Text(item.label(app.l)).lineLimit(2).minimumScaleFactor(0.86)
                        }
                    }
                    .font(.subheadline.weight(active ? .bold : .medium))
                    .frame(maxWidth:.infinity,minHeight:40)
                    .padding(.vertical,2)
                    .background(active ? Color.card : .clear,in:RoundedRectangle(cornerRadius:12,style:.continuous))
                    .foregroundStyle(active ? Color.pine : Color.dimInk)
                }
                .accessibilityLabel(item.label(app.l))
                .accessibilityShowsLargeContentViewer { Label(item.label(app.l),systemImage:item.icon) }
                .accessibilityAddTraits(active ? .isSelected : [])
                .accessibilityHint(item == .pair ? app.l("第一视角和对方视角共用一个进度。","Both views share the same timeline.") : "")
                .accessibilityIdentifier("camera."+item.rawValue)
            }
        }
        .padding(3).background(Color.wash,in:RoundedRectangle(cornerRadius:15,style:.continuous))
        .buttonStyle(.plain)
    }
}

struct Transport: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(Session.self) private var app
    @State private var dragging: Double?
    private var player: Player { app.player }
    private var l: Interface { app.l }
    var minimal = false

    var body: some View {
        let model = player.info
        let time = player.time
        let value = dragging ?? time.fraction
        VStack(spacing:2) {
            HStack(spacing:11) {
                Text(String(format:"%.1f",value*time.duration))
                Slider(value:Binding(get:{ value },set:{ t in
                    dragging=t
                    player.seek(t)
                }),in:0...1,onEditingChanged:{ editing in if !editing { dragging=nil } })
                    .tint(.pine)
                    .overlay {
                        GeometryReader { bounds in
                            let width=max(0,bounds.size.width-30)
                            if model.excerpt.count==2 {
                                Capsule().fill(Color.pine.opacity(0.35))
                                    .frame(width:width*max(0,model.excerpt[1]-model.excerpt[0]),height:3)
                                    .offset(x:15+width*model.excerpt[0],y:bounds.size.height-3)
                            } else if model.positions.count < 20 {
                                ForEach(model.positions.indices,id:\.self) { index in
                                    let point=model.positions[index]
                                    if abs(point-value)*width > 16 {
                                        Capsule().fill(point>value ? Color.pine.opacity(0.65) : Color.leaf)
                                            .frame(width:2.5,height:5)
                                            .position(x:15+width*point, y:bounds.size.height/2)
                                    }
                                }
                            }
                        }.allowsHitTesting(false).accessibilityHidden(true)
                    }
                    .accessibilityLabel(l("播放进度","Playback position"))
                    .accessibilityIdentifier("seek")
                Text(String(format:"%.1fs",time.duration))
            }
            .font(.caption.monospacedDigit()).foregroundStyle(Color.dimInk)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            HStack(spacing:4) {
                Button { player.press("play") } label: {
                    HStack(spacing:4) {
                        Image(systemName:time.playing ? "pause.fill" : (time.fraction>=0.999 ? "arrow.counterclockwise" : "play.fill"))
                            .font(.system(size:model.previewing ? 14 : 20,weight:.semibold))
                        if model.previewing {
                            Text(l("整句","Full")).font(.system(size:13,weight:.semibold))
                        }
                    }
                        .foregroundStyle(.white).frame(width:60,height:48)
                        .background(Color.evergreen,in:RoundedRectangle(cornerRadius:16,style:.continuous))
                }
                .accessibilityLabel(time.playing ? l("暂停","Pause") : (time.fraction>=0.999 ? l("重播","Replay"):l("播放","Play")))
                .accessibilityHint(model.previewing ? l("从头播放这句例句","Play the example from the beginning") : "")
                .accessibilityIdentifier("play")
                Button { player.press("restart") } label: { SquareIcon("backward.end.fill") }
                    .accessibilityLabel(l("从头播放","Play from start")).accessibilityIdentifier("restart")
                RateMenu()
                Spacer(minLength:0)
                if !minimal {
                    Button { player.press("loop") } label: {
                        SquareIcon("repeat").background(model.loop ? Color.mintWash : Color.clear,in:Circle())
                    }
                    .disabled(model.transition || model.practice)
                    .accessibilityIdentifier("loop")
                    .accessibilityLabel(l("循环播放","Loop"))
                    .accessibilityAddTraits(model.loop ? .isSelected : [])
                    Button { player.press("practice") } label: {
                        HStack(spacing:4) {
                            Image(systemName:model.practice ? "stop.circle.fill" : "timer").font(.system(size:18))
                            if typeSize < .xxLarge {
                                Text(model.practice ? l("结束","End") : l("跟练 ×3","Try ×3")).font(.subheadline.bold())
                            }
                        }
                        .padding(.horizontal,10).frame(minWidth:44,minHeight:44).background(Color.mintWash,in:Capsule())
                    }
                    .accessibilityLabel(model.practice ? l("结束跟练","End practice") : l("跟练三次","Practice three times"))
                    .accessibilityShowsLargeContentViewer { Text(model.practice ? l("结束","End") : l("跟练 ×3","Try ×3")) }
                    .accessibilityHint(l("每一遍按示范时长留出跟练时间，点勾可提前继续。","Repeat after each demo. Tap the checkmark when you're ready to continue."))
                    .accessibilityIdentifier("repeat3")
                }
            }
            .buttonStyle(.plain).foregroundStyle(Color.pine)
        }
        .disabled(!model.available)
    }
}

struct RateMenu: View {
    @Environment(Session.self) private var app
    var body: some View {
        let player = app.player
        let l=app.l
        let current = player.info.speed
        Menu {
            ForEach([0.25,0.5,1.0],id:\.self) { rate in
                let label = "\(rate.formatted())×"
                Button { app.changeRate(rate) } label: {
                    if current==rate { Label(label,systemImage:"checkmark") }
                    else { Text(label) }
                }.accessibilityIdentifier("speed.\(rate)")
            }
        } label: {
            Text("\(current.formatted())×").font(.subheadline.weight(.semibold).monospacedDigit())
                .dynamicTypeSize(...DynamicTypeSize.xxLarge).fixedSize()
                .frame(minWidth:48,minHeight:44).padding(.horizontal,3)
        }
        .disabled(player.info.transition)
        .accessibilityLabel(l("速度","Speed")).accessibilityValue("\(current.formatted())×")
        .accessibilityIdentifier("rate")
    }
}

struct CompactPlayback: View {
    @Environment(Session.self) private var app
    @State private var scrubbing: Double?
    var body: some View {
        let player=app.player
        HStack(spacing:8) {
            Button { player.press("play") } label: {
                SquareIcon(player.time.playing ? "pause.fill" : "play.fill")
                    .foregroundStyle(.white).background(Color.evergreen,in:Circle())
            }
            .accessibilityLabel(player.time.playing ? app.l("暂停","Pause") : app.l("播放","Play"))
            .accessibilityIdentifier("play")
            Slider(value:Binding(get:{scrubbing ?? player.time.fraction},set:{ scrubbing=$0;player.seek($0) }),
                   in:0...1,onEditingChanged:{ if !$0 {scrubbing=nil} })
                .accessibilityLabel(app.l("播放进度","Playback position"))
                .accessibilityIdentifier("seek")
            RateMenu()
        }.disabled(!player.info.available)
    }
}
