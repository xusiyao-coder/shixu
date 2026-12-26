import Foundation
import Combine

enum Rank: Int, Codable, CaseIterable {
    case high, medium, low
    var title: String { ["高优先级","中优先级","低优先级"][rawValue] }
}
struct Item: Identifiable, Codable, Equatable {
    var id = UUID()
    var title = ""
    var rank = Rank.medium
    var due: Date?
    var notes = ""
    var done = false
    var created = Date()
    var source: String?
}
enum Grouping: String, CaseIterable {
    case list = "清单页", all = "全部事件", today = "今天到期", next = "未来 7 天", late = "已逾期", done = "已完成"
    var icon: String {
        switch self {
        case .list: return "checklist"
        case .all: return "tray"
        case .today: return "sun.max"
        case .next: return "calendar"
        case .late: return "clock.badge.exclamationmark"
        case .done: return "checkmark.circle"
        }
    }
    func includes(_ item: Item, _ now: Date) -> Bool {
        let c = Calendar.current
        switch self {
        case .list, .all: return true
        case .done: return item.done
        case .today: return !item.done && item.due.map { c.isDate($0,inSameDayAs:now) } == true
        case .late: return !item.done && (item.due ?? .distantFuture) < now
        case .next:
            return !item.done && item.due.map { $0 >= now && $0 < c.date(byAdding:.day,value:7,to:c.startOfDay(for:now))! } == true
        }
    }
}
enum Ordering: String, CaseIterable {
    case priority = "优先级", deadline = "截止时间", newest = "创建时间"
    func before(_ a: Item, _ b: Item) -> Bool {
        if a.done != b.done { return !a.done }
        if self == .priority && a.rank != b.rank { return a.rank.rawValue < b.rank.rawValue }
        if self != .newest && a.due != b.due { return (a.due ?? .distantFuture) < (b.due ?? .distantFuture) }
        return a.created > b.created
    }
}
final class Store: ObservableObject {
    @Published private(set) var items: [Item] = []
    @Published var error: String?
    private var readable = true
    let url: URL
    init(_ file: URL? = nil) {
        url = file ?? FileManager.default.urls(for:.applicationSupportDirectory,in:.userDomainMask)[0].appendingPathComponent("Shixu/events.json")
        do { items = try JSONDecoder().decode([Item].self,from:Data(contentsOf:url)) }
        catch let err as CocoaError where err.code == .fileReadNoSuchFile { }
        catch { readable = false; self.error = "无法读取事件，已暂停写入以保护原文件。\n\(url.path)\n\(error.localizedDescription)" }
    }
    @discardableResult func save(_ item: Item, delete: Bool = false) -> Bool {
        guard readable else { error = "请检查数据文件并重新打开拾序。\n\(url.path)"; return false }
        var list = items
        if let index = list.firstIndex(where: { $0.id == item.id }) {
            if delete { list.remove(at: index) } else { list[index] = item }
        } else if !delete {
            list.append(item)
        }
        return commit(list)
    }
    func addBatch(_ batch:[Item]) -> Bool {
        guard readable else { error = "无法读取原有数据，已停止导入"; return false }
        var keys = Set(items.compactMap { $0.source })
        return commit(items + batch.filter { item in
            guard let key = item.source else { return true }
            return keys.insert(key).inserted
        })
    }
    private func commit(_ list:[Item]) -> Bool {
        do {
            try FileManager.default.createDirectory(at:url.deletingLastPathComponent(),withIntermediateDirectories:true)
            try JSONEncoder().encode(list).write(to:url,options:.atomic)
            items = list
            return true
        } catch { self.error = "保存失败：\(error.localizedDescription)"; return false }
    }
}
