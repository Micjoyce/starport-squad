extends RefCounted

const F = preload("res://scripts/factory.gd")

static func make(parent: Node3D, tint: Color) -> MeshInstance3D:
 var beam := F.box(parent,Vector3.ZERO,Vector3(.045,.045,1),F.mat(tint,2.2))
 beam.hide()
 return beam

static func point_between(beam: MeshInstance3D, origin: Vector3, end: Vector3) -> void:
 var distance := origin.distance_to(end)
 if distance<.05:
  beam.hide()
  return
 beam.global_position = (origin+end)*.5
 var axis := (end-origin).normalized()
 beam.look_at(end,Vector3.FORWARD if absf(axis.dot(Vector3.UP))>.98 else Vector3.UP)
 beam.scale = Vector3(1,1,distance)
 beam.show()
