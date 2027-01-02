import SwiftUI

@main
struct SignloomApp: App {
    @State private var app = Session()

    var body: some Scene {
        WindowGroup {
            Root()
                .environment(app)
                .environment(\.locale,app.l.locale)
                .tint(Color.pine)
                .foregroundStyle(Color.ink)
        }
    }
}

struct Root: View {
    @Environment(Session.self) var app
    @Environment(\.scenePhase) private var scenePhase
    var body: some View {
        @Bindable var model = app
        let l=app.l
        TabView(selection:$model.tab) {
            Group {
                if let recall=app.recall { RecallView(round:recall) }
                else if let round=app.quiz { RecognitionView(round:round) }
                else { Lesson() }
            }.tag(SectionTab.learn)
                .tabItem { Label(l("练习","Practice"),systemImage:"hand.raised.fill") }
            Discover().tag(SectionTab.discover)
                .tabItem { Label(l("探索","Explore"),systemImage:"books.vertical.fill") }
            Review().tag(SectionTab.review)
                .tabItem { Label(l("复习","Review"),systemImage:"rectangle.stack.fill") }
            Conversation().tag(SectionTab.talk)
                .tabItem { Label(l("交流","Talk"),systemImage:"bubble.left.and.bubble.right.fill") }
        }
        .background { PracticeDisplay() }
        .task { app.start() }
        .onChange(of:scenePhase) { _,phase in if phase != .active { app.player.pause() } }
        .onChange(of:app.tab) { _,tab in if tab != .learn { app.player.pause() } }
        .onChange(of:app.profile.showFace) { _,show in
            app.player.send("portrait",["style":show || app.quiz?.isFace==true ? "both":"off"])
        }
        .sheet(item:$model.destination) { sheet in
            switch sheet {
            case .studio, .source3D: StudioSheet(is3D:sheet == .source3D)
            case .settings, .about, .focus: SettingsScreen()
            }
        }
        .alert(l("无法保存记录","Could not save practice"),isPresented:$model.saveIssue) {
            Button(l("知道了","OK")) {}
        } message: { Text(app.storageProtected ? app.storageNotice : l("请检查手机可用空间。","Check available storage.")) }
    }
}

// Following a slow example can occupy both hands for longer than Auto-Lock.
// Keep changes to the clock from redrawing the entire tab bar.
private struct PracticeDisplay: View {
    @Environment(Session.self) private var app
    @Environment(\.scenePhase) private var phase
    private var keepAwake: Bool {
        phase == .active && app.tab == .learn && app.destination == nil &&
        app.player.state == .ready && app.player.time.playing
    }
    var body: some View {
        Color.clear.allowsHitTesting(false).accessibilityHidden(true)
            .onChange(of:keepAwake,initial:true) { _,enabled in
                UIApplication.shared.isIdleTimerDisabled = enabled
            }
            .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }
}
