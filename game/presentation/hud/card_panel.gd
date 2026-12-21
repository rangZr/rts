extends RefCounted
const Zh=preload("res://game/content/text/zh_cn.gd")
const Content=preload("res://game/content/catalog.gd")
const Paint=preload("res://game/presentation/theme/palette.gd")

static func artwork(hud,k:String,p:Vector2,tint:Color):
	if k in Paint.R.MODEL:
		var key=str(hud.game.viewer)+"/"+Paint.R.MODEL[k]
		var img=hud.tex(key)
		var mag=48.0/maxf(img.get_width()*0.78,img.get_height()*0.8)
		hud.picture(key,p-Vector2(0,3),mag,tint)
		if k=="bolt":
			hud.gem(p-Vector2(0,18),7,Paint.INK)
			hud.gem(p-Vector2(0,18),5,Paint.CYAN)
		elif k=="beacon":hud.gem(p-Vector2(0,15),5,Paint.GOLD)
		elif k in ["wood","market","mine","mill"]:
			hud.icon({"wood":"wood","market":"gold","mine":"ore","mill":"food"}[k],p+Vector2(12,7),23,tint)
	elif k in Paint.R.TROOPS or Content.get_unit_def(k)!=null:
		var resolved_key:=str(k)
		var definition=Content.get_unit_def(resolved_key)
		if definition==null:
			resolved_key=hud.game.content_id_for(hud.home,resolved_key)
			definition=Content.get_unit_def(resolved_key)
		var runtime=hud.game.runtime_mechanic_key(resolved_key,str(k))
		var supplied:String=str(hud.game.unit_art_key(resolved_key))
		if supplied!="" and ResourceLoader.exists("res://art/"+supplied+".png"):
			hud.anim(supplied,p,Vector2(192,192),0,0.52,Vector2(0.5,0.56),false,tint)
			if runtime in ["mage"] or (definition!=null and definition.role=="caster"):hud.gem(p+Vector2(14,-9),6,Color("e3a8ff"))
			if runtime=="raider" or (definition!=null and definition.role=="cavalry"):hud.gem(p+Vector2(13,-13),6,Paint.DANGER)
			return
		var model=str(definition.visual_key) if definition!=null else Paint.R.PERSON[runtime]
		var size=320 if runtime=="spear" else 192
		hud.anim(str(hud.game.viewer)+"/"+model+"_idle",p,Vector2(size,size),0,0.34 if runtime=="spear" else 0.52,Vector2(0.5,0.43 if runtime=="spear" else 0.5),false,tint)
		if runtime in ["mage"] or (definition!=null and definition.role=="caster"):hud.gem(p+Vector2(14,-9),6,Color("e3a8ff"))
		if runtime=="raider" or (definition!=null and definition.role=="cavalry"):hud.gem(p+Vector2(13,-13),6,Paint.DANGER)
	elif k in ["meteor","thunder","arcana"]:
		var which={"meteor":"fireball","thunder":"lightning_strike","arcana":"rune_ring"}[k]
		hud.anim("magic/"+which,p,Vector2(64,64),4,0.80 if k=="thunder" else 1.0,Vector2(0.5,0.5),false,tint)
	elif k=="farm":
		hud.cutbox(Rect2(p.x-22,p.y-13,44,32),Color("975537"),3)
		for dx in [-12,0,12]:
			hud.picture("world/rice4",p+Vector2(dx,-3),1.55,tint)
	elif k=="rally":
		hud.box(p.x-11,p.y-17,4,40,Color("c6924c"))
		hud.box(p.x-8,p.y-15,29,17,Paint.R.FLAG[hud.game.viewer])
		hud.box(p.x-8,p.y-15,29,3,Paint.R.TINT[hud.game.viewer])
		hud.gem(p+Vector2(-10,-19),6,Paint.GOLD)
		hud.gem(p+Vector2(4,-5),4,Paint.FOAM)
	elif k=="crown":hud.crown(p,1.3)
	else:
		hud.icon({"trade":"gold","wealth":"gold","navy":"ui/i6","repair":"build"}.get(k,"build"),p,37,tint)

