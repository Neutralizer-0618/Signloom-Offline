import SwiftUI

struct Discover: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(Session.self) private var app
    @State private var selected: Shelf = .scene
    @State private var filter = ""
    private var direct: Bool { app.directOnly }
    @Environment(\.verticalSizeClass) private var vertical
    @State private var category: String?
    @FocusState private var typing: Bool
    private var l: Interface { app.l }

    // In landscape and at large accessibility sizes the toolbar can outgrow
    // the entire viewport. Keep search within reach and let filters scroll away.
    private var scrollsFilters: Bool { vertical == .compact || typeSize.isAccessibilitySize }

    var searchBox: some View {
        HStack(spacing:10) {
            Image(systemName:"magnifyingglass").font(.system(size:20,weight:.medium)).foregroundStyle(Color.dimInk).accessibilityHidden(true)
            TextField(typeSize.isAccessibilitySize ? l("搜索","Search") : l("搜词语、句子或英文","Find a word or phrase"),text:$filter)
                .accessibilityLabel(l("搜词语、句子或英文","Find a word or phrase"))
                .focused($typing).autocorrectionDisabled()
                .submitLabel(.search).onSubmit { typing=false }
                .accessibilityIdentifier("exploreSearch")
            if !filter.isEmpty {
                Button { filter="" } label: { SquareIcon("xmark.circle.fill") }.accessibilityLabel(l("清空","Clear"))
            }
            if typing {
                Button(l("完成","Done")) { typing=false }
                    .font(.subheadline.bold()).frame(minHeight:44).accessibilityIdentifier("closeExploreSearch")
            }
        }.padding(.horizontal,14).padding(.vertical,typeSize.isAccessibilitySize ? 5 : 0).frame(minHeight:50).background(Color.card,in:RoundedRectangle(cornerRadius:16))
    }

    @ViewBuilder var filters: some View {
        @Bindable var model=app
        if filter.isEmpty && !typing {
            ScrollView(.horizontal) {
                HStack(spacing:7) {
                    ForEach(Shelf.allCases) { item in
                        Button { selected=item;category=nil } label: {
                            Text(item.title(l)).tagLook(selected:selected==item)
                        }.accessibilityIdentifier("shelf."+item.rawValue)
                        .accessibilityAddTraits(selected==item ? .isSelected : [])
                    }
                }
            }.scrollIndicators(.hidden).fixedSize(horizontal:false,vertical:true)
        }
        if !typing {
            Toggle(isOn:$model.directOnly) { Text(l("只看无需指拼的内容","Hide fingerspelling")).font(.subheadline) }
                .accessibilityIdentifier("directOnly")
        }
    }

    var body: some View {
        NavigationStack {
            VStack(alignment:.leading,spacing:9) {
                if !typing && vertical != .compact { Heading(title:l("探索","Explore")) }
                HStack(spacing:12) {
                    searchBox
                    if !typing && vertical == .compact { PageControls() }
                }
                if !scrollsFilters { filters }
                ScrollViewReader { scroll in
                    ScrollView {
                        LazyVStack(alignment:.leading,spacing:12) {
                            Color.clear.frame(height:0).id("start")
                            if scrollsFilters { filters }
                            if filter.isEmpty {
                                shelf
                            } else {
                                results
                            }
                        }.padding(.bottom,28)
                    }
                    .accessibilityIdentifier("exploreContent")
                    .scrollIndicators(.hidden).scrollDismissesKeyboard(.immediately)
                    .onChange(of:selected) { _,_ in scroll.scrollTo("start") }
                    .onChange(of:filter) { _,_ in scroll.scrollTo("start") }
                    .onChange(of:direct) { _,_ in
                        if let category, app.library.list(app.language,selected,group:category,directOnly:direct).isEmpty { self.category=nil }
                        scroll.scrollTo("start")
                    }
                    .onChange(of:category) { _,_ in scroll.scrollTo("start",anchor:.top) }
                }
            }
            .padding(.horizontal,17).padding(.top,4)
            .background(Color.paper.ignoresSafeArea())
            .onChange(of:app.tab) { _,_ in typing=false }
            .onChange(of:app.language) { _,_ in category=nil }
            .toolbar(.hidden,for:.navigationBar)
        }
    }

    @ViewBuilder var results: some View {
        let items = app.library.search(filter,language:app.language,directOnly:direct,limit:150)
        Button { typing=false;app.submit(filter) } label: {
            Label(l("练习这句话","Practice this phrase"),systemImage:"play.fill")
        }.buttonStyle(SolidButton()).accessibilityIdentifier("tryText")
        if items.isEmpty {
            Label(l("点上方按钮练原句。生词可以指拼，练习时可核对或改写。","Practise the phrase above. Review any spelling suggestions or rephrase as you go."),systemImage:"textformat.abc")
                .font(.callout).foregroundStyle(Color.dimInk).frame(maxWidth:.infinity,alignment:.leading)
                .tile(.wash,radius:15,inset:14)
        }
        ForEach(items) { item in
            EntryRow(entry:item,searchResult:true)
            Divider()
        }
    }

    @ViewBuilder var shelf: some View {
        let rows=app.library.list(app.language,selected,directOnly:direct)
        let groups=rows.reduce(into:[String]()) { list,row in if !list.contains(row.group) {list.append(row.group)} }
        let items=rows.filter { category==nil || $0.group==category }
        if let category {
            Button { self.category=nil } label: {
                Label(l("全部分类","All topics"),systemImage:"chevron.left").frame(minHeight:44)
            }
            SectionHeading(items.first?.category(l) ?? category,String(items.count))
        } else {
            SectionHeading(selected.title(l), String(rows.count))
        }
        if selected == .scene && !typing { DialogueGuide(group:category) }
        if category == nil && groups.count>1 {
            ForEach(groups,id:\.self) { key in
                let values=rows.filter { $0.group==key }
                if let first=values.first {
                    Button { category=key } label: {
                        HStack(spacing:14) {
                            if !typeSize.isAccessibilitySize {
                                Image(systemName:Self.icon(key) ?? selected.symbol).font(.title3.weight(.medium))
                                    .frame(width:48,height:48).foregroundStyle(Color.pine).background(Color.mintWash,in:RoundedRectangle(cornerRadius:16))
                            }
                            VStack(alignment:.leading,spacing:5) {
                                Text(first.category(l)).font(.headline).foregroundStyle(Color.ink)
                                Text(first.title(l)).lineLimit(typeSize.isAccessibilitySize ? nil : 1).smallHint()
                            }
                            Spacer()
                            Text(String(values.count)).font(.subheadline.monospacedDigit()).foregroundStyle(Color.dimInk)
                            Image(systemName:"chevron.right").font(.caption.bold())
                        }
                        .multilineTextAlignment(.leading).tile(inset:13)
                    }
                    .buttonStyle(.plain).accessibilityIdentifier("group."+first.groupEN)
                }
            }
        } else {
            ForEach(items) { item in
                if let id = item.pairID, let second=app.library.byID[id] {
                    VStack(alignment:.leading,spacing:4) {
                        HStack {
                            Text(l("朋友 · 面对面","Friend · Face to face")).font(.caption.bold()).foregroundStyle(Color.pine)
                            if let pair=Dialogue(item,language:app.language),app.isComplete(pair) {
                                Spacer()
                                Label(l("练过","Done"),systemImage:"checkmark.circle.fill").font(.caption.bold()).foregroundStyle(Color.pine)
                            }
                        }
                        EntryRow(entry:item)
                        Divider().padding(.bottom,5)
                        Text(l("我 · 第一视角","Me · My view")).font(.caption.bold()).foregroundStyle(Color.pine)
                        EntryRow(entry:second)
                    }.tile()
                } else {
                    EntryRow(entry:item)
                    Divider()
                }
            }
        }
    }
    static func icon(_ group: String) -> String? {
        ["认识朋友":"person.2","沟通偏好":"text.bubble","聊聊近况":"cup.and.saucer","约饭见面":"calendar",
         "点餐口味":"fork.knife","出门坐车":"bus","买菜购物":"basket","买衣服":"tshirt","在家生活":"house",
         "周末休闲":"sun.max","衣着购物":"tshirt","居家日用":"house","饮食点餐":"fork.knife","日期时间":"clock",
         "朋友与休闲":"person.2","感受情绪":"face.smiling","数字":"number","指拼":"textformat.abc","学校工作":"book"][group]
    }
}

