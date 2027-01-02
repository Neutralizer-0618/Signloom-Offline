import SwiftUI

extension Color {
    init(rgb: UInt32) {
        self.init(.sRGB, red:Double((rgb >> 16) & 255)/255, green:Double((rgb >> 8) & 255)/255,
                  blue:Double(rgb & 255)/255, opacity:1)
    }
    static func day(_ day: UInt32,_ night: UInt32) -> Color {
        Color(uiColor: UIColor { env in
            UIColor(Color(rgb:env.userInterfaceStyle == .dark ? night : day))
        })
    }
    static let paper = Color.day(0xF6F7F1,0x101B19)
    static let card = Color.day(0xFFFFFF,0x1B2A27)
    static let ink = Color.day(0x132F28,0xF2F7EF)
    static let dimInk = Color.day(0x50665F,0xB4C8C2)
    static let pine = Color.day(0x145943,0xADE3BF)
    static let evergreen = Color(rgb:0x16533F)
    static let mintWash = Color.day(0xE4F0E5,0x243E35)
    static let wash = Color.day(0xEEF1EA,0x233530)
    static let outline = Color.day(0xDFE6DD,0x344A42)
    static let leaf = Color(rgb:0xD6EFAB)
    static let deep = Color(rgb:0x123931)
    static let amber = Color.day(0x934511,0xFFD0A2)
    static let amberWash = Color.day(0xFFF1DC,0x493224)
}

struct BrandMark: View {
    var size: CGFloat = 36
    var body: some View {
        Canvas { context, s in
            context.scaleBy(x: s.width/36,y:s.height/36)
            var strokes = Path()
            strokes.move(to:.init(x:8,y:20))
            strokes.addQuadCurve(to:.init(x:16,y:10),control:.init(x:16,y:18))
            strokes.move(to:.init(x:9,y:25))
            strokes.addQuadCurve(to:.init(x:21,y:8),control:.init(x:21,y:22))
            strokes.move(to:.init(x:15,y:28))
            strokes.addQuadCurve(to:.init(x:26,y:12),control:.init(x:26,y:23))
            strokes.move(to:.init(x:8,y:14))
            strokes.addLine(to:.init(x:8,y:12))
            context.stroke(strokes,with:.color(.leaf),style:StrokeStyle(lineWidth:2.3,lineCap:.round))
        }
        .frame(width:size,height:size)
        .background(Color.evergreen,in:RoundedRectangle(cornerRadius:size*0.31,style:.continuous))
        .accessibilityHidden(true)
    }
}

struct Wordmark: View {
    var body: some View {
        HStack(spacing:8) {
            BrandMark(size:34)
            Text("Signloom")
                .font(.system(size:28,weight:.bold,design:.serif)).tracking(-1.2)
                .foregroundStyle(Color.ink)
        }
        .accessibilityElement(children:.combine)
        .accessibilityAddTraits(.isHeader)
    }
}

struct SolidButton: ButtonStyle {
    var compact: Bool = false
    @Environment(\.isEnabled) var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .multilineTextAlignment(.center)
            .padding(.horizontal,compact ? 14 : 18)
            .padding(.vertical,10)
            .frame(maxWidth:compact ? nil : .infinity,minHeight:compact ? 44 : 50)
            .foregroundStyle(.white)
            .background(Color.evergreen.opacity(configuration.isPressed ? 0.8 : 1),in:RoundedRectangle(cornerRadius:16,style:.continuous))
            .opacity(enabled ? 1 : 0.55)
    }
}

struct SquareIcon: View {
    let system: String
    init(_ name: String) { self.system = name }
    var body: some View {
        Image(systemName:system)
            .font(.system(size:17,weight:.semibold)).frame(width:44,height:44).contentShape(Rectangle())
    }
}
struct SectionHeading: View {
    let title: String
    var accessory: String? = nil
    init(_ title: String,_ accessory: String? = nil) {
        self.title = title
        self.accessory = accessory
    }
    var body: some View {
        HStack(alignment:.firstTextBaseline) {
            Text(title).font(.headline).foregroundStyle(Color.ink).accessibilityAddTraits(.isHeader)
            Spacer(minLength:5)
            if let accessory { Text(accessory).font(.subheadline).foregroundStyle(Color.dimInk) }
        }
    }
}

