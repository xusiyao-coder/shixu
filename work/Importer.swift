import SwiftUI
struct Importer: View {
    @ObservedObject var db: Store
    var finished: () -> Void
    @Environment(\.dismiss) var dismiss
    @State var notes: [Note] = []
    @State var selection = Set<String>()
    @State var events: [Item] = []
    @State var chosen = Set<UUID>()
    @State var loading = false
    @State var preview = false
    @State var message = ""
    @State var search = ""
    @State var priority = Rank.medium
    var filtered: [Note] { notes.filter { search.isEmpty || ($0.title+$0.folder).localizedCaseInsensitiveContains(search) } }
    func prepare(_ result:ResultSet) {
        let all = result.rows.flatMap { $0.events }
        let keys = Set(db.items.compactMap { $0.source })
        events = all.filter { !keys.contains($0.source ?? "") }
        chosen = Set(events.map { $0.id })
        preview = true
        message = "每个非空行生成一条事件，含标题行。已跳过 \(all.count-events.count) 条重复事件。"
        if result.skipped > 0 { message += " 有 \(result.skipped) 篇无法读取。" }
        if all.isEmpty { message = "未读到文字，请检查所选笔记是否已锁定或只有附件。" }
    }
    func read(_ ids: [String]) {
        loading = true
        message = ""
        DispatchQueue.global(qos:.userInitiated).async {
            let task = Process()
            task.executableURL = URL(fileURLWithPath:"/usr/bin/osascript")
            task.arguments = ["-l","JavaScript",Bundle.main.path(forResource:"read",ofType:"js")!] + ids
            let pipe = Pipe()
            task.standardOutput = pipe
            task.standardError = pipe
            do {
                try task.run()
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                task.waitUntilExit()
                let result = try JSONDecoder().decode(ResultSet.self,from:data)
                DispatchQueue.main.async {
                    loading = false
                    if ids.isEmpty {
                        notes = result.rows
                        selection = []
                        message = notes.isEmpty ? "没有可读取的备忘录。" : "仅获取列表，勾选后点「预览」读取正文。"
                        if result.skipped > 0 { message += " 已跳过 \(result.skipped) 篇锁定或无法读取的笔记。" }
                    } else { prepare(result) }
                }
            } catch {
                DispatchQueue.main.async {
                    loading = false
                    message = "读取失败。请在「系统设置 → 隐私与安全性 → 自动化」允许拾序访问备忘录，再点刷新。也可以复制正文后点「粘贴文本」。"
                }
            }
        }
    }
    var body: some View {
        VStack(alignment:.leading,spacing:15) {
            Text(preview ? "预览事件" : "从备忘录导入").font(.system(size:22,weight:.bold))
            Text("仅复制文字，保留原备忘录。图片和附件不会导入。").foregroundStyle(.secondary)
            if loading {
                ProgressView("正在读取备忘录…").frame(maxWidth:.infinity,maxHeight:.infinity)
            } else {
                if preview {
                    HStack {
                        Button(chosen.count == events.count ? "取消全选" : "全选") {
                            chosen = chosen.count == events.count ? [] : Set(events.map { $0.id })
                        }
                        Spacer()
                        RankSelector(selection:$priority).accessibilityLabel("初始优先级")
                    }
                    List(events) { e in
                        Toggle(isOn:Binding(get:{chosen.contains(e.id)},set:{ on in
                            if on { chosen.insert(e.id) } else { chosen.remove(e.id) }
                        })) {
                            VStack(alignment:.leading,spacing:4) {
                                Text(e.title).textSelection(.enabled)
                                Text(e.notes).font(.caption).foregroundStyle(.secondary)
                            }.padding(.vertical,4)
                        }
                    }
                } else {
                    HStack {
                        TextField("搜索标题或文件夹",text:$search).textFieldStyle(.roundedBorder)
                        Button("刷新") { read([]) }
                        Button("粘贴文本") {
                            if let text = NSPasteboard.general.string(forType:.string), !text.isEmpty {
                                prepare(ResultSet(rows:[Note(id:"paste",title:"粘贴文本",folder:"",body:text)],skipped:0))
                            } else { message = "剪贴板中没有文字。" }
                        }
                    }
                    List(filtered) { n in
                        Toggle(isOn:Binding(get:{selection.contains(n.id)},set:{ on in
                            if on { selection.insert(n.id) } else { selection.remove(n.id) }
                        })) {
                            HStack {
                                Text(n.title).lineLimit(1)
                                Spacer()
                                Text(n.folder).foregroundStyle(.secondary).lineLimit(1)
                            }.padding(.vertical,5)
                        }
                    }
                }
                Text(message).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal:false,vertical:true)
            }
            HStack {
                Button("取消") { dismiss() }.keyboardShortcut(.cancelAction)
                Spacer()
                if preview {
                    Button("上一步") { preview = false; message = "" }
                    Button("导入 \(chosen.count) 条事件") {
                        let batch = events.filter { chosen.contains($0.id) }.map { e -> Item in
                            var copy = e; copy.rank = priority; return copy
                        }
                        if db.addBatch(batch) { finished() }
                    }.disabled(chosen.isEmpty).keyboardShortcut(.defaultAction)
                } else {
                    Button("预览（\(selection.count) 篇）") { read(notes.map { $0.id }.filter { selection.contains($0) }) }
                        .disabled(selection.isEmpty || loading).keyboardShortcut(.defaultAction)
                }
            }.controlSize(.large)
        }.frame(width:530,height:490).padding(26).tint(orange).onAppear { read([]) }
        .alert("导入失败",isPresented:Binding(get:{db.error != nil},set:{if !$0 {db.error = nil}})) { Button("知道了") {} } message:{ Text(db.error ?? "") }
    }
}
