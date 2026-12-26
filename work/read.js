function run(ids) {
    const app = Application("com.apple.Notes")
    const rows = []
    let skipped = 0
    if (ids.length === 0) {
        const notes = app.notes()
        for (let i=0; i<notes.length; i++) {
            try {
                const note = notes[i]
                if (note.passwordProtected()) { skipped++; continue }
                const folder = note.container().name()
                if (["Recently Deleted","最近删除","最近刪除"].indexOf(folder) >= 0) continue
                rows.push({id:note.id(),title:note.name() || "未命名",folder:folder})
            } catch(e) { skipped++ }
        }
    } else {
        for (let i=0; i<ids.length; i++) {
            try {
                let note = app.notes.byId(ids[i])
                try { if (note.id() !== ids[i]) throw Error() } catch (_) { note = app.notes.whose({id:ids[i]})()[0] }
                if (note.passwordProtected()) { skipped++; continue }
                rows.push({id:ids[i],title:note.name() || "未命名",folder:note.container().name(),body:note.plaintext() || ""})
            } catch(e) { skipped++ }
        }
    }
    return JSON.stringify({rows:rows,skipped:skipped})
}