static func card(hud,k:String,r:Rect2,key:String,action:bool,title:String=""):
	if k.is_empty():return
	var enabled=hud.game.can(hud.home,k)==""
	var selected=hud.app.placement==k or (k=="rally" and hud.app.flag_mode)
	var cd:float=hud.home.cool.get(k,0.0)
	var hot=hud._add(r,k)
	var clr=(Color("274960") if action else Color("274156")) if enabled else Color("1b3144")
	var edge=Color("48677c")
	if k=="thunder":clr=Color("1a455b") if enabled else Color("183146")
	if k=="meteor":clr=Color("5f3639") if enabled else Color("372938")
	var recommended=not hud.game.meadow and k=="bolt" and hud.app.show_info and not hud.app.stats[1] and hud.home.counts.get(k,0)==0 and hud.app.placement=="" and hud.game.phase==0
	if recommended:
		edge=Paint.GOLD.lerp(Color("ef9a49"),(1.0+cos(hud.time*4))*0.5)
		clr=Color("365564")
	if hot or selected:
		edge=Paint.GOLD
		clr=clr.lightened(0.12)
	hud.cutbox(r,edge,4)
	hud.cutbox(r.grow(-2),clr,3)
	var mid=r.get_center()
	var tint=Color.WHITE if enabled else Color(0.56,0.63,0.68)
	var compact=r.size.y<45
	if compact:
		hud.gem(mid-Vector2(0,8),7,Color("87bfd0") if enabled else Color("526874"))
	else:
		if k in Paint.R.SKILLS or k in ["crown","trade","repair"]:
			hud.gem(mid-Vector2(0,12),13,Paint.R.RACE_TINT[hud.home.race] if enabled else Color("526874"))
			hud.icon({"wealth":"gold","navy":"sword","arcana":"ui/i6","crown":"build","trade":"gold","repair":"build"}.get(k,"build"),mid-Vector2(0,12),27,tint)
		else:hud._artwork(k,mid-Vector2(0,12),tint)
	if recommended:
		var pos_tip=r.position+Vector2(67,10+3*sin(hud.time*4))
		hud.gem(pos_tip,6,Paint.GOLD)
		hud.gem(pos_tip,3,Paint.INK)
	if cd>0:
		var max_cd:float={"thunder":14,"meteor":24,"verdict":120}.get(k,20)
		var h=(r.size.y-4)*clampf(cd/max_cd,0,1)
		hud.box(r.position.x+2,r.end.y-h-2,r.size.x-4,h,Color("081a2aa0"))
		hud.label("%.1f"%cd,mid-Vector2(0,4),18,Paint.FOAM,1,3)
	var price=hud.game.price(hud.home,k)
	var text=title if title!="" else (hud.game.unit_label(hud.home,k) if k in Paint.R.TROOPS or Content.get_unit_def(k)!=null else Paint.R.NAME.get(k,k))
	if k in Paint.R.SKILLS:text+=str(hud.home.tech[k])
	hud.label(text,Vector2(mid.x,r.end.y-(13 if compact else 17)),13 if compact else 15,Paint.GOLD if selected or hot else (Paint.PAPER if enabled else Paint.MUTED),1,1)
	var pos=r.position
	hud.cutbox(Rect2(pos+Vector2(1,1),Vector2(18,17)),Color("0c2135da"),2)
	if not action:hud.cutbox(Rect2(pos+Vector2(1,1),Vector2(35,15)),Color("0c2135ef"),2)
	hud.label(key if action else "Alt"+key,pos+Vector2(10 if action else 18,14),13 if action else 11,Paint.GOLD if enabled else Paint.MUTED,1)
	if not action and not price.is_empty():
		var total=0
		for v in price:
			if v>0:total+=1
		var s=r.get_center().x-12*total
		for j in price.size():
			if price[j]<=0:continue
			var color=[Paint.GOLD,Color("efb58c"),Color("98d7f7"),Color("a4e68e")][j]
			if price[j]>hud.home.res[j]:color=Paint.DANGER
			var num=str(price[j])
			var pos_x=s+10 if price[j]>9 else s+13
			var q=Vector2(pos_x-5,r.end.y-8)
			if j==0:hud.draw_circle(q,3,color)
			elif j==1:hud.box(q.x-4,q.y-2,8,5,color)
			elif j==2:hud.gem(q,4,color)
			else:hud.box(q.x-2,q.y-3,5,7,color)
			hud.label(num,Vector2(pos_x,r.end.y-4),12,color)
			s+=24
	else:
		var sub={"rally":Zh.RALLY,"thunder":Zh.BOLT,"meteor":Zh.MANA_METEOR,"verdict":Zh.MANA_VERDICT}.get(k,"")
		if k=="thunder" and hud.home.counts.get("bolt",0)>0:sub=Zh.DAMAGE%hud.game.power(hud.home,k)
		if hud.game.phase==3 and k in ["thunder","meteor"] and enabled:
			sub=Zh.DAMAGE_TIME%[hud.game.power(hud.home,k),3.3 if k=="meteor" else hud.game.travel(hud.home,k)+0.9]
		if not compact and sub!="":hud.label(sub,Vector2(mid.x,r.end.y-3),12,Paint.MUTED if k!="meteor" else Paint.GOLD,1)