struct Review: View {
    @Environment(Session.self) private var app
    @State private var selected=0
    @State private var toRemove: Study?
    var l: Interface { app.l }
    var body: some View {
        ScrollView {
            LazyVStack(alignment:.leading,spacing:14) {
                Heading(title:l("复习","Review"))
                let due=app.due
                VStack(alignment:.leading,spacing:11) {
                    Label(l("今天待练","Due for review"),systemImage:"calendar").font(.subheadline.bold()).foregroundStyle(Color.leaf)
                    Text(String(due.count)).font(.system(size:48,weight:.semibold,design:.rounded))
                    if let next=due.first {
                        Text(next.lesson.reviewName(l))
                    } else if let future=app.scheduled.first {
                        Text(l("下次复习 ","Next review ") + future.due.formatted(.dateTime.month().day().hour().minute().locale(l.locale)))
                    } else {
                        Text(l("练习后点「还要再练」，或试试下方辨认题。","Rate a phrase or try a recognition exercise below."))
                    }
                    Button {
                        if let lesson=due.first?.lesson { app.run(lesson,camera:.face) }
                        else { app.tab = .discover }
                    } label: {
                        Label(due.isEmpty ? l("去选一句","Find a phrase") : l("开始复习","Start review"),systemImage:"play.fill")
                            .font(.subheadline.bold()).padding(.horizontal,18).frame(minHeight:46)
                            .foregroundStyle(Color.deep).background(Color.leaf,in:Capsule())
                    }
                }
                .foregroundStyle(.white).frame(maxWidth:.infinity,alignment:.leading).padding(22)
                .background(Color.deep,in:RoundedRectangle(cornerRadius:25))
                QuizLaunchpad()
                RecallLaunchpad()
                Picker(l("复习内容","Review list"),selection:$selected) {
                    Text(l("收藏","Saved")).tag(0)
                    Text(l("复习计划","Schedule")).tag(1)
                    Text(l("最近","Recent")).tag(2)
                }.pickerStyle(.segmented).accessibilityIdentifier("reviewFilter")
                let entries=selected==2 ? app.profile.recent.filter { $0.language==app.language }
                    : (selected==1 ? app.scheduled.map(\.lesson) : app.currentReviews.filter(\.favorite).map(\.lesson))
                if entries.isEmpty {
                    ContentUnavailableView(l("这里还是空的","Nothing here yet"),systemImage:"bookmark",
                        description:Text(l("在练习里点书签，或在动作拆解下方记录掌握程度。","Bookmark a phrase or rate your practice below the steps.")))
                }
                ForEach(entries) { study in
                    HStack {
                        Button { app.run(study) } label: {
                            VStack(alignment:.leading,spacing:4) {
                                Text(study.reviewName(l)).font(.headline)
                                if selected==1, let info=app.profile.saved.first(where:{$0.id==study.id}) {
                                    Text(info.due <= Date.now ? l("现在可复习","Due now") :
                                        info.due.formatted(.dateTime.month().day().hour().minute().locale(l.locale))).smallHint()
                                }
                            }.frame(maxWidth:.infinity,alignment:.leading).multilineTextAlignment(.leading)
                        }
                        .accessibilityIdentifier("reviewRow."+study.id)
                        Button { toRemove=study } label: {
                            SquareIcon(selected==0 ? "bookmark.slash" : "trash").foregroundStyle(Color.dimInk)
                        }
                        .accessibilityIdentifier("remove."+study.id)
                        .accessibilityLabel(removalTitle)
                    }.tile(inset:12)
                }
            }
            .padding(.top,4).groupedPage()
        }.background(Color.paper.ignoresSafeArea())
        .confirmationDialog(removalTitle,isPresented:Binding(get:{ toRemove != nil },set:{ if !$0 { toRemove=nil } }),
                            titleVisibility:.visible,presenting:toRemove) { lesson in
            Button(removalTitle,role:.destructive) {
                if selected==0 { app.removeBookmark(lesson) }
                if selected==1 { app.endSchedule(lesson) }
                if selected==2 { app.profile.recent.removeAll { $0.id==lesson.id } }
            }.accessibilityIdentifier("removeConfirmed")
            Button(l("取消","Cancel"),role:.cancel) {}
        } message: { lesson in
            Text(lesson.reviewName(l) + "\n" + l("只影响当前列表，其他记录保留。","This only changes the current list."))
        }
    }
    var removalTitle: String {
        if selected==0 { return l("取消收藏","Remove bookmark") }
        if selected==1 { return l("移出复习计划","End reviews") }
        return l("清除此条记录","Remove from recent")
    }
}
