extends Control

var sector: Node3D

func _ready() -> void:
 mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_delta: float) -> void:
 visible = is_instance_valid(sector) and sector.built and sector.active and not sector.modal.visible
 if visible: queue_redraw()

func _draw() -> void:
 if not is_instance_valid(sector) or not sector.built: return
 var center := Vector2(71,71)
 draw_circle(center,70,Color("142633e4"))
 draw_arc(center,70,0,TAU,40,Color("78a9b8"),1.4,true)
 draw_arc(center,35,0,TAU,32,Color("416476"),1.0,true)
 draw_line(Vector2(1,71),Vector2(141,71),Color("416476"))
 draw_line(Vector2(71,1),Vector2(71,141),Color("416476"))
 var at: Vector3 = sector.player.position
 for unit in sector.enemies+sector.allies:
  var p: Vector3 = unit.node.position-at
  var delta := Vector2(p.x,p.z)*1.4
  if delta.length()<66:
   var friendly: bool = unit.node.collision_layer==8
   draw_circle(center+delta,3.7,Color.AQUAMARINE if friendly else (Color.WHITE if unit.surrendered else Color.SALMON))
 var forward: Vector3 = -sector.player.global_basis.z
 draw_line(center,center+Vector2(forward.x,forward.z)*11.0,Color.GOLD,2.2,true)
 draw_circle(center,3.7,Color.GOLD)
