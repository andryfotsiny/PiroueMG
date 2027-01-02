extends SceneTree
# Étape 1 de « Vraie conduite » : caméra, vibration, vent, pneus, bornes et poteaux
func _initialize(): ReglagesJoueur.actuels().volume=0.0; change_scene_to_file("res://modes/balade/route_rn7.tscn"); create_timer(1.0).timeout.connect(suite)
func ok(n,v): print("OK   " if v else "ECHEC ",n)
func rouler(b,v,n):
	var a=[]
	for i in n: b.moto.vitesse=v; await process_frame; a.append(b.camera.v_offset)
	return a
func poser(b,i): var v=b.route.points[i+4]-b.route.points[i]; b.moto.placer(b.route.points[i],atan2(-v.x,-v.z)); b._indice_route=i; b.camera.suivre(b.moto,1.0)
func suite():
	var b=current_scene; var c=b.camera; var r=ReglagesJoueur.actuels(); var R=b.rn7; var son=b.moto.get_node("SonRoues"); b.pilote=null
	poser(b,1180); var a=await rouler(b,0.0,20); ok("arrêté : image normale, rien ne tremble, pas de vent",is_equal_approx(c.fov,66.0) and a.max()==0.0 and son.force_vent==0.0)
	a=await rouler(b,6.0,20); ok("à la vitesse de la cour, la vue ne change pas",is_equal_approx(c.fov,66.0) and a.max()<.001 and son.force_vent<.1)
	a=await rouler(b,14.0,20); var p50=son.force_pneus; var v50=son.force_vent
	poser(b,1180); a=await rouler(b,29.0,60); var petite=a.max()-a.min(); ok("à 105 : image ouverte à 80°, elle tremble (%.1f mm)"%(petite*1000),absf(c.fov-80)<.5 and petite>.004 and petite<.03)
	ok("vent et pneus plus forts à 105 qu'à 50 (%.2f et %.2f contre %.2f et %.2f)"%[son.force_vent,son.force_pneus,v50,p50],son.force_vent>v50*3 and son.force_pneus>p50*1.4)
	r.vibration=0; poser(b,1180); a=await rouler(b,29.0,30); ok("vibration : non",a.max()==0.0 and a.min()==0.0)
	var h=[]
	for i in 3: r.hauteur_camera=i; poser(b,1180); await rouler(b,29.0,3); h.append(c.position.y-b.moto.position.y)
	print("hauteurs de caméra : %.2f %.2f %.2f m"%h); ok("trois hauteurs",h[0]<h[1]-.4 and h[1]<h[2]-.4 and h[0]>1.2); r.hauteur_camera=1; r.vibration=1
	# bornes et poteaux : jamais sur le goudron, un poteau arrête la moto
	var D=b.route_3d.decor._morceaux; var n=[0,0]; var mal=0; var pot=null
	for k in D:
		var q=D[k]["reperes"]
		for i in range(0,q.size(),4):
			var p=R.points[int(q[i+1])]+R.droites[int(q[i+1])]*float(q[i+2])*float(q[i+3]); n[int(q[i])]+=1; mal+=int(R.eloignement(p)<R.largeur(p)/2+.5)
			if pot==null and q[i]==1 and p.distance_to(b.moto.position)<150: pot=[p,int(q[i+1])]
	print("%d bornes, %d poteaux"%n); ok("aucun sur le goudron",mal==0 and n[0]>100 and n[1]>60)
	var tir=PhysicsRayQueryParameters3D.create(R.points[pot[1]]+Vector3(0,1,0),pot[0]+Vector3(0,1,0)); ok("un poteau arrête la moto",not b.get_world_3d().direct_space_state.intersect_ray(tir).is_empty())
	c.guidon=true; poser(b,1180); await rouler(b,29.0,5); ok("vue guidon ouverte aussi",absf(c.fov-86)<.5); b.vue.regarder_librement(true); await process_frame; ok("vue libre : rien ne tremble",c.v_offset==0.0 and c.h_offset==0.0); quit()
