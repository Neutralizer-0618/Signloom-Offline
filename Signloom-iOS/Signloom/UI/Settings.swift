import SwiftUI

struct SettingsScreen: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(Session.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var clear = false
    @State private var clearAll = false
    @State private var studio: Destination?
    var l: Interface { app.l }
    var body: some View {
        @Bindable var model=app
        NavigationStack {
            Form {
                Section(l("语言","Language")) {
                    Picker(l("界面与讲解","Interface"),selection:Binding(get:{l},set:app.setInterface)) {
                        Text("简体中文").tag(Interface.zh)
                        Text("繁體中文").tag(Interface.hant)
                        Text("English").tag(Interface.en)
                        Text("Español").tag(Interface.es)
                    }.accessibilityIdentifier("interface")
                    Picker(l("手语语种","Sign language"),selection:Binding(get:{app.language},set:app.setLanguage)) {
                        ForEach(SignLanguage.allCases) { sign in
                            Text(typeSize.isAccessibilitySize ? sign.short : sign.name(l)).tag(sign)
                        }
                    }
                }
                Section(l("跟练偏好","Practice")) {
                    VStack(alignment:.leading, spacing:8) {
                        Text(l("示范形象","Demonstrator"))
                        Picker(l("示范形象","Demonstrator"),selection:Binding(get:{app.profile.avatar},set:app.setAvatar)) {
                            Text(l("男生","Man")).tag(Demonstrator.man)
                            Text(l("女生","Woman")).tag(Demonstrator.woman)
                        }.pickerStyle(.segmented).accessibilityIdentifier("avatar")
                    }
                    Toggle(l("显示表情提示","Show face cues"),isOn:$model.profile.showFace)
                    Toggle(l("选好句子后自动播放","Play when I choose a phrase"),isOn:$model.profile.autoplay)
                    Picker(l("播放速度","Playback speed"),selection:Binding(get:{app.profile.speed},set:app.changeRate)) {
                        ForEach([0.25,0.5,1.0],id:\.self) { rate in Text("\(rate.formatted())×").tag(rate) }
                    }
                    let row = typeSize >= .xxLarge ? AnyLayout(VStackLayout(alignment:.leading)) : AnyLayout(HStackLayout())
                    row {
                        Text(l("示范肤色","Skin tone"))
                        HStack(spacing:6) {
                          if typeSize < .xxLarge { Spacer(minLength:0) }
                          ForEach([0xE6A886,0xC28258,0x925533,0x62391E],id:\.self) { (swatch:UInt32) in
                            let tones:[UInt32] = [0xE6A886,0xC28258,0x925533,0x62391E]
                            let index = tones.firstIndex(of:swatch) ?? 0
                            Button {
                                app.profile.tone=index
                                app.player.send("skin",["index":index])
                            } label: {
                                Circle().fill(Color(rgb:swatch)).frame(width:30,height:30).padding(4)
                                    .overlay(Circle().stroke(app.profile.tone==index ? Color.pine : .clear,lineWidth:2))
                                    .frame(minWidth:44,minHeight:44)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(l("肤色 \(index+1)","Tone \(index+1)"))
                            .accessibilityAddTraits(app.profile.tone==index ? .isSelected : [])
                          }
                        }
                    }
                }
                Section {
                    Button { studio = .source3D } label: {
                        Label(l("完整 3D 工作室","Full 3D studio"),systemImage:"cube")
                    }.accessibilityIdentifier("original3D")
                    Button { studio = .studio } label: {
                        Label(l("2D 工作室与英式指拼","2D studio & British fingerspelling"),systemImage:"figure.arms.open")
                    }.accessibilityIdentifier("original2D")
                    NavigationLink { About() } label: {
                        Label(l("教学说明与来源","Learning notes & sources"),systemImage:"book")
                    }
                } header: { Text(l("离线工具","Offline tools")) }
                footer: { Text(l("动作和表情按规则生成，只供练习。需要准确表达时，请与熟练的手语使用者核对。","The cues are rule-based practice aids. Check important meanings with a fluent signer.")) }
                Section {
                    if app.storageProtected { Label(app.storageNotice,systemImage:"lock").font(.footnote) }
                    Toggle(l("保留最近练习","Remember recent phrases"),isOn:$model.profile.rememberQueries)
                        .accessibilityIdentifier("rememberQueries")
                    Button(l("清空最近练习","Clear recent phrases"),role:.destructive) { clear=true }
                        .disabled(app.profile.recent.isEmpty)
                    Button(l("清空学习记录","Clear practice data"),role:.destructive) { clearAll=true }
                        .disabled(!app.profile.hasPractice || app.storageProtected)
                        .accessibilityIdentifier("clearAllPractice")
                } header: { Text(l("本机记录","On this device")) }
                footer: { Text(l("收藏与进度存在本机。交流页的对话不会自动加入历史。","Bookmarks and progress stay on this device. Talk messages are not saved to history automatically.")) }
            }
            .navigationTitle(l("设置","Settings")).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement:.confirmationAction) { Button(l("完成","Done")) { dismiss() }.accessibilityIdentifier("settingsDone") }
            }
            .sheet(item:$studio) { item in StudioSheet(is3D:item == .source3D) }
            .alert(l("清空两种手语的学习记录？","Clear practice for both languages?"),isPresented:$clearAll) {
                Button(l("清空学习记录","Clear practice data"),role:.destructive) { app.clearPractice() }
                    .accessibilityIdentifier("confirmAllPractice")
                Button(l("取消","Cancel"),role:.cancel) {}.accessibilityIdentifier("cancelClear")
            } message: {
                Text(l("移除收藏、最近练习、复习计划和对话进度。保留设置与当前画面。此操作无法撤销。",
                       "This removes bookmarks, recent practice, reviews and conversation progress. Settings and the current screen stay. This cannot be undone."))
            }
            .confirmationDialog(l("清空最近练习？","Clear recent phrases?"),isPresented:$clear,titleVisibility:.visible) {
                Button(l("清空","Clear"),role:.destructive) { app.profile.recent=[] }
            }
        }
    }
}

