extends SceneTree
var b; var t:=0.0; var n:=0.0
func _initialize():
	b=load("res://modes/balade/balade.tscn").instantiate(); root.add_child(b)
func _physics_process(dt):
	t+=dt
	if b.pilote==null: b.pilote=PiloteAuto.new()
	if t>=n: n+=1.0; print("pos %.1f %.2f %.2f v%.2f"%[t,b.moto.position.x,-b.moto.position.z,b.moto.vitesse])
	return t>16.0
