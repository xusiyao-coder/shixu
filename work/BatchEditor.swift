import SwiftUI

struct BatchEditor: View {
    @ObservedObject var db: Store
    @State var priority: Rank
    @State var deadline: Date?
    let didSave: () -> Void

    @State private var draft = ""
    @FocusState private var writing: Bool
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let titles = eventTitles(in: draft)
        VStack(alignment: .leading, spacing: 18) {
            Text("批量添加事件").font(.system(size: 22, weight: .bold))
            HStack {
                Text("每行一个事件，可直接粘贴清单。")
                Spacer()
                Text("\(titles.count) 条").monospacedDigit()
            }.foregroundStyle(muted)
            TextEditor(text: $draft)
                .font(.system(size: 15))
                .lineSpacing(4)
                .scrollContentBackground(.hidden)
                .padding(8)
                .background(paper, in: RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(line))
                .accessibilityLabel("事件清单，每行一个事件")
                .focused($writing)
            HStack {
                Text("优先级")
                Spacer()
                RankSelector(selection:$priority)
            }
            HStack {
                Toggle("统一截止时间", isOn: Binding(
                    get: { deadline != nil },
                    set: { enabled in
                        deadline = enabled ? cal.date(bySettingHour: 23, minute: 59, second: 0, of: Date()) : nil
                    }
                )).toggleStyle(.switch)
                Spacer()
                if deadline != nil {
                    DatePicker("截止时间", selection: Binding(get: { deadline ?? Date() }, set: { deadline = $0 }),
                               displayedComponents: [.date, .hourAndMinute]).labelsHidden()
                }
            }
            Divider()
            HStack {
                Button("取消") { dismiss() }.keyboardShortcut(.cancelAction)
                Spacer()
                Button("添加 \(titles.count) 条事件") {
                    let created = Date()
                    let items = titles.map { Item(title: $0, rank: priority, due: deadline, created: created) }
                    if db.addBatch(items) { didSave() }
                }.keyboardShortcut(.return, modifiers: .command).disabled(titles.isEmpty)
                    .buttonStyle(.borderedProminent).help("⌘↩ 添加整份清单")
            }.controlSize(.large)
        }.padding(26).frame(width: 515, height: 456).tint(orange)
            .onAppear { writing = true }
            .alert("无法保存事件", isPresented: Binding(get: { db.error != nil }, set: { if !$0 { db.error = nil } })) {
                Button("知道了") {}
            } message: { Text(db.error ?? "") }
    }
}
