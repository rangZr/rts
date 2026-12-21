extends SceneTree
const Protocol=preload("res://game/infrastructure/net/protocol.gd")
const Game=preload("res://game/match.gd")
const R=preload("res://game/rules.gd")
const Catalog=preload("res://game/content/catalog.gd")
var failures=0

func check(ok: bool, label: String):
	if not ok:
		printerr("FAIL ",label)
		failures+=1

func _initialize():
	var g=Game.new(0,4201)
	g.boss=5
	for i in [3,2,1,0]:
		g.combat.missile(i,"arrow",Vector2.ZERO,g.CENTER,5,R.STEP)
	g.step()
	check(g.winner==g.priority.find(0),"first lethal hit follows seeded tie order")
	check(g.logbook.size()==1 and g.teams[g.winner].score==5,"no later hits score")
	var frozen=g.fingerprint()
	g.step()
	check(g.fingerprint()==frozen,"winner freezes simulation")
	var a=Game.new(0,973)
	var b=Game.new(0,973)
	var team=a.teams[0]
	var spell=Catalog.get_ability_def(Catalog.get_hero_def(Catalog.RACES[0].hero).abilities[0])
	var mana=team.mana
	check(a.session.order(0,"hero1").ok and team.mana==mana-spell.cost,"hero cost")
	check(team.hero_boost==8.0 and team.hero_cool.hero1==spell.cooldown,"hero boost and cooldown")
	a.step()
	b.session.network_step(1,Protocol.decode([[0,"hero1",0,0]],b.session))
	var id=team.people.back().id
	var post=a.posts[0]
	var order="capture~"+str(id)
	check(a.session.order(0,order,post.id).ok,"capture")
	a.step()
	b.session.network_step(1,Protocol.decode([[0,order,post.id,0]],b.session))
	for i in 140:
		a.step()
		b.session.network_step(1,Protocol.decode([],b.session))
	check(a.fingerprint()==b.fingerprint() and team.hero_cool==b.teams[0].hero_cool,"peer movement and abilities")
	var guard=a.monsters.filter(func(m):return m.kind=="guardian")[0]
	var poi=a.lookup[guard.post_id]
	var guards=poi.guards_left
	a.combat.hit(guard,guard.hp,0)
	check(poi.guards_left==guards-1,"bound guardian death")
	# A cached target must be discarded as soon as a guardian kills it.
	var c=Game.new(1,7071)
	var first=c.monsters[0]
	var post_c=c.lookup[first.post_id]
	var ally=c.teams[0].people[-1]
	var second=c.teams[0].people[-2]
	ally.p=post_c.p
	ally.hp=1
	second.p=post_c.p+Vector2(5,0)
	var hp=second.hp
	for guard_c in c.monsters:
		if guard_c.post_id==post_c.id:guard_c.p=post_c.p
	c.objective.guardian_step(R.STEP)
	check(ally.hp<=0 and second.hp<hp,"guardians retarget after a lethal hit")
	print("COMBAT ",failures," failures")
	quit(int(failures>0))
