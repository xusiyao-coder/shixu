import Combine
import SwiftUI

let orange = Color(red:0.91,green:0.33,blue:0.15)
let ink = Color(red:0.16,green:0.17,blue:0.2)
let muted = Color(red:0.42,green:0.43,blue:0.47)
let line = Color.black.opacity(0.08)
let paper = Color(white:0.972)
let cal = Calendar.current
func dateText(_ date: Date, _ pattern: String) -> String {
    let f = DateFormatter()
    f.locale = Locale(identifier:"zh_CN")
    f.dateFormat = pattern
    return f.string(from:date)
}
extension Rank {
    var color: Color { [Color(red:0.70,green:0.14,blue:0.17),Color(red:0.66,green:0.35,blue:0.03),Color(red:0.08,green:0.43,blue:0.26)][rawValue] }
}
struct Primary: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size:14,weight:.semibold)).foregroundStyle(.white)
            .padding(.horizontal,17).frame(height:37)
            .background(orange.opacity(configuration.isPressed ? 0.75 : 1),in:RoundedRectangle(cornerRadius:10))
    }
}
struct Badge: View {
    var rank: Rank
    var selected: Bool = true
    var body: some View {
        HStack(spacing:5) {
            Image(systemName:"flag.fill").font(.system(size:10))
            Text(rank.title).font(.system(size:12,weight:.semibold))
        }.padding(.horizontal,10).padding(.vertical,6)
            .foregroundStyle(selected ? Color.white : rank.color)
            .background(selected ? rank.color : rank.color.opacity(0.13),in:Capsule())
            .overlay(Capsule().strokeBorder(rank.color.opacity(selected ? 0 : 0.30),lineWidth:1))
            .fixedSize()
    }
}
struct RankSelector: View {
    @Binding var selection: Rank
    var body: some View {
        HStack(spacing:6) {
            ForEach(Rank.allCases,id: \.self) { rank in
                Button { selection = rank } label: {
                    Badge(rank:rank,selected:selection == rank)
                }.buttonStyle(.plain).accessibilityAddTraits(selection == rank ? .isSelected : [])
            }
        }.accessibilityLabel("优先级")
    }
}
struct RankMenu: View {
    let rank: Rank
    let onSelect: (Rank) -> Void
    @State private var isOpen = false
    var body: some View {
        Button { isOpen.toggle() } label: {
            Badge(rank:rank)
        }.buttonStyle(.plain).help("调整优先级")
            .popover(isPresented:$isOpen,arrowEdge:.bottom) {
                VStack(alignment:.leading,spacing:7) {
                    Text("调整优先级").font(.caption).foregroundStyle(muted)
                    ForEach(Rank.allCases,id: \.self) { value in
                        Button {
                            onSelect(value)
                            isOpen = false
                        } label: {
                            HStack(spacing:10) {
                                Badge(rank:value)
                                Spacer(minLength:8)
                                if value == rank {
                                    Image(systemName:"checkmark").foregroundStyle(value.color)
                                }
                            }.contentShape(Rectangle())
                        }.buttonStyle(.plain).accessibilityAddTraits(value == rank ? .isSelected : [])
                    }
                }.padding(12).frame(width:155)
            }
    }
}
struct Artwork: View {
    var body: some View {
        ZStack {
            Circle().fill(Color(red:1,green:0.955,blue:0.915)).frame(width:116)
            RoundedRectangle(cornerRadius:10).fill(Color(red:1,green:0.74,blue:0.52)).frame(width:69,height:84).rotationEffect(.degrees(12)).offset(x:8)
            VStack(alignment:.leading,spacing:9) {
                ForEach(0..<3) { i in
                    HStack(spacing:6) {
                        Image(systemName:i == 0 ? "checkmark.square.fill" : "square").foregroundStyle(i == 0 ? orange : Color(white:0.8))
                        Capsule().fill(Color(white:0.87)).frame(width:i == 2 ? 19 : 28,height:4)
                    }
                }
            }.frame(width:72,height:85).background(.white,in:RoundedRectangle(cornerRadius:10))
                .shadow(color:.brown.opacity(0.14),radius:6,y:4).rotationEffect(.degrees(-8)).offset(x:-6)
            Image(systemName:"checkmark").font(.system(size:17,weight:.bold)).foregroundStyle(.white).frame(width:36,height:36).background(orange,in:Circle()).offset(x:32,y:30)
            Image(systemName:"sparkle").foregroundStyle(.orange).offset(x:54,y:-40)
            Image(systemName:"sparkle").foregroundStyle(orange).offset(x:-58,y:14)
        }.frame(height:124)
    }
}
struct Board: View {
    @StateObject var db = Store()
    @State var section = Grouping.list
    @State var rank: Rank?
    @State var day: Date?
    @State var anchor = Date()
    @State var now = Date()
    @State var query = ""
    @State var sort = Ordering.priority
    @State var batching = false
    @State var importing = false
    @State var edit: Item?
    @State var removing: Item?
    @FocusState var searching: Bool
    let timer = Timer.publish(every:15,on:.main,in:.common).autoconnect()
    var base: [Item] { db.items.filter { section.includes($0,now) && (rank == nil || $0.rank == rank) } }
    var visible: [Item] {
        base.filter { item in
            (day == nil || item.due.map { cal.isDate($0,inSameDayAs:day!) } == true) &&
            (query.isEmpty || (item.title+" "+item.notes).localizedCaseInsensitiveContains(query))
        }.sorted(by:sort.before)
    }
    func reset() {
        section = .all; rank = nil; day = nil; query = ""; anchor = Date()
    }
    var defaultDue: Date? {
        let target = day ?? (section == .today || section == .next ? Date() : nil)
        return target.flatMap { cal.date(bySettingHour:23,minute:59,second:0,of:$0) }
    }
    func add() {
        edit = Item(rank:rank ?? .medium,due:defaultDue)
    }
    func nav(_ name: String, _ icon: String, _ color: Color, _ selected: Bool, _ count: Int, _ action: @escaping () -> Void) -> some View {
        Button(action:action) {
            HStack(spacing:11) {
                Image(systemName:icon).font(.system(size:15)).frame(width:19).foregroundStyle(color)
                Text(name).font(.system(size:14,weight:selected ? .semibold : .regular))
                Spacer()
                Text(String(count)).font(.system(size:12,weight:.medium)).monospacedDigit().foregroundStyle(selected ? orange : muted)
            }.foregroundStyle(selected ? orange : ink).padding(.horizontal,12).frame(height:35)
            .background(selected ? orange.opacity(0.1) : .clear,in:RoundedRectangle(cornerRadius:9)).contentShape(Rectangle())
        }.buttonStyle(.plain)
    }
    var sidebar: some View {
        VStack(alignment:.leading,spacing:4) {
            HStack(spacing:10) {
                Image(nsImage:NSApp.applicationIconImage).resizable().frame(width:40,height:40)
                Text("拾序").font(.system(size:21,weight:.bold))
            }.padding(.leading,6).padding(.bottom,15)
            Text("事件").padding(.leading,13).padding(.bottom,5)
            ForEach(Grouping.allCases,id: \.self) { s in
                nav(s.rawValue,s.icon,section == s ? orange : muted,section == s,db.items.filter { s.includes($0,now) }.count) {
                    reset(); section = s
                }
            }
            Divider().padding(.horizontal,12).padding(.vertical,10)
            Text("优先级").padding(.leading,13).padding(.bottom,5)
            ForEach(Rank.allCases,id: \.self) { r in
                nav(r.title,"flag.fill",r.color,rank == r,db.items.filter { $0.rank == r && section.includes($0,now) }.count) {
                    rank = rank == r ? nil : r
                }
            }
            Spacer()
            Button { importing = true } label:{
                Label("从备忘录导入",systemImage:"square.and.arrow.down").font(.system(size:14,weight:.medium)).foregroundStyle(ink).padding(.horizontal,12).frame(height:38)
            }.buttonStyle(.plain).padding(.bottom,5)
            Label("数据保存在本机",systemImage:"internaldrive").padding(.leading,12).padding(.bottom,20).help(db.url.path)
        }.font(.system(size:12,weight:.medium)).foregroundStyle(muted).padding(.horizontal,15).padding(.top,44)
            .frame(width:214).background(paper)
    }
    var week: [Date] {
        let offset = (cal.component(.weekday,from:anchor)+5)%7
        return (0..<7).map { cal.date(byAdding:.day,value:$0-offset,to:cal.startOfDay(for:anchor))! }
    }
    var calendar: some View {
        VStack(spacing:12) {
            HStack(spacing:14) {
                Text(dateText(anchor,"yyyy 年 M 月")).font(.system(size:14,weight:.semibold))
                Spacer()
                if day != nil { Button("清除日期") { day = nil }.foregroundStyle(orange) }
                Button { anchor = cal.date(byAdding:.day,value:-7,to:anchor)!; day = nil } label:{ Image(systemName:"chevron.left") }.help("上一周")
                Button("本周") { anchor = Date(); day = nil }
                Button { anchor = cal.date(byAdding:.day,value:7,to:anchor)!; day = nil } label:{ Image(systemName:"chevron.right") }.help("下一周")
            }.buttonStyle(.plain)
            HStack(spacing:6) {
                ForEach(week,id: \.self) { d in
                    let today = cal.isDateInToday(d)
                    let selected = day == d
                    let count = base.filter { item in item.due.map { cal.isDate($0,inSameDayAs:d) } == true }.count
                    Button { day = selected ? nil : d } label:{
                        VStack(spacing:4) {
                            Text(dateText(d,"EEE")).font(.system(size:12)).foregroundStyle(selected ? .white : today ? orange : muted)
                            Text(dateText(d,"d")).font(.system(size:18,weight:.semibold)).foregroundStyle(selected ? .white : today ? orange : ink)
                            Circle().fill(count == 0 ? Color.clear : selected ? .white : orange).frame(width:5,height:5)
                        }.frame(maxWidth:.infinity).frame(height:68)
                            .background(selected ? orange : today ? orange.opacity(0.1) : paper,in:RoundedRectangle(cornerRadius:10)).contentShape(Rectangle())
                    }.buttonStyle(.plain).help("\(dateText(d,"M 月 d 日")) · \(count) 个事件，点击筛选")
                }
            }
        }.padding(.vertical,21)
    }
    func rankMenu(_ item: Item) -> some View {
        RankMenu(rank:item.rank) { rank in
            var changed = item
            changed.rank = rank
            db.save(changed)
        }
    }
    func compactRow(_ item: Item) -> some View {
        HStack(spacing: 12) {
            Button {
                var changed = item
                changed.done.toggle()
                db.save(changed)
            } label: {
                Image(systemName: item.done ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(item.done ? orange : muted).font(.system(size: 16))
            }.accessibilityLabel(item.done ? "恢复待办" : "标记完成")
            Button { edit = item } label: {
                Text(item.title).lineLimit(1).strikethrough(item.done)
                    .foregroundStyle(item.done ? muted : ink)
                    .frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
            }.help(item.title)
            if let due = item.due {
                Text(dateText(due, "yy/MM/dd HH:mm")).font(.caption).monospacedDigit()
                    .foregroundStyle(!item.done && due < now ? .red : muted)
            }
            rankMenu(item)
        }.font(.system(size: 14)).buttonStyle(.plain).padding(.horizontal, 8).frame(height: 35)
        .contextMenu {
            Button("编辑事件") { edit = item }
            Button("删除事件", role: .destructive) { removing = item }
        }
    }
    func row(_ item: Item) -> some View {
        HStack(spacing:14) {
            Button {
                var copy = item; copy.done.toggle(); db.save(copy)
            } label:{
                Image(systemName:item.done ? "checkmark.circle.fill" : "circle").font(.system(size:21)).foregroundStyle(item.done ? orange : Color(white:0.7))
            }.help(item.done ? "恢复待办" : "标记完成")
            Button { edit = item } label:{
                VStack(alignment:.leading,spacing:6) {
                    Text(item.title).font(.system(size:15,weight:.medium)).strikethrough(item.done).foregroundStyle(item.done ? muted : ink).lineLimit(1)
                    HStack(spacing:6) {
                        if let d = item.due {
                            let late = d < now && !item.done
                            Label((late ? "已逾期 · " : "") + dateText(d,"yyyy/MM/dd HH:mm"),systemImage:"clock").foregroundStyle(late ? .red : muted)
                        } else { Text("无截止时间") }
                        if !item.notes.isEmpty { Text("·  "+item.notes).lineLimit(1) }
                    }.font(.system(size:12)).foregroundStyle(muted)
                }.frame(maxWidth:.infinity,alignment:.leading).contentShape(Rectangle())
            }.help("编辑事件")
            rankMenu(item)
            Menu {
                Button("编辑事件") { edit = item }
                Button("删除事件",role:.destructive) { removing = item }
            } label:{ Image(systemName:"ellipsis").frame(width:24,height:25) }.menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
        }.buttonStyle(.plain).padding(.vertical,17).padding(.horizontal,4)
    }
    var main: some View {
        VStack(spacing:0) {
            HStack {
                Text(section.rawValue).font(.system(size:26,weight:.bold))
                Spacer()
                Button { batching = true } label: { Label("批量添加", systemImage: "text.badge.plus") }
                    .controlSize(.large).keyboardShortcut("n", modifiers: [.command, .shift])
                Button(action:add) { Label("添加事件",systemImage:"plus") }.buttonStyle(Primary()).keyboardShortcut("n")
            }
            if section == .list { Color.clear.frame(height: 20) } else { calendar }
            HStack(spacing:12) {
                Text("\(visible.count) 个事件").font(.system(size:14,weight:.semibold))
                Spacer()
                HStack(spacing:6) {
                    Image(systemName:"magnifyingglass")
                    TextField("搜索事件",text:$query).textFieldStyle(.plain).focused($searching)
                    if !query.isEmpty { Button { query = "" } label:{ Image(systemName:"xmark.circle.fill") }.buttonStyle(.plain) }
                }.padding(.horizontal,10).frame(width:175,height:32).background(paper,in:RoundedRectangle(cornerRadius:8)).foregroundStyle(muted)
                Menu {
                    Picker("排序",selection:$sort) {
                        ForEach(Ordering.allCases,id: \.self) { Text($0.rawValue).tag($0) }
                    }.pickerStyle(.inline)
                } label:{ Label(sort.rawValue,systemImage:"arrow.up.arrow.down") }.menuStyle(.borderlessButton).fixedSize()
            }.padding(.bottom,13)
            Divider()
            if visible.isEmpty {
                Spacer()
                Artwork()
                Text(db.items.isEmpty ? "还没有事件" : "没有符合条件的事件").font(.system(size:17,weight:.semibold)).padding(.top,14)
                if db.items.isEmpty {
                    Text(section == .list ? "点「批量添加」，一次写下多条事件" : "点击「添加事件」或按 ⌘N，记下第一件事").foregroundStyle(muted).padding(.top,7)
                } else {
                    Button("查看全部事件",action:reset).buttonStyle(.plain).foregroundStyle(orange).padding(.top,9)
                }
                Spacer()
            } else {
                ScrollView {
                    LazyVStack(spacing:0) {
                        ForEach(visible) { item in
                            if section == .list { compactRow(item) } else { row(item) }
                            Divider()
                        }
                    }
                }
            }
        }.padding(.horizontal,32).padding(.top,45).padding(.bottom,16).frame(maxWidth:.infinity,maxHeight:.infinity).background(.white)
    }
    var body: some View {
        HStack(spacing:0) {
            sidebar
            Divider()
            main
        }.foregroundStyle(ink).tint(orange).ignoresSafeArea().frame(minWidth:820,minHeight:610)
        .onReceive(timer) { now = $0 }
        .sheet(isPresented: $batching) {
            BatchEditor(db: db, priority: rank ?? .medium, deadline: defaultDue) {
                reset()
                section = .list
                sort = .newest
                batching = false
            }
        }
        .sheet(isPresented:$importing) {
            Importer(db:db) { reset(); sort = .newest; importing = false }
        }
        .sheet(item:$edit) { item in
            Editor(item:item,db:db) { saved in
                now = Date()
                if !visible.contains(where:{ $0.id == saved.id }) { reset() }
                edit = nil
            }
        }
        .alert("删除这个事件？",isPresented:Binding(get:{removing != nil},set:{if !$0 { removing = nil }}),presenting:removing) { value in
            Button("取消",role:.cancel) {}
            Button("删除",role:.destructive) { db.save(value,delete:true) }
        } message:{ value in Text("“\(value.title)”删除后无法恢复。") }
        .alert("数据错误",isPresented:Binding(get:{db.error != nil && edit == nil && !importing && !batching},set:{if !$0 { db.error = nil }})) { Button("知道了") {} } message:{ Text(db.error ?? "") }
    }
}
struct Editor: View {
    @State var item: Item
    @ObservedObject var db: Store
    var saved: (Item) -> Void
    @Environment(\.dismiss) var dismiss
    @FocusState var typing: Bool
    var title: String { item.title.trimmingCharacters(in:.whitespacesAndNewlines) }
    var body: some View {
        VStack(alignment:.leading,spacing:21) {
            Text(db.items.contains(where:{$0.id == item.id}) ? "编辑事件" : "添加事件").font(.system(size:21,weight:.bold))
            TextField("事件名称",text:$item.title).textFieldStyle(.roundedBorder).controlSize(.large).focused($typing)
            HStack {
                Text("优先级")
                Spacer()
                RankSelector(selection:$item.rank)
            }
            HStack {
                Toggle("截止时间",isOn:Binding(get:{item.due != nil},set:{ item.due = $0 ? cal.date(bySettingHour:23,minute:59,second:0,of:Date()) : nil })).toggleStyle(.switch)
                Spacer()
                if item.due != nil {
                    DatePicker("截止时间",selection:Binding(get:{item.due ?? Date()},set:{ item.due = $0 }),displayedComponents:[.date,.hourAndMinute]).labelsHidden().datePickerStyle(.field)
                }
            }
            if item.due != nil {
                DatePicker("选择日期",selection:Binding(get:{item.due ?? Date()},set:{item.due = $0}),displayedComponents:.date).datePickerStyle(.graphical).labelsHidden().frame(maxWidth:.infinity)
            }
            TextField("备注（选填）",text:$item.notes,axis:.vertical).lineLimit(2...3).textFieldStyle(.roundedBorder)
            HStack {
                Spacer()
                Button("取消") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("保存") {
                    item.title = title
                    if db.save(item) { saved(item) }
                }.keyboardShortcut(.defaultAction).disabled(title.isEmpty)
            }.controlSize(.large)
        }.padding(26).frame(width:450).tint(orange).onAppear { typing = true }
        .alert("无法保存",isPresented:Binding(get:{db.error != nil},set:{if !$0 { db.error = nil }})) { Button("知道了") {} } message:{ Text(db.error ?? "") }
    }
}
class Delegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}
@main struct Shixu: App {
    @NSApplicationDelegateAdaptor(Delegate.self) var delegate
    var body: some Scene {
        Window("拾序",id:"main") {
            Board().environment(\.locale,Locale(identifier:"zh_CN")).preferredColorScheme(.light)
        }.windowStyle(.hiddenTitleBar).defaultSize(width:980,height:700).windowResizability(.contentMinSize)
    }
}
