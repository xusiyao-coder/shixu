import Foundation
func eventTitles(in text: String) -> [String] {
    text.split(whereSeparator: { $0.isNewline })
        .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
        .filter { !$0.isEmpty }
}

struct Note: Codable, Identifiable {
    var id: String
    var title: String
    var folder: String
    var body: String?
    var events: [Item] {
        var counts = [String:Int]()
        return eventTitles(in: body ?? "").map { text in
            counts[text,default:0] += 1
            return Item(title:text,notes:"来自备忘录 · "+title,source:id+"\n"+text+"\n"+String(counts[text]!))
        }
    }
}
struct ResultSet: Codable {
    var rows: [Note]
    var skipped: Int
}
