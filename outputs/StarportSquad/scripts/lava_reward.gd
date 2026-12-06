extends RefCounted

const TRIAL_SECONDS := 7 * 24 * 60 * 60
var path := "user://lava_event.cfg"
var claimed_at := 0
var permanent := false

func load_progress() -> void:
 var data := ConfigFile.new()
 if data.load(path) == OK:
  claimed_at = maxi(0, int(data.get_value("kit", "claimed_at", 0)))
  permanent = bool(data.get_value("kit", "permanent", false))

func remaining(now: int) -> int:
 if claimed_at == 0:
  return 0
 return clampi(claimed_at + TRIAL_SECONDS - now, 0, TRIAL_SECONDS)

func claim(now: int) -> bool:
 if claimed_at > 0 or now <= 0:
  return false
 if not persist(now, permanent):
  return false
 claimed_at = now
 return true

func unlock() -> bool:
 if permanent:
  return true
 if not persist(claimed_at, true):
  return false
 permanent = true
 return true

func persist(claim_time: int, unlocked: bool) -> bool:
 var data := ConfigFile.new()
 data.set_value("kit", "claimed_at", claim_time)
 data.set_value("kit", "permanent", unlocked)
 if data.save(path + ".tmp") != OK:
  return false
 return DirAccess.rename_absolute(path + ".tmp", path) == OK
