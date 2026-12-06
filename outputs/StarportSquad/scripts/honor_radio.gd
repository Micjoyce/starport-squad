extends RefCounted

const NAMES := ["露米 · 医疗", "岚雀 · 侦察", "磐石 · 支援"]
var voice_ids: PackedStringArray
var spoken := true
var preferred_voice := ""

func _init() -> void:
 if DisplayServer.get_name()!="headless":
  voice_ids = DisplayServer.tts_get_voices_for_language("zh")
  for id in voice_ids:
   if id.ends_with(".Tingting"):
    preferred_voice = id
    break

func reply(text: String) -> Dictionary:
 var words := text.strip_edges().to_lower()
 if "跟" in words or "过来" in words:
  return {"speaker":2,"order":"follow","text":"收到。小队跟你移动，保持间距。"}
 if "守" in words or "顶" in words or "掩护" in words:
  return {"speaker":2,"order":"hold","text":"这里交给我。队伍占住当前位置，拦住靠近的机器人。"}
 if "攻" in words or "冲" in words:
  return {"speaker":1,"order":"advance","text":"我会找最近的警卫。小队向目标推进。"}
 if "血" in words or "医疗" in words or "治疗" in words:
  return {"speaker":0,"order":"heal","text":"需要补给就按 Q 打开超市。我先帮你修复一点护盾。"}
 if "辐射" in words or "防护" in words:
  return {"speaker":1,"order":"","text":"辐射区先穿防护服。侦测光会把脚下隐蔽的训练雷照成蓝色。"}
 return {"speaker":1,"order":"","text":"我在监听。可以问我护盾、辐射，或输入跟随、驻守、进攻来指挥小队。"}

func speak(index: int, text: String) -> void:
 if not spoken or voice_ids.is_empty():
  return
 var voice := preferred_voice if not preferred_voice.is_empty() else voice_ids[index%voice_ids.size()]
 DisplayServer.tts_speak(text,voice,78,[1.13,1.02,.87][index],1.0,index,false)
