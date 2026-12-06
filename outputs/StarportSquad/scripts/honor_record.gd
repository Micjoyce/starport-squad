extends RefCounted

var path := "user://honor_profile.cfg"
var scores: Array = []
var skins: Array = ["星港白"]
var selected := "星港白"
var custom := PackedStringArray()
var designs := {}
const PARTS := ["胸甲","护腿","靴子"]

func read() -> void:
 var file := ConfigFile.new()
 if file.load(path)!=OK:
  return
 scores = file.get_value("honor","scores",[])
 skins = file.get_value("honor","skins",["星港白"])
 selected = file.get_value("honor","selected","星港白")
 custom = file.get_value("honor","custom",PackedStringArray())
 designs = file.get_value("honor","designs",{})
 if custom.size()==64 and not designs.has("我的图案"):
  designs["我的图案"] = {"胸甲":custom.duplicate()}

func write() -> bool:
 var file := ConfigFile.new()
 file.set_value("honor","scores",scores)
 file.set_value("honor","skins",skins)
 file.set_value("honor","selected",selected)
 file.set_value("honor","custom",custom)
 file.set_value("honor","designs",designs)
 if file.save(path+".tmp")!=OK:
  return false
 return DirAccess.rename_absolute(path+".tmp",path)==OK

func finish(score: int, skin: String) -> bool:
 var old_scores := scores.duplicate()
 var old_skins := skins.duplicate()
 scores.append(score)
 scores.sort()
 scores.reverse()
 if scores.size()>5: scores.resize(5)
 if not skin in skins:
  skins.append(skin)
 if write(): return true
 scores = old_scores
 skins = old_skins
 return false
