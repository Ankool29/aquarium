class_name SaveGame
extends RefCounted
## Sauvegarde du bac (étape 7) : copie les variables de script « simples » d'un objet
## (nombres, textes, vecteurs, tableaux et dictionnaires de ces types) et les remet en place.
## Les liens vers d'autres objets (textures, nœuds, génomes) sont traités à part par le bac.

const PATH := "user://bac.save"
const VERSION := 1


static func dump(o: Object, skip: Array = []) -> Dictionary:
	var d := {}
	for p in o.get_property_list():
		if not (p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		var n: String = p.name
		if n in skip:
			continue
		var v = o.get(n)
		if _plain(v):
			d[n] = v
	return d


static func restore(o: Object, d: Dictionary) -> void:
	for n in d:
		var cur = o.get(n)
		if typeof(cur) == TYPE_ARRAY and cur.is_typed():
			cur.assign(d[n])
		else:
			o.set(n, d[n])


static func _plain(v) -> bool:
	match typeof(v):
		TYPE_OBJECT, TYPE_CALLABLE, TYPE_SIGNAL, TYPE_RID:
			return false
		TYPE_ARRAY:
			for e in v:
				if not _plain(e):
					return false
		TYPE_DICTIONARY:
			for e in v.values():
				if not _plain(e):
					return false
	return true


static func write(data: Dictionary) -> void:
	var f := FileAccess.open(PATH + ".tmp", FileAccess.WRITE)
	if f == null:
		return
	f.store_var(data)
	f.close()
	DirAccess.rename_absolute(PATH + ".tmp", PATH)   # pas de fichier à moitié écrit si le jeu est tué


static func read() -> Dictionary:
	if not FileAccess.file_exists(PATH):
		return {}
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		return {}
	var d = f.get_var()
	if typeof(d) != TYPE_DICTIONARY or d.get("version", 0) != VERSION:
		return {}
	return d


static func erase() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)