static func tooltip(hud):
	if hud.hover_age<0.30 or hud.hover=="" or not hud.app.tooltips:return
	var k=hud.hover
	if k in ["wall","gate","gate_toggle","gate_auto"]:return
	var title=""
	var detail=""
	var extra=""
	var issue=""
	if k=="lord_name":
		title=Paint.R.RACE_LORDS[hud.home.race]
		detail=Zh.LORD_IDENTITY
	elif k.begins_with("lord_item"):
		var slot=int(k.right(1))
		title=Zh.ITEM_SLOT%(slot+1)
		var item_def=Content.get_item_def(str(hud.home.items[slot])) if slot<hud.home.items.size() else null
		detail=Zh.EMPTY_ITEM if item_def==null else str(item_def.effect)
	elif k.begins_with("cancel_train"):
		title=Zh.CANCEL
		detail=Zh.CANCEL_HINT
	elif Content.get_unit_def(k)!=null:
		var card=hud.game.production_card(hud.home.id,k)
		title=card.name
		detail=card.description
		extra=Paint.R.cost_text(card.cost)+Zh.TRAIN_TIME%card.time
		issue=card.issue
	elif Paint.R.TIP.has(k):
		title=Paint.R.NAME[k]
		detail=Paint.R.TIP[k]
		if hud.game.meadow:detail=Paint.R.GRASS_TIP.get(k,detail)
		extra=Paint.R.cost_text(hud.game.price(hud.home,k))
		if k=="thunder":extra=Zh.LIGHTNING_HINT%[hud.game.power(hud.home,k),hud.game.travel(hud.home,k)]
		if k=="meteor":extra=Zh.METEOR_HINT%hud.game.power(hud.home,k)
		issue=hud.game.can(hud.home,k)
	elif k in ["less","more"]:
		title=Zh.PARTY_LIMIT
		detail=Zh.PARTY_DETAIL
	elif k.begins_with("res"):
		var i=int(k.right(1))
		title=Paint.R.RESOURCE[i]+"   "+str(int(floor(maxf(0.0,hud.home.res[i]))))
		detail=[Zh.GOLD_HINT,Zh.WOOD_HINT,Zh.ORE_HINT,Zh.FOOD_HINT][i]
	elif k in ["home","map","center","pause","mute","guidance"]:
		title={"home":Zh.HOME_KEY,"map":Zh.MINIMAP_HINT,"center":Zh.BOSS_KEY,"pause":Zh.PAUSE_KEY,"mute":Zh.SOUND_KEY,"guidance":Zh.CLOSE_GUIDE}[k]
		if k=="map":detail=Zh.CAMERA_HINT
		if k=="center":detail=Zh.LAST_HIT_HINT
		if k=="guidance":detail=Zh.RESTORE_GUIDE
		if hud.app.connected and k=="pause":title=Zh.ONLINE_PAUSE
	else:return
	var chunks=[]
	while detail.length()>0:
		var cut_at=detail.length()
		while cut_at>1 and Paint.TXT.get_string_size(detail.left(cut_at),HORIZONTAL_ALIGNMENT_LEFT,-1,15).x>337:cut_at-=1
		if cut_at<detail.length():
			for at in range(cut_at-1,10,-1):
				if detail[at] in ["。","，","、","！","？"]:
					cut_at=at+1
					break
			while cut_at>1 and (detail[cut_at] in ["。","，","！","？","、"] or detail.length()-cut_at<3):cut_at-=1
		chunks.append(detail.left(cut_at))
		detail=detail.substr(cut_at).strip_edges()
	var h=54+chunks.size()*22+(22 if extra!="" else 0)+(22 if issue!="" else 0)
	var x=clampf(hud.app.mouse.x-122,10,899)
	var y=550-h if hud.app.mouse.y>400 else hud.app.mouse.y+24
	var p=Vector2(x,y)
	hud.panel(Rect2(p,Vector2(372,h)),Color("112639fa"),Color("a07b4a"))
	hud.label(title,p+Vector2(17,32),18,Paint.GOLD)
	var j=0
	for s in chunks:
		hud.label(s,p+Vector2(17,57+22*j),15,Paint.PAPER)
		j+=1
	if extra!="":
		hud.label(extra,p+Vector2(17,57+j*22),15,Paint.CYAN)
		j+=1
	if issue!="":hud.label(issue,p+Vector2(17,57+j*22),15,Paint.DANGER)