extension View {
    func tile(_ fill: Color = .card, radius: CGFloat = 20, inset: CGFloat = 16) -> some View {
        padding(inset)
            .background(fill,in:RoundedRectangle(cornerRadius:radius,style:.continuous))
            .overlay(RoundedRectangle(cornerRadius:radius,style:.continuous).stroke(Color.outline, lineWidth:0.75))
    }
    func tagLook(selected: Bool = false) -> some View {
        font(.subheadline.weight(.semibold))
            .padding(.horizontal,14).padding(.vertical,8)
            .foregroundStyle(selected ? Color.white : Color.pine)
            .background(selected ? Color.evergreen : Color.wash,in:Capsule())
            .frame(minHeight:44).contentShape(Rectangle())
    }
    func smallHint() -> some View { font(.footnote).foregroundStyle(Color.dimInk).fixedSize(horizontal:false,vertical:true) }
    func groupedPage() -> some View {
        frame(maxWidth:.infinity,alignment:.leading).padding(.horizontal,18).padding(.bottom,34)
    }
}

struct LanguageButton: View {
    @Environment(Session.self) private var app
    var body: some View {
        Menu {
            ForEach(SignLanguage.allCases) { value in
                Button {
                    app.setLanguage(value)
                } label: {
                    let label = "\(value.short) · \(value.name(app.l))"
                    if app.language == value { Label(label,systemImage:"checkmark") } else { Text(label) }
                }
            }
        } label: {
            HStack(spacing:6) {
                Text(app.language.short).font(.subheadline.bold())
                Image(systemName:"chevron.down").font(.caption2.bold())
            }.foregroundStyle(Color.pine).padding(.horizontal,13).padding(.vertical,9)
             .background(Color.mintWash,in:Capsule()).frame(minHeight:44)
             .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        }
        .accessibilityLabel(app.l("手语语种","Sign language"))
        .accessibilityValue(app.language.short)
        .accessibilityIdentifier("language")
    }
}

struct PageControls: View {
    @Environment(Session.self) private var app
    var body: some View {
        HStack(spacing:4) {
            LanguageButton()
            Button { app.open(.settings) } label: {
                SquareIcon("slider.horizontal.3").foregroundStyle(Color.ink)
            }
            .accessibilityLabel(app.l("练习设置","Settings"))
            .accessibilityIdentifier("settings")
        }.buttonStyle(.plain)
    }
}

struct Heading: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    var title: String?
    var body: some View {
        let layout = typeSize >= .accessibility3 && title != nil
            ? AnyLayout(VStackLayout(alignment:.leading,spacing:3))
            : AnyLayout(HStackLayout(spacing:4))
        layout {
            if let title {
                Text(title).font(.title.bold()).foregroundStyle(Color.ink).accessibilityAddTraits(.isHeader)
            } else { Wordmark() }
            HStack(spacing:4) {
                Spacer(minLength:0)
                PageControls()
            }
        }
        .buttonStyle(.plain)
    }
}

struct EntryRow: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(Session.self) private var app
    let entry: Entry
    var searchResult = false
    var onTap: (() -> Void)? = nil
    private var subtitle: String {
        let l=app.l
        let other=entry.detail(l)
        if !searchResult { return other }
        if let reply=entry.reply {
            return other+"  ·  "+(reply ? l("对话回答","Reply") : l("对话提问","Question"))
        }
        return other+"  ·  "+entry.shelf.title(l)
    }
    var body: some View {
        let kind = entry.coverage(app.language)
        Button {
            if let onTap { onTap() } else { app.study(entry) }
        } label: {
            HStack(spacing:12) {
                VStack(alignment:.leading,spacing:4) {
                    Text(entry.title(app.l)).font(.body.weight(.medium)).foregroundStyle(Color.ink)
                    Text(subtitle).smallHint()
                    if kind.includesSpelling && typeSize.isAccessibilitySize {
                        Text(kind.title(app.l)).font(.caption.bold()).foregroundStyle(Color.amber)
                    }
                }
                Spacer(minLength:0)
                if kind.includesSpelling && !typeSize.isAccessibilitySize {
                    Text(kind.title(app.l)).font(.caption2.weight(.semibold))
                        .foregroundStyle(Color.amber).padding(6).background(Color.amberWash,in:Capsule())
                }
                Image(systemName:"chevron.right").font(.caption.weight(.semibold)).foregroundStyle(Color.dimInk)
            }
            .multilineTextAlignment(.leading).contentShape(Rectangle()).padding(.vertical,8)
        }.buttonStyle(.plain).accessibilityIdentifier("entry."+entry.id)
    }
}
