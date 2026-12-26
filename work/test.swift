import Foundation
@main struct Test {
 static func main() {
 let file = URL(fileURLWithPath:"work/test-\(UUID()).json")
 let store = Store(file)
 let now = Date()
 var a = Item(title:"事件",rank:.low,due:now.addingTimeInterval(-60))
 let b = Item(title:"第二个",rank:.high,due:now.addingTimeInterval(86400))
 assert(store.save(a) && store.save(b))
 assert(Grouping.late.includes(a,now) && Grouping.next.includes(b,now))
 assert(store.items.sorted(by:Ordering.priority.before).first == b)
 assert(store.items.sorted(by:Ordering.deadline.before).first == a)
 a.rank = .high; a.done = true; a.notes = "测试"
 assert(store.save(a))
 let loaded = Store(file)
 assert(loaded.items.count == 2 && loaded.items.contains(a))
 assert(Grouping.done.includes(a,now) && !Grouping.late.includes(a,now))
 assert(loaded.save(a,delete:true) && Store(file).items == [b])
 let result = try! JSONDecoder().decode(ResultSet.self,from:Data(contentsOf:URL(fileURLWithPath:"work/result.json")))
 let batch = result.rows.flatMap { $0.events }
 assert(batch.map { $0.title } == ["标题","任务","任务"])
 assert(loaded.addBatch(batch) && loaded.addBatch(batch))
 assert(Store(file).items.count == 4)
 print("PASS")
 }
}