struct About: View {
    @Environment(Session.self) private var app
    private var l: Interface { app.l }
    var body: some View {
        ScrollView {
            VStack(alignment:.leading,spacing:16) {
                Wordmark()
                Text(l("按短句或词义练手型、方向、动作连贯性与部分眉眼提示。表情跟着手势时间轴变化，可以暂停、拖动和慢放。","Use short phrases to practice handshape, direction, transitions and selected face cues. Slow down, pause or scrub to check their timing."))
                Text(l("美国手语和中国手语各有语法、表情和地域差异。词序演练、指拼和示意头像不能代替自然手语、专业翻译或聋人教师。","ASL and CSL have different grammar and regional variation. Word sequences, spelling and face diagrams are limited practice tools. They do not cover all facial and body grammar or replace Deaf teachers and interpreters."))
                Text(l("没有自动识别或打分。动作和表情尚未经聋人教师逐句核对。","There is no automatic recognition or scoring. Deaf teachers have not reviewed every sequence and expression."))
                Divider()
                Text(l("查看资料","References")).font(.headline)
                Text(l("可在完整 3D 工作室的说明和表情信息、2D 工作室底部的来源与许可中查阅。外部参考网页需要网络。","Open the full 3D help and face guide or the credits in the 2D studio for source details. External references require internet access."))
                if let file=Player.resource("LEXICON-LICENSE",ext:"txt"),let text=try? String(contentsOf:file,encoding:.utf8) {
                    DisclosureGroup("CC-CEDICT · MDBG") {
                        Text(text).font(.caption).foregroundStyle(Color.dimInk).textSelection(.enabled)
                    }
                }
                if let file=Player.resource("SITE-LICENSE",ext:"txt"),let text=try? String(contentsOf:file,encoding:.utf8) {
                    Text(text).font(.caption).foregroundStyle(Color.dimInk).textSelection(.enabled)
                }
            }.groupedPage()
        }.background(Color.paper)
    }
}
