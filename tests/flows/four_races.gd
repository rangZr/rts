extends SceneTree
## Real simulation, no injected victory, damage, construction or training progress.
const Game=preload("res://game/match.gd")
const Catalog=preload("res://game/content/catalog.gd")
const Protocol=preload("res://game/infrastructure/net/protocol.gd")
var failures:=0
var checks:=0

func check(ok:bool,label:String):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func site(game,team):
	for y in range(-6,7):
		for x in range(-7,8):
			var cell=Vector2i(x,y)
			if game.construction.check_site(team,"farm",cell)=="":return cell
	return null

func both(a,b,rows:Array):
	var codes=[]
	for row in rows:
		codes.append(a.session.order(row[0],row[1],row[2],row[3]).code)
	var frame=Protocol.parse(Protocol.step(a.turn+1,a.humans,-1,rows))
	a.step()
	var results=b.session.network_step(frame.mask,Protocol.decode(frame.batch,b.session))
	if not rows.is_empty():
		check(results.map(func(r):return r.code)==codes,"wire result codes "+str(rows))
		for code in codes:check(code==&"ok","accepted "+str(rows)+" "+str(code))
	if a.turn%40==0 or a.winner>=0:
		check(a.fingerprint()==b.fingerprint() and a.rng.state==b.rng.state,"lockstep "+str(a.turn))

func scenario(race:int):
	var a=Game.new(2,81523,0,race)
	var b=Game.new(2,81523,0,race)
	var t=a.teams[0]
	var id=Catalog.roster(race,"camp")[0]
	var cell=site(a,t)
	check(cell!=null,"legal farm site")
	if cell==null:return
	var start_serial=a.serial
	both(a,b,[[0,"farm",cell.x,cell.y],[0,id,0,0],[0,"hero1",0,0]])
	var farm=t.buildings.back()
	check(farm.kind=="farm" and farm.build<1,"site created")
	check(t.trains.size()==1 and t.trains[0].content_id==id,"training started "+id)
	check(t.hero_boost>0 and t.hero_cool.hero1>0,"cast hero skill")
	var built=false
	var deployed=false
	var squad_sent=false
	var landed=false
	while a.turn<5800 and a.winner<0:
		var rows=[]
		if not deployed:
			for u in t.people:
				if u.id>start_serial and u.content_id==id:
					deployed=true
					break
		if deployed and not squad_sent:
			var group=PackedStringArray(["boss"])
			for u in a.combat.troops_of(t):group.append(str(u.id))
			rows.append([0,"~".join(group),0,0])
			squad_sent=true
		both(a,b,rows)
		built=built or farm.build>=1.0
		landed=landed or t.score>0
	check(built,"farm completed "+str(race))
	check(deployed and squad_sent,"deployment "+id)
	check(landed,"player troops damage boss "+id)
	check(a.winner>=0 and a.boss==0 and a.lethal!="","natural settlement")
	check(a.winner==b.winner and a.turn==b.turn and a.lethal==b.lethal,"same winner")
	var final_state=a.fingerprint()
	a.step()
	check(a.fingerprint()==final_state,"winner frozen")
	print("RACE ",race," ",id," tick=",a.turn," winner=",a.winner," lethal=",a.lethal," score=",t.score)

func _initialize():
	for race in 4:scenario(race)
	print("FOUR RACES ",checks," checks, ",failures," failures")
	quit(int(failures>0))
