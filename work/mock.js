function Application() {
 const note={id:()=>"id",passwordProtected:()=>false,name:()=>"标题",plaintext:()=>"标题\r\n\n   \n任务\n任务",container:()=>({name:()=>"本机"})}
 const notes=()=>[note]
 notes.byId=()=>note
 return {notes}
}
if (JSON.parse(run([])).rows.length!==1) throw Error()
console.log(run(["id"]))
