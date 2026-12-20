extends Node
func path_for(slot):
	return "user://life.save" if slot==0 else "user://slot%d.save"%slot

func read(slot=0):
	var path=path_for(slot)
	for name in [path, path+".bak"]:
		if FileAccess.file_exists(name):
			var f=FileAccess.open(name,FileAccess.READ)
			if f:
				var state=f.get_var()
				if state is Dictionary and state.get("version")==1:
					return state
	return {}

func write(state,slot=0):
	var path=path_for(slot)
	var f=FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not f: return false
	f.store_var(state)
	f.flush()
	if f.get_error()!=OK: return false
	f.close()
	var dir=DirAccess.open("user://")
	if dir.file_exists(path):
		if dir.file_exists(path+".bak"): dir.remove(path+".bak")
		if dir.rename(path,path+".bak")!=OK: return false
	return dir.rename(path+".tmp",path)==OK

func erase(slot):
	var dir=DirAccess.open("user://")
	for suffix in ["",".bak"]:
		var path=path_for(slot)+suffix
		if dir.file_exists(path): dir.remove(path)
