extends Control
var equip=preload("GearPage.gd").new()
var battle=preload("InkBattle.gd").new()
var g
var font=SystemFont.new()
var gold=Color("ffdc91")
var cream=Color("fff4dc")
var dark=Color("101d1df5")
var start=Vector2.ZERO
var move_id=-1
var look_id=-1
var stick=Vector2.ZERO
# Values are relative to the 80-unit walking radius, before clamping.
const RUN_ENTER=1.30
const RUN_EXIT=1.08
var touch_sprint=false
var stick_extra=0.

func reset_move():
 move_id=-1
 stick=Vector2.ZERO
 touch_sprint=false
 stick_extra=0.

func move_stick(v):
 stick=v.limit_length()
 var reach=v.length()
 var forward=-stick.y
 # Keep the run engaged through small thumb jitters and diagonal steering.
 if touch_sprint:
  touch_sprint=reach>RUN_EXIT and forward>.49
 else:
  touch_sprint=reach>=RUN_ENTER and forward>=.65
 stick_extra=clampf((reach-1.)/(RUN_ENTER-1.),0.,1.) if forward>.49 else 0.
var pad=[]
var dragging=false
var fire_id=-1
var aim_from=Vector2.ZERO
var aiming=false
var sword_id=-1

func can_blade():
 return g.connected and not g.paused and not g.menu and not g.joining and not g.garden.wild.mill.choosing and g.life>0 and g.gear==1

func cancel_blade(abort=true):
 if abort and sword_id>=0:
  g.flow.tail_press=-1.
  if g.flow.recognizing or g.flow.pending or g.flow.charging:g.flow.cancel()
 sword_id=-1
 if is_instance_valid(g):g.pressed_at=-1.

func check_blade(released):
 if sword_id<0:return
 if not can_blade():
  cancel_blade();return
 if released:
  g.flow.release()
  cancel_blade(false)

func _physics_process(_dt):
 if battle.finger>=0 and not battle.available():battle.clear_touch()
 if g.bag_open and close_time>0. and g.clock>=close_time:
  close_time=-1.;g.menu_toggle();pad.clear()
 if sword_id>=0:check_blade(false)

func _notification(what):
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_APPLICATION_PAUSED:
  cancel_blade()
  battle.clear_touch()
  map_fingers.clear()
  if equip.opened:equip.leave()
  reset_move()
  fire_id=-1
  if is_instance_valid(g):
   g.tide.cancel();g.flush_input();g.hold=false;g.hunt.held=false;g.hunt.touch=-1;g.supplies.held=false;g.supplies.touch=-1

func _ready():
 battle.setup(self)
 prepare_ink()
 radar_texture=g.garden.photo("radar")
 var settings=ConfigFile.new()
 if settings.load(radar_path)==OK:radar_on=settings.get_value("map","visible",true)
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 font.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","Noto Sans SC","Droid Sans Fallback","sans-serif"])
 mouse_filter=MOUSE_FILTER_IGNORE

func rect(r,c,rad=14,edge=Color.TRANSPARENT):
 var sb=StyleBoxFlat.new();sb.bg_color=c;sb.set_corner_radius_all(rad);sb.border_color=edge;sb.set_border_width_all(1)
 draw_style_box(sb,r)

func txt(s,x,y,px=22,color=Color.WHITE,w=-1):
 draw_string(font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_CENTER if w>0 else HORIZONTAL_ALIGNMENT_LEFT,w,px,color)
const RIM=Color("d6b57980")
const MUTED=Color("c1cabc")
const JADE=Color("91ebcc")

func rule(x,y,w):
 draw_line(Vector2(x,y),Vector2(x+w,y),RIM,1.)

func heading(x,y,title):
 draw_string(brush_font,Vector2(x,y),title,HORIZONTAL_ALIGNMENT_LEFT,-1,32,PAPER)

func panel(x,y,w,h):
 draw_rect(Rect2(Vector2.ZERO,size),Color("070b1066"))
 draw_rect(Rect2(x,y,w,h),Color("111618ef"))

func curtains():
 # Let the current view of the courtyard sit between the two columns.
 draw_rect(Rect2(Vector2.ZERO,size),Color("100e102a"))
 draw_texture_rect(veil,Rect2(0,0,510,size.y),false)
 draw_set_transform(Vector2(size.x,0),0.,Vector2(-1,1))
 draw_texture_rect(veil,Rect2(0,0,655,size.y),false)
 draw_set_transform(Vector2.ZERO)

func right_text(s,x,y,px,col):
 draw_string(font,Vector2(x-388,y),s,HORIZONTAL_ALIGNMENT_RIGHT,388,px,col)

func entry(x,y,title,cmd,key="",main=false):
 var r=Rect2(x-12,y,244,56)
 var hover=not g.phone and r.has_point(get_local_mouse_position())
 var live=not g.paused or cmd=="quit"
 if live:pad.append([r,cmd])
 if hover and live:stroke(x-16,y+3,232,48,Color("f9e9c22a"))
 var col=Color("ffffff80") if not live else (gold if hover or main else PAPER)
 draw_string(brush_font,Vector2(x,y+39),title,HORIZONTAL_ALIGNMENT_LEFT,-1,34 if main else 28,col)
 if key!="" and not g.phone and live:txt(key,x+178,y+35,16,MUTED)
 if main and live:stroke(x,y+50,128,3,gold)

func action(r,s,cmd,hi=false):
 var hover=not g.phone and r.has_point(get_local_mouse_position())
 var disabled=(g.paused and cmd in ["resume","spawn","wave","first","third"]) or (cmd=="update" and (g.applying or g.wait_peer or (not g.fetching and not g.voted and not g.sync_required and (g.newest<=g.goal or (g.paused and not g.direct_offer)))))
 if disabled:
  txt(s,r.position.x,r.get_center().y+7,18,MUTED,r.size.x)
  return false
 var p=r.position
 var width=r.size.x
 if hover:stroke(p.x,p.y+4,width*.9,r.size.y-8,Color("fff0db28"))
 var danger=cmd=="update" and (g.fetching or g.voted)
 var col=Color("ffb69c") if danger else (gold if hi or hover else PAPER)
 if hi:
  var n=minf(width-14,font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x+12)
  stroke(r.get_center().x-n*.5,r.end.y-6,n,3,col)
 txt(s,p.x,r.get_center().y+7,20,col,width)
 return true

func _draw():
 var w=size.x;var h=size.y
 pad.clear()
 if g.story.dev.visible:g.story.dev.draw(self);return
 if g.joining:
  var x=w*.5-245;var y=h*.5-145
  panel(x,y,490,290)
  heading(x+32,y+53,"双人庭院")
  rule(x+32,y+75,426)
  txt(g.status if g.status!="" else "正在连接庭院…",x,y+125,21,cream,490)
  if g.badge!="":
   txt(g.badge,x,y+178,38,gold,490)
   txt("无需输入 · 下次自动加入",x,y+237,18,cream,490)
  elif not g.waiting:
   row(x+77,y+174,336,"重新连接","join",true)
  else:txt("请保持电脑端游戏开启",x,y+205,18,cream,490)
  return
 if atlas and (not g.menu or g.paused):atlas=false
 if atlas:
  if g.phone:phone_atlas()
  else:atlas_panel()
  return
 if g.menu:
  if g.bag_open:
   bag_panel(w,h)
  elif g.show_stats:sheet_panel(w*.5,h*.5)
  else:menu_panel(w*.5,h*.5)
  return
 if g.garden.wild.mill.choosing:
  g.garden.wild.mill.panel.draw(self,g.garden.wild.mill)
  return
 if g.talk.active:
  g.talk.draw(self)
  return
 battle.roster()
 var live=g.connected and g.online
 if not g.menu:mini_map(w)
 if g.hurt>0:draw_rect(Rect2(0,0,w,h),Color(1,.24,.18,g.hurt*.61))
 if g.phone:
  var p=start if move_id!=-1 else Vector2(158,h-142)
  mark(p,77,Color("14191a65"),Color("fff1d474"),.88)
  if not g.menu:
   var tint=gold if g.sprinting else Color("fff3c9bd")
   for j in 2:
    var tip=p-Vector2(0,95+j*10)
    draw_polyline(PackedVector2Array([tip+Vector2(-12,7),tip,tip+Vector2(12,7)]),tint,3.,true)
   var label="疾跑" if g.sprinting else "上推加速"
   script(label,clampf(p.x-70.,0.,w-140.),maxf(28.,p.y-121.),17,gold if g.sprinting else PAPER,140,false)
  mark(p+stick*(61.+24.*stick_extra),31,gold if g.sprinting else Color("fff1d5ae"),Color("ffefcd72"),.4)
 if live and g.have:
  battle.partner()
  var pt=g.friend.position+Vector3.UP*1.77
  var v=g.cam.unproject_position(pt)
  if g.body.position.z>102. and g.fpos.z>102. and absf(g.body.position.y-g.fpos.y)>2.:pass
  elif not g.cam.is_position_behind(pt) and Rect2(66,55,w-132,h-70).has_point(v):
   if v.x<387:v.y=maxf(254,v.y)
   if boss_visible():v.y=maxf(124,v.y)
   script(g.partner.left(8),v.x-84,v.y+1,19,PAPER,168)
  else:
   var right=g.cam.global_basis.x.dot(pt-g.body.position)>0
   script("伙伴  ›" if right else "‹  伙伴",w-104 if right else 28,h*.48,22,gold)
 fight_hud(w,h)
 bamboo_hud(w,h)
 provision_hud(w,h)
 g.story.draw(self,w,h,g.phone)
 if g.talk.ready and not g.story.work and g.story.op()==0:g.talk.prompt(self)
 if g.body.position.z>93. and not g.paused:
  var mill=g.garden.wild.mill
  if mill.routes.ride<0 and not mill.routes.outside(g.body.position-mill.position):mill.panel.status(self,mill)
  if mill.routes.cooking>0.:
   script("蒸制团子",w*.5-90,h*.72,20,PAPER,180)
   draw_rect(Rect2(w*.5-98,h*.72+12,196,6),Color("171312"))
   draw_rect(Rect2(w*.5-98,h*.72+12,196*(1.-mill.routes.cooking/2.2),6),gold)
  var op=mill.interaction(g.body.position)
  if op>=0:
   var c=Vector2(w*.5,h*.72)
   var r=Rect2(c-Vector2(78,0),Vector2(156,62))
   stroke(c.x-72,c.y+7,141,47,Color("0b1013c8"))
   var icon=c+Vector2(-37,31)
   if not g.phone:
    draw_arc(icon,14,0.,TAU,32,gold,1.5,true)
    script("E",icon.x-14,icon.y+6,17,gold,28,false)
   elif op<2:
    for s in [-1,1]:
     draw_rect(Rect2(icon+Vector2(6*s-4,-10),Vector2(8,20)),gold,false,1.65,true)
     draw_circle(icon+Vector2(4*s,1),1.25,gold)
   elif op in [4,5,6]:mill.panel.key(self,icon,24.)
   elif op<4:
    var sign_y=-1. if op==2 else 1.
    for y in [-4,4]:
     draw_polyline(PackedVector2Array([icon+Vector2(-9,y-3*sign_y),icon+Vector2(0,y+4*sign_y),icon+Vector2(9,y-3*sign_y)]),gold,2.,true)
   else:
    draw_arc(icon,9,PI,TAU,18,gold,2.,true)
    for s in [-1,1]:draw_line(icon+Vector2(9*s,0),icon+Vector2(11*s,7),gold,2.,true)
    draw_line(icon+Vector2(-12,7),icon+Vector2(12,7),gold,2.,true)
    draw_circle(icon+Vector2(0,10),2.,gold)
   script(mill.PROMPTS[op] if op<8 else mill.routes.LABEL[op-8],c.x-19,c.y+39,20,PAPER,74)
   pad.push_front([r,"mill"])

func bar(x,y,w,h,v,col):
 rect(Rect2(x,y,w,h),Color("101824dc"),2)
 if v>0:rect(Rect2(x,y,w*minf(v,1.),h),col,2)

func chip(p,r,s,cmd,on=true):
 mark(p,r,Color("151617b0"),Color("fff4d4c9"),.1)
 script(s,p.x-r,p.y+7,20,PAPER,2*r)
 pad.append([Rect2(p.x-r,p.y-r,2*r,2*r),cmd])

func row(x,y,w,s,cmd,hi=false):
 var r=Rect2(x,y,w,52)
 if action(r,s,cmd,hi):pad.append([r,cmd])

func fight_hud(w,h):
 var cx=w*.5;var cy=h*.5
 var mid=Vector2(cx,cy)
 var aim=false
 if boss_visible():
  if not g.cam.is_position_behind(g.crab.position):aim=g.cam.unproject_position(g.crab.position).distance_to(mid)<74
 if not g.menu:
  for a in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
   draw_line(mid+a*5,mid+a*14,Color("071621ba"),4,true);draw_line(mid+a*5,mid+a*14,gold if aim else Color.WHITE,2,true)
  draw_circle(mid,2,gold)
  if g.dodge_left>0.:
   draw_arc(mid,23,-PI*.5,TAU*g.dodge_left/g.fight.DODGE_TIME-PI*.5,48,Color("85ffe7"),3,true)
 for it in g.impacts:
  if g.cam.is_position_behind(it[0]):continue
  var pp=g.cam.unproject_position(it[0]);var yy=pp.y-93*(.78-it[2])
  if it[2]>.46:
   for earlier in g.impacts:
    if earlier==it:break
    if earlier[2]>.31 and earlier[2]<it[2] and earlier[0].distance_squared_to(it[0])<.8:
     pp.x+=86. if it[3] else -86.
     break
  if g.hunt.active and it[0].z>28.:
   script(it[1],pp.x-86,yy,23,gold if it[3] else JADE,172,false)
   continue
  txt(it[1],pp.x-45,yy+2,32,Color("1a1715"),94)
  txt(it[1],pp.x-47,yy,32,gold if it[3] else Color("a7eeff"),94)
 if g.phone:
  chip(Vector2(w-272 if radar_on else w-65,67),34,"菜单","menu")
  var pos=Vector2(w-108,h-118)
  if g.gear==1:
   var f=g.flow
   var label="长按蓄力" if (f.limit>0 if f.recognizing else f.value()>=100) else ""
   if f.pending:label="待接"
   if f.charging:label=["","穿叶","回澜","千篁落"][f.locked]
   if f.tier:label=g.FORMS[g.action][0]
   skill(pos,58,0,label,"shot",0.,1.)
   if f.charging or f.tier:
    draw_arc(pos,64,0.,TAU,72,JADE,3.,true)
    draw_arc(pos,69,-PI*.84,PI*.26,44,Color("ffedcbce"),2.,true)
   elif f.recognizing and f.limit>0:
    var pct=clampf(f.held_time()/f.HOLD,.001,1.)
    draw_arc(pos,62,-PI*.5,TAU*pct-PI*.5,64,gold,4,true)
    draw_line(pos+Vector2.UP*55,pos+Vector2.UP*68,gold,3.,true)
   elif g.cool.shot>0:
    draw_arc(pos,52,-PI*.5,TAU*clampf(g.cool.shot/.33,.001,1.)-PI*.5,60,Color("86ead9"),2,true)
   var heavy=Vector2(w-224,h-195)
   mark(heavy,48,Color("342418eb"),gold,1.36)
   draw_arc(heavy,43,0.,TAU,56,Color("ffc874a0"),1.,true)
   script("重",heavy.x-48,heavy.y+15,44,gold,96)
   pad.append([Rect2(heavy-Vector2(48,48),Vector2(96,96)),"heavy"])
  elif g.gear==0:
   var state=g.tide.hand[1]
   var elapsed=g.clock-state.start if state else 0.
   skill(pos,58,0,"潮眼" if elapsed>=1.50 else "长按蓄力","shot",g.cool.shot,maxf(g.cool.shot,g.tide.recast))
   if state:
    var amount=clampf(elapsed/1.50,.001,1.)
    draw_arc(pos,63,-PI*.5,TAU*amount-PI*.5,64,PAPER if amount>=1. else JADE,4,true)
  else:skill(pos,58,0,"攻击","shot",g.cool.shot,.77)
  skill(Vector2(w-245,h-79),43,1,"跳跃","jump",0.,1.)
  skill(Vector2(w-200,h-312) if g.gear==1 else Vector2(w-224,h-195),44 if g.gear==1 else 46,2,"震荡","nova",g.cool.nova,5.1)
  skill(Vector2(w-79,h-264),44,3,"闪避","dash",g.cool.dash,3.1)
 battle.player()
 battle.rack(w,h)
 if not g.menu:practice(w,h)
 if boss_visible():boss_display(w)
 if g.hunt.active or g.have:hunt_display(w,h)
 var message=g.toast if g.notice>0 else ""
 if message=="" and g.fight.hp==0 and not g.story.cleared():message="露天汤池 · 赤汤鬼蟹 %d 秒后刷新"%maxi(1,ceili(g.fight.rest))
 if g.fetching:message=g.patch_status()
 elif g.other_vote and not g.voted:message="伙伴已申请更新，请打开菜单确认"
 elif g.voted:message="等待伙伴确认，可继续游玩"
 if g.life==0:message="等待救援 · 随后在木廊复活" if g.body.position.z>28. else "三秒后在木廊复活"
 if g.paused:message="同步中 · "+(g.tip if g.tip else "等待两端版本一致")
 if message!="":
  script(message,cx-229,140,19,PAPER,458,false)

func menu_panel(cx,cy):
 curtains()
 var l=76.;var r=size.x-460.;var y=cy-259
 draw_string(brush_font,Vector2(l,y+46),g.zone(),HORIZONTAL_ALIGNMENT_LEFT,-1,50,PAPER)
 txt("与 "+g.partner.left(8)+" 同行" if g.online else "等待伙伴加入",l+3,y+86,18,MUTED)
 entry(l,y+139,"继续游戏" if not g.paused else "同步中","resume","Esc",true)
 entry(l,y+214,"行旅录","stats","I")
 if g.hunt.notes:
  txt("手记   "+" · ".join(g.hunt.notes),l+3,y+119,15,MUTED)
 entry(l,y+279,"返回木廊","spawn","R")
 entry(l,y+344,"招手","wave","E")
 entry(l,y+474,"退出游戏","quit")
 txt("视角",r,y+86,19,MUTED)
 row(r+100,y+53,132,"第一人称","first",g.first_person)
 row(r+248,y+53,132,"第三人称","third",not g.first_person)
 txt("镜头灵敏度",r,y+168,19,MUTED)
 row(r+137,y+134,64,"−","minus");row(r+312,y+134,64,"+","plus")
 txt("%d%%"%roundi(g.sense*100),r+201,y+168,20,PAPER,111)
 txt("小地图",r,y+250,19,MUTED)
 row(r+248,y+216,132,"显示" if radar_on else "隐藏","radar")
 if g.phone:
  txt("画面",r,y+332,19,MUTED)
  row(r+183,y+298,197,"省电  24 帧" if g.battery else "均衡  30 帧","power")
 for j in (3 if g.phone else 2):
  draw_line(Vector2(r,y+123+j*82),Vector2(r+380,y+123+j*82),Color("fff1d738"))
 var up="已是最新版本"
 var hint=g.tip
 if g.applying:
  up="正在切换 "+g.target_text()
 elif g.fetching:
  up="取消下载";hint=g.patch_status()
 elif g.wait_peer:
  up="等待伙伴加入";hint="双方在线后可确认 "+g.target_text()
 elif g.sync_required:
  up="同步房间版本"
  if hint=="":hint="同步后可与伙伴一起更新到 "+g.target_text()
 elif g.voted:
  up="取消更新申请";hint="已确认 "+g.target_text()+" · 等待伙伴"
 elif g.newest>g.goal and (not g.paused or g.direct_offer):
  up="双方更新    →    "+g.target_text()
  if g.other_vote and hint=="":hint="伙伴已确认 · 请确认相同版本"
 elif g.paused:up="等待伙伴同步"
 var version=g.boot.version() if g.boot else "v0.2.0"
 if hint!="":right_text(hint,r+380,y+453,16,MUTED)
 txt(version,r,y+509,16,MUTED)
 if g.newest<=g.goal and not g.paused and not g.sync_required and not g.fetching and not g.applying:
  right_text("已是最新版本",r+380,y+509,16,MUTED)
 else:row(r+103,y+475,277,up,"update",true)

func press(p):
 for item in pad:
  if not item[0].has_point(p):continue
  var c=item[1]
  if g.joining:
   if c=="join":g.retry_join()
   return
  if c.begins_with("gear"):equip.do_action(c);return
  if c.begins_with("story"):g.story.press(int(c.right(1)));return
  if c.begins_with("prov"):provision_press(c);return
  if c.begins_with("slot"):select_item(int(c.substr(4)));return
  match c:
   "bag":toggle_bag()
   "previous":turn_page(-1)
   "next":turn_page(1)
   "group0","group1","group2","group3","group4":
    bag_group=int(c.right(1));bag_page=0;tip_id=-1
    if not filtered().is_empty():select_item(filtered()[0])
   "stats":g.sheet()
   "pick0","pick1","pick2":
    g.gearbag.choose(int(c.right(1)))
   "first","third":g.set_view(c=="first")
   "asun":g.talk.begin()
   "mill":g.garden.wild.mill.use(g)
   "atlas":map_toggle()
   "power":g.toggle_power()
   "radar":toggle_radar()
   "menu":g.menu_toggle()
   "resume":
    if not g.paused:g.menu_toggle()
   "spawn","wave":
    if not g.paused:
     if c=="spawn" and g.life>0:g.spawn()
     else:g.wave=1.5
     g.menu_toggle()
   "jump":g.jump_now()
   "shot","nova","dash","heavy":g.attack(c)
   "weapon":g.gearbag.cycle()
   "quit":get_tree().quit()
   "plus","minus":g.sense=clampf(g.sense+(.1 if c=="plus" else -.1),.3,2.)
   "update":
    if not g.connected:g.tip="请先连接房间"
    elif g.fetching:g.stop_transfer("已取消下载，可重新开始")
    elif g.applying:return
    elif g.boot.want!=0:g.tip="下载中，请稍候"
    elif g.voted:g.send(["decline"])
    elif g.sync_required or g.direct_offer or not g.paused:
     g.request_patch()
  return

func _input(e):
 if battle.input(e):return
 # A reused pointer id denotes a new touch, even if its previous up was lost.
 if e is InputEventScreenTouch and e.pressed and not e.canceled and e.index==sword_id:
  g.flow.lost_release()
  cancel_blade(false)
 if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and not g.phone and g.gear==1:
  if e.canceled:
   g.flow.tail_press=-1.
   if g.flow.recognizing or g.flow.pending or g.flow.charging:g.flow.cancel()
   return
  if e.pressed:g.flow.lost_release()
 if equip.input(e):return
 if g.story.dev.input(self,e):return
 var lift=g.garden.wild.mill
 if lift.choosing:
  lift.panel.input(self,lift,e)
  return
 var food=g.supplies
 if g.story.input(e):return
 if e is InputEventKey and e.keycode==KEY_E and not e.pressed:food.held=false
 if e is InputEventScreenTouch and e.index==food.touch and (not e.pressed or e.canceled):
  food.held=false;food.touch=-1;return
 if g.talk.active:
  g.talk.input(e)
  return
 if e is InputEventKey and e.keycode==KEY_E and not e.pressed:g.hunt.held=false
 if e is InputEventScreenTouch and e.index==g.hunt.touch and (not e.pressed or e.canceled):
  g.hunt.held=false;g.hunt.touch=-1;return
 if g.bag_open:
  if e is InputEventMouseButton and e.pressed and e.button_index in [4,5]:
   turn_page(1 if e.button_index==5 else -1);return
  if e is InputEventMouseMotion and not g.phone:bag_hover(e.position)
  if e is InputEventScreenTouch:
   if e.pressed and finger<0:
    finger=e.index;touch_from=e.position;bag_hover(e.position)
   elif not e.pressed and e.index==finger:
    var diff=e.position-touch_from
    finger=-1;tip_id=-1
    if e.canceled:return
    if absf(diff.x)>45 and absf(diff.x)>absf(diff.y):turn_page(-1 if diff.x>0 else 1)
    elif diff.length()<18:press(e.position)
   return

 if atlas and g.phone and g.menu and not g.paused and not g.joining:
  if e is InputEventScreenTouch:
   if not e.pressed or e.canceled:map_fingers.erase(e.index)
   elif map_back().has_point(e.position):map_toggle()
   elif map_reset().has_point(e.position):reset_atlas()
   elif map_fingers.size()<2:map_fingers[e.index]=e.position
   return
  if e is InputEventScreenDrag:
   drag_atlas(e)
   return
 if e is InputEventScreenTouch:
  if e.pressed and not e.canceled:
   if g.joining or g.menu:press(e.position);return
   for item in pad:
    if item[0].has_point(e.position):
     if item[1] in ["provTake","huntHold","asun"]:g.tide.cancel()
     if item[1]=="provTake":food.touch=e.index;food.interact();return
     if item[1]=="huntHold":g.hunt.touch=e.index;g.hunt.held=true;return
     if item[1].begins_with("rack"):
      battle.press(e,int(item[1].right(1)));return
     if item[1]=="heavy":
      if can_blade() and sword_id<0 and fire_id<0:g.attack("heavy")
      return
     if item[1]=="shot":
      if g.gearbag.pending>=0:return
      if fire_id>=0 or sword_id>=0:return
      if g.gear==1:
       if can_blade():
        if g.flow.offer():sword_id=e.index
       return
      if g.gear==0:
       if g.tide.press():
        fire_id=e.index;aim_from=e.position;aiming=false
       return
      g.hold=true;fire_id=e.index
     elif item[1] in ["menu","stats","dash","atlas","mill"]:
      if item[1]!="dash" or g.cool.dash<=0.:g.tide.cancel()
      cancel_blade();g.hold=false
      if not g.tide.active():fire_id=-1
     press(e.position);return
   if e.position.x<size.x*.43 and move_id<0:move_id=e.index;start=e.position
   elif look_id<0:look_id=e.index
  else:
   if e.index==sword_id:
    if e.canceled:g.flush_input()
    else:check_blade(true)
   if e.index==fire_id:
    g.hold=false;fire_id=-1
    if e.canceled:g.tide.cancel()
    else:g.tide.release()
   if e.index==move_id:
    reset_move()
   if e.index==look_id:look_id=-1
 if e is InputEventScreenDrag and not g.menu:
  if e.index==sword_id:return
  if e.index==fire_id and g.tide.active():
   aiming=aiming or e.position.distance_squared_to(aim_from)>64.
   if aiming:g.turn(e.relative*.0052*g.sense)
   return
  if e.index==move_id:move_stick((e.position-start)/80.)
  if e.index==look_id:g.turn(e.relative*.0052*g.sense)
 if e is InputEventMouseButton and not g.phone and not OS.has_feature("android"):
  if not e.pressed:
   if e.button_index==1:g.flow.release();g.tide.release()
   return
  if g.joining or g.menu:
   if e.button_index==1:press(e.position)
   return
  if e.button_index==1:
   if g.gearbag.pending>=0:return
   if g.gear==0:g.tide.press()
   elif g.gear==2:g.attack("shot")
   else:g.flow.offer()
  if e.button_index==2:g.attack("heavy" if g.gear==1 else "nova")
  if not g.first_person and e.button_index in [4,5]:g.zoom=clamp(g.zoom+(.30 if e.button_index==5 else -.30),1.5,4.6)
 if e is InputEventMouseMotion and not g.phone and not g.menu and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:g.turn(e.screen_relative*.0027*g.sense)
 if e is InputEventKey and e.pressed and not e.echo:
  if g.joining:
   if e.keycode==KEY_ENTER:g.retry_join()
   return
  if provision_key(e):return
  if (e.keycode==KEY_TAB and (not g.menu or atlas)) or (atlas and e.keycode==KEY_ESCAPE):map_toggle();return
  if atlas:return
  if g.bag_open and e.keycode==KEY_ESCAPE:toggle_bag();return
  if e.keycode==KEY_ESCAPE:g.menu_toggle();return
  if e.keycode==KEY_M:toggle_radar();return
  if e.keycode==KEY_I:toggle_bag();return
  if g.bag_open and e.keycode in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
   var ids=filtered()
   if ids.is_empty():return
   var jump=columns() if e.keycode in [KEY_UP,KEY_DOWN] else 1
   if e.keycode in [KEY_LEFT,KEY_UP]:jump=-jump
   var k=posmod(ids.find(g.bamboo.selected)+jump,ids.size())
   bag_page=k/(columns()*3);select_item(ids[k])
   return
  if g.menu or g.paused:return
  if e.keycode==KEY_V:g.set_view(not g.first_person);return
  if e.keycode==KEY_R and g.life>0:g.spawn()
  if e.keycode==KEY_E:
   g.tide.cancel()
   if g.story.interact() or food.interact():return
   if g.hunt.context(int(g.phone))!="":g.hunt.held=true
   elif not g.garden.wild.mill.use(g) and not g.talk.begin():g.wave=1.5
  if e.keycode==KEY_SPACE:g.jump_now()
  if e.keycode==KEY_CTRL:g.attack("dash")
  if e.keycode==KEY_Q:g.attack("nova")
  if e.keycode>=KEY_1 and e.keycode<=KEY_3:g.switch_tool(e.keycode-KEY_1)
  if e.keycode==KEY_F:DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if DisplayServer.window_get_mode()==0 else DisplayServer.WINDOW_MODE_WINDOWED)

func fox_mask(p,partner=false):
 var fur=PAPER if g.phone!=partner else Color("ff9a54")
 var outline=PackedVector2Array()
 for v in [Vector2(-24,-24),Vector2(-8,-13),Vector2(8,-13),Vector2(24,-24),Vector2(20,6),Vector2(0,25),Vector2(-20,6)]:outline.append(p+v)
 draw_colored_polygon(outline,fur)
 for s in [-1,1]:
  draw_colored_polygon(PackedVector2Array([p+Vector2(18*s,-5),p+Vector2(4*s,3),p+Vector2(10*s,4)]),SOOT)
  draw_line(p+Vector2(17*s,5),p+Vector2(10*s,9),Color("c63e25"),2.7,true)
 draw_circle(p+Vector2(0,14),2.7,SOOT)
 draw_line(p+Vector2(0,-9),p,Color("cd321c"),3.,true)

func portrait(p,scale):
 mark(p,41*scale,Color("131619ed"),gold,2.)
 draw_set_transform(p,0.,Vector2.ONE*scale)
 fox_mask(Vector2.ZERO)
 draw_set_transform(Vector2.ZERO)

func sheet_panel(cx,cy):
 pad.clear()
 curtains()
 var l=76.;var r=size.x-460.;var y=cy-259
 heading(l,y+45,"行旅录")
 draw_string(brush_font,Vector2(l,y+172),g.nickname.left(8),HORIZONTAL_ALIGNMENT_LEFT,-1,37,PAPER)
 txt("等级  "+str(g.level),l,y+223,20,PAPER)
 right_text("满级" if g.level>=10 else str(g.xp%100)+" / 100",l+260,y+223,17,MUTED)
 bar(l,y+243,260,4,1. if g.level>=10 else (g.xp%100)/100.,gold)
 txt("全队击退  "+str(g.kills),l,y+305,19,MUTED)
 entry(l,y+316,"管理装备","gearOpen","",false)
 entry(l,y+389,"背包","bag","I",false)
 entry(l,y+472,"返回游戏","stats","Esc",true)
 heading(r,y+45,g.WEAPONS[g.gear])
 var bonus=(g.level-1)*3
 var stats=g.gearbag.stats(g.gear)
 var vals=[str(g.life)+"  /  "+str(90+10*g.level),stats[0],stats[1],stats[2]+(" · 满蓄 1.50 秒" if g.gear==0 else ""),str(52+bonus)+"   ·   半径 3.65 米","%.2f 秒"%g.fight.DODGE_TIME]
 for j in 6:
  var yy=y+114+52*j
  txt(["生命","攻击伤害","有效射程","攻击间隔","震荡伤害","闪避无敌"][j],r,yy,19,MUTED)
  right_text(vals[j],r+380,yy,20,PAPER)
 draw_line(Vector2(r,y+418),Vector2(r+380,y+418),Color("fff1d738"))
 for j in 3:
  var id=g.gearbag.slots[j]
  row(r+j*131,y+466,119,str(j+1)+" "+g.gearbag.label(id),"pick"+str(j),g.gearbag.current==id)

func skill(p,r,kind,title,cmd,left,total):
 var primary=kind==0
 var col=PAPER if left<=0 else Color("bab5a5")
 mark(p,r,Color("a82f1df0") if primary else Color("10171bdc"),Color("ffebc7") if primary else Color("fff1d8bd"),kind*1.73)
 if left>0:draw_arc(p,r,-PI*.5,TAU*(1.-left/total)-PI*.5,48,Color("99f5db"),3,true)
 var glyph=[["弹","轻","射"][g.gear],"跃","震","闪"][kind]
 var solo=g.phone and left<=0 and (not primary or g.gear==2 or title=="")
 script(glyph,p.x-r,p.y+(15 if solo else 4),48 if primary else (40 if solo else 34),col,r*2)
 if not solo:script(title if left<=0 else "%.1f"%left,p.x-r,p.y+(31 if primary else 24),15,col,r*2,false)
 pad.append([Rect2(p.x-r,p.y-r,2*r,2*r),cmd])

var radar_on=true
var radar_texture
var radar_path="user://minimap.cfg"

func toggle_radar():
 radar_on=not radar_on
 var cfg=ConfigFile.new()
 cfg.set_value("map","visible",radar_on)
 cfg.save(radar_path)
 queue_redraw()

func mini_map(w):
 if not radar_on:
  if g.phone:chip(Vector2(w-149,67),39,"小地图","radar")
  return
 var r=94.
 var c=Vector2(w-126,126)
 var p=g.body.position
 var meters=lerpf(11.,17.,smoothstep(24.,36.,p.z))
 var scale_px=r/meters
 var uv0=Vector2(.5+(6.-p.x)/108.,.5+(65.-p.z)/192.)
 var pts=PackedVector2Array()
 var uv=PackedVector2Array()
 var ink=Color("132021")
 var brass=Color("eed19a")
 draw_circle(c+Vector2(0,3),r+8,Color("07121960"),true,-1,true)
 draw_circle(c,r+6,ink,true,-1,true)
 draw_circle(c,r+4,brass,false,1.2,true)
 for i in 96:
  var d=Vector2.from_angle(TAU*i/96.)
  pts.append(c+d*r)
  uv.append(uv0+d*Vector2(meters/108.,meters/192.))
 draw_polygon(pts,PackedColorArray([Color.WHITE]),uv,radar_texture)
 draw_circle(c,r-3,Color("0c181b53"),false,7,true)
 draw_circle(c,r,Color("dbc798b0"),false,1,true)
 for i in 32:
  var d=Vector2.from_angle(TAU*i/32.)
  draw_line(c+d*(r+2),c+d*(r-(7 if i%8==0 else 2)),brass,2 if i%8==0 else 1,true)
 var north=c-Vector2(0,r+2)
 draw_circle(north,13,ink,true,-1,true)
 txt("N",north.x-12,north.y+6,16,brass,24)
 var dir=Vector2(sin(g.yaw),cos(g.yaw))
 var side=dir.orthogonal()
 var fan=PackedVector2Array([c])
 for i in 25:fan.append(c+dir.rotated((i-12)*.052)*54.)
 draw_colored_polygon(fan,Color("fff5bd42"))
 if g.have:
  var diff=p-g.friend.position
  var v=Vector2(diff.x,diff.z)*scale_px
  var a=c+v.limit_length(r-7)
  draw_circle(a,7,ink,true,-1,true)
  draw_circle(a,5,Color("64f3ff"),true,-1,true)
  if v.length()>r:
   var t=c+v.normalized()*(r-33)
   rect(Rect2(t.x-23,t.y-10,46,20),Color("09181ec5"),9)
   txt(str(roundi(v.length()/scale_px))+"m",t.x-23,t.y+5,14,Color("acfaff"),46)
 if g.hunt.active or g.story.title!="":
  for point in hunt_points():
   var diff=(Vector2(p.x,p.z)-point[0])*scale_px
   draw_circle(c+diff.limit_length(r-7),5,point[1])
 if g.crab.visible and not g.stats.is_empty() and g.stats[0][2]>0:
  var diff=p-g.crab.position
  var v=Vector2(diff.x,diff.z)*scale_px
  if v.length()<r-8:
   for k in [8.,5.]:
    draw_colored_polygon(PackedVector2Array([c+v+Vector2.UP*k,c+v+Vector2.RIGHT*k,c+v+Vector2.DOWN*k,c+v+Vector2.LEFT*k]),ink if k==8. else Color("ff7656"))
 for k in [1.32,1.]:
  draw_colored_polygon(PackedVector2Array([c+dir*13*k,c+(-dir*8+side*8)*k,c-dir*4*k,c+(-dir*8-side*8)*k]),ink if k>1. else Color("fff6ce"))
 if g.phone:pad.append([Rect2(c-Vector2.ONE*r,Vector2.ONE*2*r),"atlas"])
 else:script("M  隐藏",c.x-50,c.y+r+29,16,PAPER,100,false)

func practice(w,h):
 var cx=w*.5;var cy=h*.5
 if g.hit_flash>0:
  for i in 4:
   var u=Vector2.ONE.rotated(i*PI*.5)
   draw_line(Vector2(cx,cy)+u*8,Vector2(cx,cy)+u*15,Color(1.,.83,.41,g.hit_flash/.16),2.8,true)
 if g.gear==1 and g.life>0:blade_hud(cx,h)
 if g.body.position.distance_to(g.POST)>8.5:return
 if g.gear==1:
  stroke(26,337,217,99,Color("0e191fc5"))
  script("轻重轻       退燕",18,361,18,PAPER,238)
  script("重轻重       折岳",18,389,18,PAPER,238)
  script("轻轻重轻     接竹",18,417,18,JADE,238)
 var at=g.POST+Vector3.UP*2.06
 if not g.cam.is_position_behind(at) and g.clock-g.last_impact>.88:
  var p=g.cam.unproject_position(at)
  if Rect2(75,175,w-150,h-188).has_point(p):
   rect(Rect2(p.x-68,p.y-23,136,34),dark,12)
   txt("演武木桩",p.x-68,p.y,17,gold,136)
 if g.clock-g.last_impact<3.:
  rect(Rect2(28,238,258,89),dark,13)
  txt("演武    "+str(g.streak)+" 连击     "+str(g.tally)+" 伤害",28,271,18,gold,258)
  txt("本次 "+str(g.last_power)+"   /   秒伤 "+str(roundi(g.tally/maxf(1.,g.last_impact-g.first_impact))),28,301,16,cream,258)
  bar(48,315,218,3,1.-(g.clock-g.last_impact)/3.,gold)
 elif g.gear==0:
  script("长按蓄力  ·  松手出杖",24,254,18,JADE,249)
 elif g.gear!=1:
  script("切换竹刃练习连段",24,254,18,gold,249)

func blade_hud(cx,h):
 var f=g.flow
 if g.story.choosing:return
 var busy=g.story.work or g.story.op() or g.hunt.context(int(g.phone))!="" or (g.supplies.initialized and (g.supplies.jobs[g.supplies.me]>=0 or g.supplies.context()>=0))
 var y=h-(210 if busy else (126 if g.phone else 94))
 var ready=f.value()>=100 and not f.charging
 var text="演武 · 练习势" if f.practice else ""
 var bright=gold
 if ready and f.practice:text="长按轻键蓄力" if g.phone else "长按左键蓄力"
 if f.recognizing:text="长按蓄力" if f.limit>0 else ""
 if g.chain!="" and not f.recognizing:
  text=g.FORMS[g.chain][0]+"   "+g.chain.replace("L","轻").replace("H","重")
  bright=PAPER
 if f.pending:text="待接终结"
 if f.charging or f.tier:
  var title=["","穿叶","回澜","千篁落"][f.locked if f.charging else f.tier]
  if f.charging and f.locked<f.limit and not f.released:title="松开"+title
  text=title+("  ·  演武" if f.practice else "")
  bright=JADE
 var buffer=g.queued.replace("L","轻").replace("H","重")
 if text!="" or buffer!="":
  stroke(cx-141,y-48,266,38,Color("0e181ac4"))
  if buffer!="":
   if g.chain!="":text=g.FORMS[g.chain][0]
   script(text,cx-140,y-22,20,bright,157)
   script("›  "+buffer,cx+17,y-22,20,JADE,116)
  else:script(text,cx-161,y-22,21,bright,322)
 if f.recognizing and f.limit>0 and not g.phone:
  var u=clampf(f.held_time()/f.HOLD,0.,1.)
  draw_line(Vector2(cx-104,y-14),Vector2(cx+104,y-14),Color("243f39"),3.)
  draw_line(Vector2(cx-104,y-14),Vector2(cx-104+208*u,y-14),gold,3.)

func boss_visible():
 if g.menu or g.stats.is_empty() or not g.crab.visible or g.stats[0][2]<=0:return false
 var d=g.body.position.distance_to(g.crab.position)
 if d<5.:return true
 if d>12. or g.cam.is_position_behind(g.crab.position):return false
 return Rect2(Vector2.ZERO,size).has_point(g.cam.unproject_position(g.crab.position))
var brush_font=SystemFont.new()
var bristle
var wash
var seal
var veil
var shade
var delayed={}
const PAPER=Color("fff5dc")
const SOOT=Color("100f12")

func prepare_ink():
 brush_font.font_names=PackedStringArray(["STXingkai","KaiTi","STKaiti","Noto Serif CJK SC","Noto Serif SC","Microsoft YaHei UI"])
 var rng=RandomNumberGenerator.new();rng.seed=87811
 var img=Image.create(480,48,false,Image.FORMAT_RGBA8)
 for j in 48:
  var d=absf(j-23.)/24.
  var start=rng.randf_range(0.,6.)+12.*d*d
  var end=480.-rng.randf_range(0.,40.)-41.*d
  var density=rng.randf_range(.83,1.)
  for i in 480:
   var u=i/480.
   var pressure=1.-.18*u+.03*sin(u*13.)+.019*cos(u*31.)
   var a=smoothstep(start,start+3.,i)*(1.-smoothstep(end-26.,end,i))
   a*=1.-smoothstep(pressure-.09,pressure+.05,d+rng.randf_range(-.045,.045))
   img.set_pixel(i,j,Color(1.,1.,1.,a*density*rng.randf_range(.87,1.)))
 bristle=ImageTexture.create_from_image(img)
 var paper=Image.create(192,192,false,Image.FORMAT_RGBA8)
 var rim=Image.create(192,192,false,Image.FORMAT_RGBA8)
 for j in 192:
  for i in 192:
   var v=Vector2(i-96,j-96);var r=v.length();var a=v.angle()
   var curve=82.+sin(a*3.)*1.8+cos(7.*a)*.84+sin(13.*a)*.46
   var grain=rng.randf_range(-1.5,1.5)
   paper.set_pixel(i,j,Color(1.,1.,1.,(1.-smoothstep(66.,87.,r+grain))*rng.randf_range(.86,1.)))
   var u=fposmod(a+.84,TAU)/TAU
   var alpha=1.-smoothstep(1.-u*.86,1.1-u*.76,absf(r-curve+grain*.43)/6.)
   if u>.83:alpha*=rng.randf_range(.2,1.)*(1.-smoothstep(.85,1.,u))
   if absf(r-curve-7.)<.95 and u<.55:alpha=.5
   rim.set_pixel(i,j,Color(1.,1.,1.,alpha))
 wash=ImageTexture.create_from_image(paper);seal=ImageTexture.create_from_image(rim)
 var grad=GradientTexture1D.new();var colors=Gradient.new()
 colors.colors=PackedColorArray([Color("0b0d12db"),Color("0b0d1200")]);grad.gradient=colors
 shade=grad
 veil=GradientTexture1D.new()
 var fade=Gradient.new()
 fade.offsets=PackedFloat32Array([0.,.53,1.])
 fade.colors=PackedColorArray([Color("090e14f7"),Color("0e141bcd"),Color("0e141b00")])
 fade.interpolation_mode=Gradient.GRADIENT_INTERPOLATE_CUBIC
 veil.gradient=fade

func stroke(x,y,w,h,c):
 draw_texture_rect(bristle,Rect2(x-w*.025,y-h*.09,w*1.13,h*1.2),false,c)

func mark(p,r,c,edge,angle=0.):
 draw_set_transform(p,angle,Vector2.ONE)
 var box=Rect2(-r*1.15,-r*1.15,r*2.3,r*2.3)
 draw_texture_rect(wash,box,false,c)
 draw_texture_rect(seal,box,false,edge)
 draw_set_transform(Vector2.ZERO)

func script(text,x,y,px,col=PAPER,width=-1,hand=true):
 var face=brush_font if hand else font
 var align=HORIZONTAL_ALIGNMENT_CENTER if width>0 else HORIZONTAL_ALIGNMENT_LEFT
 draw_string_outline(face,Vector2(x,y+1),text,align,width,px,5,Color("100e11bf"))
 draw_string(face,Vector2(x,y),text,align,width,px,col)

func meter(id,x,y,w,h,v,light,base):
 v=clampf(v,0.,1.)
 var state=delayed.get(id,[v,v,0.])
 if v<state[0]:state[2]=g.clock+.2
 if v>=state[1]:state[1]=v
 elif g.clock>state[2]:state[1]=move_toward(state[1],v,get_process_delta_time()*.52)
 state[0]=v;delayed[id]=state
 stroke(x-4,y-4,w+8,h+8,Color("110e11fa"))
 draw_rect(Rect2(x,y,w,h),Color("281e20"))
 if state[1]>v:draw_rect(Rect2(x,y,w*state[1],h),Color("ffd391"))
 if v>.0:
  draw_rect(Rect2(x,y,w*v,h),base)
  stroke(x,y,w*v*.96,h*.81,light)
  draw_line(Vector2(x,y),Vector2(x+w*v,y),light.lightened(.42),1.4,true)
  draw_line(Vector2(x+w*v-1,y-1),Vector2(x+w*v-3,y+h+1),PAPER,2.,true)
 draw_line(Vector2(x,y+h+1),Vector2(x+w,y+h+1),Color("f0e3c280"),1.,true)

func sky_wash():
 draw_set_transform(Vector2.ZERO,PI*.5,Vector2.ONE)
 draw_texture_rect(shade,Rect2(0,-size.x,210,size.x),false,Color.WHITE)
 draw_set_transform(Vector2.ZERO)

func player_panel():
 sky_wash()
 var p=Vector2(72,68)
 portrait(p,1.)
 script(g.nickname.left(6),125,51,26)
 script("Lv. "+str(g.level),286,49,17,Color("f8dca3"),-1,false)
 var cap=90+g.level*10
 var low=g.life<=cap*.25
 meter("self",124,63,207,12,float(g.life)/cap,Color("ff805d") if low else Color("94ffe1"),Color("bd3023") if low else Color("208c7e"))
 draw_line(Vector2(124,83),Vector2(331,83),Color("171310"),3.)
 draw_line(Vector2(124,83),Vector2(124+207*(1. if g.level>=10 else g.xp%100/100.),83),gold,2.)
 script(str(g.life)+" / "+str(cap),124,108,18,PAPER,-1,false)
 script("属性",262,108,18,PAPER,70,g.phone)
 pad.append([Rect2(24,20,325,98),"stats"])

 script(g.zone(),34,146,21)
 draw_circle(Vector2(154,139),3.8,Color("7ff0cf") if g.online else gold)
 script("双人在线" if g.online else g.status,158,145,16,PAPER,118,false)

func boss_display(w):
 var m=g.stats[0]
 var width=clampf(w-870.,376.,488.)
 var x=roundf((w-width)*.5)
 var hot=m[3] or m[7]
 script("赤 汤 鬼 蟹",x,51,34,PAPER,width)
 meter("boss",x,65,width,13,float(m[2])/g.fight.MAX_HP,Color("ff7552"),Color("b62720"))
 for i in [1,2,3]:
  var px=x+width*i*.25
  draw_line(Vector2(px+2,65),Vector2(px-1,78),Color("301816bd"),2.,true)
 script(str(int(m[2]))+" / "+str(g.fight.MAX_HP),x,101,18,PAPER,width,false)
 if hot:
  var move=int(m[6])
  var title="缩壳" if m[7] else ["横扫","上挑","重砸","合钳"][move]
  stroke(x+width*.5+103,24,70,31,Color("1d485a") if m[7] else Color("bb301d"))
  script(title,x+width*.5+103,48,23,PAPER,70)
  if m[3] and move==2:battle.stamp(Vector2(x+width*.5+187,40),"断")
  if m[3]:
   var u=clampf(1.-g.crab.left/g.crab.WIND[move],0.,1.)
   draw_line(Vector2(x,82),Vector2(x+width*u,82),gold,2.6,true)

var atlas=false

func map_toggle():
 if g.paused or g.joining:return
 if atlas:
  atlas=false
  map_fingers.clear()
  pad.clear()
  if g.menu:g.menu_toggle()
 else:
  g.show_stats=false
  if not g.menu:g.menu_toggle()
  atlas=true
  if g.phone:
   reset_atlas()
   atlas_time=Time.get_ticks_msec()

func map_point(v):
 return size*.5+Vector2(-84+(6.-v.x)*3.26,(68.-v.y)*3.26+24)

func route_line(path,color,width):
 var pts=PackedVector2Array()
 for v in path:pts.append(map_point(v))
 draw_polyline(pts,color,width,true)

func atlas_panel():
 pad.clear()
 var x=size.x*.5-355.;var y=size.y*.5-317.
 panel(x,y,710,634)
 heading(x+26,y+44,"白川山野")
 rule(x+26,y+62,658)
 var wild=g.garden.wild
 var frame=Rect2(map_point(Vector2(78,149)),Vector2(144,162)*3.26)
 var tex=radar_texture.get_size()
 draw_rect(frame,Color("233b36"))
 var terrain=Rect2(map_point(Vector2(60,149)),Vector2(108,162)*3.26)
 draw_texture_rect_region(radar_texture,terrain,Rect2(tex*Vector2(0.,12./192.),tex*Vector2(1.,162./192.)))
 draw_rect(frame,Color("101e2059"))
 draw_rect(frame,RIM,false,1.)
 for road in wild.trails:route_line(road,Color("f9d594ad"),2.5)
 for bx in wild.FORDS:
  var edge=map_point(Vector2(bx,61.))
  rect(Rect2(edge-Vector2(6,0),Vector2(12,33)),Color("c96744"),3)
  for i in 6:draw_line(edge+Vector2(-5,3+i*5),edge+Vector2(5,3+i*5),Color("e7ac7e"),1.5)
 route_line([Vector2(5.55,28.),Vector2(5.55,20.),Vector2(8.62,17.),Vector2(8.62,2.24),Vector2(5.5,2.24)],Color("e5c78d"),4.)
 for item in ATLAS_PLACES:
  var p=map_point(Vector2(item[0],item[1]))
  for actor in [g.body,g.friend]:
   if actor==g.friend and not g.have:continue
   var a=map_point(Vector2(actor.position.x,actor.position.z))
   if absf(a.x-p.x)<54 and absf(a.y-p.y)<32:p.x+=61 if p.x<frame.get_center().x+100 else -61
  rect(Rect2(p-Vector2(36,13),Vector2(72,27)),Color("0e2529dd"),7)
  txt(item[2],p.x-36,p.y+6,16,cream,72)
 var u=x+534
 draw_line(Vector2(u-14,y+76),Vector2(u-14,y+609),Color("ae95654f"))
 for point in hunt_points():draw_circle(map_point(point[0]),7,point[1])
 txt("所在区域",u,y+106,16,Color("a2c6ba"))
 txt(g.zone(),u,y+144,24,gold)
 for i in 2:
  var c=Color("76e8ec") if i else Color("ffcf68")
  draw_circle(Vector2(u+8,y+188+i*35),6,c)
  txt(("伙伴" if g.have else "伙伴离线") if i else "自己",u+23,y+194+i*35,17,cream)
  if i and not g.have:continue
  var a=g.friend.position if i else g.body.position
  var pt=map_point(Vector2(a.x,a.z))
  draw_circle(pt,10,Color("0b1c25"));draw_circle(pt,7,c)
  if not i:
   var d=Vector2(sin(g.yaw),cos(g.yaw))
   draw_colored_polygon(PackedVector2Array([pt+d*21,pt+d*8+d.orthogonal()*6,pt+d*8-d.orthogonal()*6]),c)
 row(u,y+547,148,"返回游戏","atlas",true)

# Same north-up projection as the radar bake. Fit the entire playable valley.
const ATLAS_PLACES=[
 [6,132,"鸣泉高地"],[6,105,"鸣泉工坊"],[6,87,"稻荷社"],[-19,79,"竹风谷"],[29,83,"望月台"],
 [-17,37,"雾杉林"],[30,34,"芒草坡"],[6,51,"朱桥"],
 [-11,72,"竹鸣钟楼"],[-8,50,"水车坊"],[19,42,"萤灯市"],
 [5,25,"山门"],[5,15,"枫庭"],[5,-2,"汤宿"]]
var atlas_zoom=1.
var atlas_offset=Vector2.ZERO
var atlas_time=0
var map_fingers={}

func map_back():
 return Rect2(size.x-208,36,156,64)

func map_reset():
 return Rect2(size.x-208,size.y-100,156,64)

func reset_atlas():
 atlas_zoom=1.
 atlas_offset=Vector2.ZERO
 map_fingers.clear()

func atlas_scale():
 return minf(size.y/166.,(size.x-464.)/108.)*atlas_zoom

func drag_atlas(e):
 if not map_fingers.has(e.index):return
 var old=map_fingers[e.index]
 map_fingers[e.index]=e.position
 if map_fingers.size()==1:
  atlas_offset+=e.position-old
 else:
  for id in map_fingers:
   if id==e.index:continue
   var anchor=map_fingers[id]
   var zoom=clampf(atlas_zoom*anchor.distance_to(e.position)/maxf(1.,anchor.distance_to(old)),1.,4.)
   var pivot=(old+anchor-size)*.5
   atlas_offset=pivot+(atlas_offset-pivot)*(zoom/atlas_zoom)+(e.position-old)*.5
   atlas_zoom=zoom
 var limit=Vector2(54,83)*atlas_scale()*(1.-1./atlas_zoom)
 atlas_offset=atlas_offset.clamp(-limit,limit)

func phone_atlas():
 var t=1.-pow(1.-clampf((Time.get_ticks_msec()-atlas_time)/220.,0.,1.),3.)
 draw_rect(Rect2(Vector2.ZERO,size),Color(.025,.075,.085,.88*t))
 var center=size*.5
 var k=lerpf(.24,1.,t)
 draw_set_transform(Vector2(size.x-126,126).lerp(center,t)-center*k,0.,Vector2.ONE*k)
 var unit=atlas_scale()
 var origin=center+atlas_offset
 var extent=Vector2(108,192)*unit
 var frame=Rect2(origin-extent*.5,extent)
 draw_texture_rect(radar_texture,frame,false)
 draw_rect(frame,Color("10222026"))
 draw_rect(frame,Color("cdb384"),false,2.)
 for point in hunt_points():draw_circle(origin+(Vector2(6,41)-point[0])*unit,7,point[1])
 var markers=[]
 for i in [1,0]:
  if i and not g.have:continue
  var a=g.friend.position if i else g.body.position
  markers.append(origin+Vector2(6.-a.x,65.-a.z)*unit)
 for place in ATLAS_PLACES:
  var p=origin+Vector2(6-place[0],65-place[1])*unit
  var anchor=p
  for offset in [0.,-33.,33.,-56.,56.]:
   p.y=anchor.y+offset
   var free_space=true
   for pos in markers:
    if absf(pos.x-p.x)<62 and absf(pos.y-p.y)<28:free_space=false
   if free_space:break
  script(place[2],p.x-58,p.y+7,22,PAPER,116)
 for j in markers.size():
  var pt=markers[j]
  if j<markers.size()-1:
   draw_circle(pt,10,Color("09252a"),true,-1,true)
   draw_circle(pt,7,Color("64f3ff"),true,-1,true)
  else:
   var d=Vector2(sin(g.yaw),cos(g.yaw))
   var side=d.orthogonal()
   for f in [1.35,1.]:
    draw_colored_polygon(PackedVector2Array([pt+d*17*f,pt+(-d*11+side*11)*f,pt-d*5*f,pt+(-d*11-side*11)*f]),Color("11262a") if f>1. else gold)
 draw_set_transform(Vector2.ZERO,0.)
 var x=52.
 heading(x,81,"白川山野")
 draw_line(Vector2(x,102),Vector2(x+172,102),Color("e5c487aa"),2.)
 script("当前 · "+g.zone(),x,146,22,PAPER,-1,false)
 script("▲  自己",x,size.y-117,21,gold,-1,false)
 script("●  伙伴" if g.have else "●  伙伴离线",x,size.y-75,21,Color("92edf3"),-1,false)
 var back=map_back()
 var reset=map_reset()
 action(back,"返回游戏","atlas",true)
 action(reset,"全图复位","reset")
 script("双指缩放",reset.position.x,reset.position.y-62,19,PAPER,156,false)
 script("放大后拖动",reset.position.x,reset.position.y-30,19,PAPER,156,false)

var close_time=-1.
var bag_time=0.
var item_time=-1.

func toggle_bag():
 g.supplies.recording=-1
 if g.bag_open:
  close_time=-1. if close_time>0. else g.clock+.12
  pad.clear()
 else:
  close_time=-1.;g.bag()

func select_item(j):
 g.bamboo.selected=j;item_time=g.clock
 g.bamboo.sound(3)

func bamboo_hud(w,h):
 var bag=g.bamboo
 if g.phone:
  var center=Vector2(w-272 if radar_on else w-65,151)
  mark(center,34,Color("121f22db"),gold,.12)
  draw_circle(center+Vector2(0,4),13,gold)
  draw_colored_polygon(PackedVector2Array([center+Vector2(-10,-16),center+Vector2(10,-16),center+Vector2(6,-6),center+Vector2(-6,-6)]),gold)
  draw_line(center+Vector2(-9,-8),center+Vector2(9,-8),dark,3.)
  pad.append([Rect2(center-Vector2.ONE*34,Vector2.ONE*68),"bag"])
 elif not g.hunt.show_bar() and not boss_visible():script("I   背包",w-130,h-157,16,PAPER,108,false)
 if bag.focus>=0:
  var s=bag.stems[bag.focus]
  var pt=s.p+Vector3.UP*1.64
  if s.hp>0 and not g.cam.is_position_behind(pt):
   var pos=g.cam.unproject_position(pt)
   var x=roundf(clampf(pos.x,56.,w-56.))
   var y=roundf(clampf(pos.y-30.,96.,h-86.))
   if g.own.visible:
    var ears=g.body.position+Vector3.UP*1.50
    if not g.cam.is_position_behind(ears):
     var head=g.cam.unproject_position(ears)
     if absf(x-head.x)<145.:y=maxf(96.,minf(y,roundf(head.y)-12.))
   if absf(x-w*.5)<68. and absf(y-h*.5)<23.:y=h*.5-23.
   var fill=96.*s.hp/bag.MAX_HP
   var trail=lerpf(96.*s.last_hp/bag.MAX_HP,fill,smoothstep(0.,.15,g.clock-s.hit_at))
   rect(Rect2(x-50,y-5,100,10),Color("0b1e21e8"),5,Color("081619a0"))
   if trail>fill:draw_rect(Rect2(x-48,y-3,trail,6),Color("e2efd4a8"))
   draw_rect(Rect2(x-48,y-3,fill,6),JADE)
 if bag.note_until>g.clock:
  var width=font.get_string_size(bag.note,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x+52.
  var y=h*.69-12.*minf(1.,(bag.note_until-g.clock)*6.)
  rect(Rect2((w-width)*.5,y-30,width,46),Color("0b2024ed"),12,RIM)
  script(bag.note,(w-width)*.5,y,20,JADE,width,false)

const GROUPS=["全部","材料","食物","工具","武器"]
const ITEM_GROUP=[1,1,1,2,2,1,1,1,1,1,1,2,1]
var bag_group=0
var bag_page=0
var tip_id=-1
var tip_since=0.
var finger=-1
var touch_from=Vector2.ZERO
var glyphs=[]
var bag_fade

func reset_bag():
 equip.reset()
 g.supplies.recording=-1
 bag_time=g.clock;close_time=-1.;finger=-1;tip_id=-1
 bag_group=0
 bag_page=maxi(0,filtered().find(g.bamboo.selected))/(columns()*3)

func columns():
 return 7 if g.phone else 9

func filtered():
 var ids=[]
 for j in g.bamboo.data.totals.size():
  if g.bamboo.data.totals[j]>0 and (bag_group==0 or ITEM_GROUP[j]==bag_group):ids.append(j)
 var mill=g.garden.wild.mill
 if mill.key_state>0 and bag_group in [0,3]:ids.append(mill.LIFT_KEY)
 if bag_group in [0,4]:ids.append_array(g.gearbag.items)
 return ids

func turn_page(delta):
 var ids=filtered()
 var count=columns()*3
 var next=clampi(bag_page+delta,0,maxi(0,ids.size()-1)/count)
 if next!=bag_page:
  bag_page=next;select_item(ids[next*count])

func bag_hover(p):
 var idx=-1
 for btn in pad:
  if btn[0].has_point(p) and btn[1].begins_with("group"):idx=int(btn[1].right(1))
 if idx!=tip_id:tip_since=g.clock;tip_id=idx

func prepare_bag():
 var paths=[
  "M2 2h9v9H2z M13 2h9v9h-9z M2 13h9v9H2z M13 13h9v9h-9z",
  "M12 1l5 3-5 3-5-3z M7 5l4.5 3v5L7 10z M17 5l-4.5 3v5l4.5-3z M6 11l5 3-5 3-5-3z M1 15l4.5 3v5L1 20z M11 15l-4.5 3v5l4.5-3z M18 11l5 3-5 3-5-3z M13 15l4.5 3v5L13 20z M23 15l-4.5 3v5l4.5-3z",
  "M2 2h2v6h2V2h2v6h2V2h2v7q0 3-3.5 4v9h-3v-9Q2 12 2 9z M20 2h1v20h-3v-8h-3Q15 4 20 2z",
  "M2 6l5-5 8 8-5 5-3-3-3 3-3-3 3-3z M11 14l3-3 9 9-3 3z M2 20L14 8 Q13 1 21 2l-4 4 2 2 4-4Q24 11 17 11L5 23z",
  "M12 1a8 8 0 0 0-8 8q0 5 8 14 8-9 8-14a8 8 0 0 0-8-8M12 6a3 3 0 1 1 0 6 3 3 0 1 1 0-6",
  "M2 1l5 2 11 12 2-2 2 2-3 3 4 4-2 2-4-4-3 3-2-2 3-3L3 6z M22 1l-1 5-6 6-3-3 5-6z M2 14l2-2 7 7-2 2-2-2-4 4-2-2 4-4z"]
 for path in paths:
  var img=Image.new()
  var svg='<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 24 24"><path fill="white" fill-rule="evenodd" d="'+path+'"/></svg>'
  if img.load_svg_from_string(svg)==OK:
   img.generate_mipmaps();glyphs.append(ImageTexture.create_from_image(img))
  else:glyphs.append(null)
 bag_fade=GradientTexture2D.new()
 var grad=Gradient.new()
 grad.colors=PackedColorArray([Color("10141800"),Color("101418f5")])
 bag_fade.gradient=grad;bag_fade.fill_to=Vector2.DOWN

func glyph(id,p,d,col=PAPER):
 if glyphs[id]:draw_texture_rect(glyphs[id],Rect2(p-Vector2.ONE*d*.5,Vector2.ONE*d),false,col)

func bag_panel(w,h):
 if not bag_fade:prepare_bag()
 if equip.opened:equip.draw(w,h);return
 var b=g.bamboo
 player_panel()
 pad.clear()
 pad.append([Rect2(24,20,325,98),"stats"])
 if g.hurt>0:draw_rect(Rect2(0,0,w,h),Color(1,.24,.18,g.hurt*.61))
 var cols=columns()
 var ids=filtered()
 var cap=3*cols
 var pages=maxi(1,ceili(float(ids.size())/cap))
 bag_page=mini(bag_page,pages-1)
 var visible_ids=ids.slice(bag_page*cap,(bag_page+1)*cap)
 if not visible_ids.is_empty() and not visible_ids.has(b.selected):b.selected=visible_ids[0]
 var gap=7.
 var left=w*.09
 var side=minf((w*.607-gap*(cols-1))/cols,(h*.47-2*gap)/3.)
 var width=cols*(side+gap)-gap
 var tall=3*side+2*gap
 var base=h-tall-54.
 if b.selected in [3,4,11]:base=minf(base,h-(310. if g.phone else 360.))
 var anim=smoothstep(0.,.12,g.clock-bag_time)
 if close_time>0.:anim=smoothstep(0.,.12,close_time-g.clock)
 var y=base+16.*(1.-anim)
 draw_texture_rect(bag_fade,Rect2(0,y-84,w,84),false)
 draw_rect(Rect2(0,y,w,h-y),Color("101418f5"))
 var orange=Color("ff9c48")
 equip.bag_header(y)
 for j in GROUPS.size():
  var p=Vector2(left*.51,y+(j+.5)*tall/GROUPS.size())
  var active=bag_group==j
  if active:rect(Rect2(left*.18,p.y-23,5,46),JADE,2)
  var hh=minf(76.,tall/GROUPS.size())
  var named=not g.phone and left>=110.
  glyph(5 if j==4 else j,p-Vector2(18 if named else 0,0),minf(32.,hh*.55),orange if active else PAPER)
  if named:txt(GROUPS[j],p.x+3,p.y+7,18,gold if active else MUTED)
  pad.append([Rect2(0,p.y-hh*.5,left-2,hh),"group"+str(j)])
 for k in cap:
  var cell=Rect2(left+(k%cols)*(side+gap),y+(k/cols)*(side+gap),side,side)
  var id=visible_ids[k] if k<visible_ids.size() else -1
  var chosen=id==b.selected and id>=0
  var hover=id>=0 and not g.phone and cell.has_point(get_local_mouse_position())
  if chosen:rect(cell.grow(3),Color("6bfbd232"),10)
  rect(cell,Color("174640") if chosen else Color("39434a") if hover else Color("292e32") if id>=0 else Color("1c2125"),8,JADE if chosen else Color("ffffff10"))
  if id<0:continue
  pad.append([cell,"slot"+str(id)])
  if chosen:
   for dx in [-1,1]:
    for dy in [-1,1]:
     var point=cell.get_center()+Vector2(dx,dy)*(side*.5-3.)
     draw_polyline(PackedVector2Array([point-Vector2(dx*9,0),point,point-Vector2(0,dy*9)]),PAPER,2.5,true)
  if g.gearbag.items.has(id):
   equip.icon(id,cell.get_center(),side)
   equip.tag(id,cell)
   continue
  if id==g.garden.wild.mill.LIFT_KEY:
   g.garden.wild.mill.panel.key(self,cell.get_center(),side*.72)
   continue
  if id>=3:supply_icon(id,cell.get_center(),side*.78)
  elif id<b.icons.size():
   draw_texture_rect(b.icons[id],Rect2(cell.position+Vector2.ONE*side*.025,Vector2.ONE*side*.86),false)
  var n=b.data.totals[id]
  var count=str(n) if n<10000 else "%.1f万"%(n*.0001)
  var fs=clampi(int(side*.24),16,23)
  var tw=font.get_string_size(count,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
  script(count,cell.end.x-tw-7,cell.end.y-7,fs,PAPER,-1,false)
 var center=left+width*.5
 if pages>1:
  txt("%d / %d"%[bag_page+1,pages],center-55,h-19,20,PAPER,110)
  for signum in [-1,1]:
   var p=Vector2(center+signum*78,h-27)
   draw_polyline(PackedVector2Array([p+Vector2(-5*signum,-8),p+Vector2(4*signum,0),p+Vector2(-5*signum,8)]),PAPER,3.,true)
   pad.append([Rect2(p-Vector2.ONE*26,Vector2.ONE*52),"previous" if signum<0 else "next"])
 var close=Vector2(w-55,y+6)
 draw_circle(close,27,Color("ffffff1a"),true,-1,true)
 draw_polyline(PackedVector2Array([close+Vector2(-11,-5),close+Vector2(0,6),close+Vector2(11,-5)]),PAPER,4.,true)
 pad.append([Rect2(close-Vector2.ONE*31,Vector2.ONE*62),"bag"])
 var mid=w*.842
 if ids.is_empty():
  txt("还没有物品" if bag_group==0 else "暂无"+GROUPS[bag_group],mid-135,y+tall*.6,21,MUTED,270)
 elif g.gearbag.items.has(b.selected):equip.bag_info(b.selected,mid,y,tall,w)
 elif b.selected==g.garden.wild.mill.LIFT_KEY:
  g.garden.wild.mill.panel.details(self,mid,y,tall,w)
 elif b.selected>=3:provision_panel(mid,y,tall,w)
 else:
  var idx=b.selected
  var d=minf(tall*.58,w*.14)
  var pop=1.+.05*sin(PI*clampf((g.clock-item_time)/.16,0.,1.))
  if idx<b.icons.size():
   draw_texture_rect(b.icons[idx],Rect2(Vector2(mid,y+d*.49)-Vector2.ONE*d*pop*.5,Vector2.ONE*d*pop),false)
  var x=mid-123
  var line=y+tall*.64
  script(b.NAMES[idx]+" ×"+str(b.data.totals[idx]),x-10,line,28,PAPER,-1,false)
  glyph(1,Vector2(x,line+35),23)
  txt(GROUPS[ITEM_GROUP[idx]],x+22,line+42,20)
  glyph(4,Vector2(x+117,line+35),23)
  txt("竹风谷",x+135,line+42,20)
  glyph(5,Vector2(x,line+76),23)
  txt("竹刃砍伐",x+22,line+83,20)
 if tip_id>=0 and g.clock-tip_since>.4:
  rect(Rect2(490 if g.phone else 344,y-55,88,40),Color("141a20"),8)
  txt(GROUPS[tip_id],490 if g.phone else 344,y-28,19,PAPER,88)
 if close_time>0.:pad.clear()

func hunt_points():
 var a=[];var hunt=g.hunt
 if g.story.title!="":a.append([g.story.map_target,gold])
 if hunt.active:
  if hunt.seen>g.clock:a.append([hunt.last_seen,Color("ff8450")])
  for j in [0,2]:
   if not hunt.show_bar() and hunt.trap!=j:continue
   if hunt.trap<0 or hunt.trap==j:a.append([hunt.bank(j),JADE])
 return a

func hunt_display(w,h):
 var hunt=g.hunt;var me=int(g.phone)
 if hunt.show_bar() and (not hunt.result or hunt.age<5.):
  var x=w*.5-202
  var title="渡 苇 兽"
  var act={"bite":"咬合","tail":"扫尾","jet":"吸水","left":"抬左掌 · 右掌承重","right":"抬右掌 · 左掌承重","dive":"入水","swim":"沿河追击","land":"抢滩","rest":"气竭","fall":"失衡","net":"握绳引渡"}.get(hunt.state,"衰弱 · 引至竹围" if hunt.weak() else "巡滩")
  if not g.life:act="倒地 · 等待救援"
  if hunt.result:title=hunt.RESULTS[hunt.result];act="猎场记录"
  script(title,x,48,32,PAPER,404)
  meter("reed",x,62,404,11,float(hunt.hp)/hunt.cap,Color("ffad66"),Color("b64c30"))
  var parts=""
  for j in 4:
   if hunt.broken&(1<<j):parts+=" "+hunt.PARTS[j]
  var breaking=hunt.state in ["left","right","land"] and hunt.age<hunt.MOVES[hunt.state][0]+hunt.MOVES[hunt.state][1] and g.life>0 and not hunt.result
  if breaking:
   var status=act+("  "+parts if parts!="" else "")
   var tw=minf(458.,font.get_string_size(status,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x)
   script(status,w*.5-247,99,18,PAPER,470,false)
   battle.stamp(Vector2(w*.5+tw*.5+7,92),"断")
  else:script(act+"   "+parts,x-60,99,18,PAPER,524,false)
 var task=hunt.context(me)
 if task!="":
  var area=Rect2(w*.5-94,h-185,188,58)
  rect(area,Color("102022e5"),16)
  script(("按住 " if g.phone else "长按 E  ")+task,area.position.x,h-149,21,JADE,188,false)
  meter("rope",area.position.x,h-134,188,6,hunt.progress[me]/hunt.duration(task),JADE,Color("488aa6"))
  if g.phone:pad.append([area,"huntHold"])


func supply_icon(id,p,d):
 draw_set_transform(p,0,Vector2.ONE*d/100.)
 var shade=Color("101920")
 if id==12:id=6
 if id==11:
  for j in 3:
   var v=Vector2(14*j-14,12-12*j)
   draw_circle(v,22,Color("be512d"),true,-1,true)
   draw_circle(v+Vector2(-3,-3),19,Color("ffdd99"),true,-1,true)
   draw_line(v+Vector2(-10,-9),v+Vector2(7,8),Color("d98846"),4,true)
 elif id==3:
  draw_line(Vector2(-30,38),Vector2(26,-36),Color("e4ba80"),5,true)
  for a in 3:
   var c=[Color("88ba58"),Color("fff1d7"),Color("f69c9b")][a]
   var v=Vector2(-14,16)+Vector2(16,-20)*a
   draw_circle(v,15,shade,true,-1,true)
   draw_circle(v,14,c.darkened(.28),true,-1,true)
   draw_circle(v+Vector2(-1,-2),12,c,true,-1,true)
   draw_circle(v+Vector2(-4,-6),3,Color("ffffffaa"),true,-1,true)
 elif id==4:
  draw_circle(Vector2(0,-3),32,Color("80b5a7"),true,-1,true)
  draw_rect(Rect2(-17,23,34,9),Color("bddcc7"))
  draw_set_transform(p+Vector2.UP*d*.14,0,Vector2(1.,.52)*d/100.)
  draw_circle(Vector2.ZERO,34,Color("e6f3d8"),true,-1,true)
  draw_circle(Vector2.ZERO,29,Color("8da939"),true,-1,true)
  draw_arc(Vector2.ZERO,22,3.1,4.6,14,Color("f2e98e"),4,true)
 else:
  var c=[Color("e46945"),Color("ff9343"),Color("ffd58a"),Color("76b2bd"),Color("7ee0bf"),Color("9d93f9")][id-5]
  var shape=[[-36,2,-24,-24,7,-34,35,-8,25,22,-16,30],[-25,28,-34,-12,-7,-39,-11,-6,27,-35,34,4,12,30],[0,-36,30,-14,30,14,0,36,-30,14,-30,-14],[-28,-22,8,-36,31,-16,25,12,-13,36,-29,9],[-38,-12,-10,-38,-4,-18,21,-35,18,-14,39,-14,6,33,-4,30],[-7,-41,29,-15,15,28,-10,39,-30,5]][id-5]
  var pts=PackedVector2Array()
  for a in range(0,shape.size(),2):pts.append(Vector2(shape[a],shape[a+1]))
  var mid=Vector2(0,5)
  for a in pts.size():draw_colored_polygon(PackedVector2Array([pts[a-1],pts[a],mid]),c.lightened(.22) if a%3==1 else c.darkened(.13*(a%3)))
  draw_line(pts[1],mid,Color("fff9d591"),2,true)
 draw_set_transform(Vector2.ZERO)

func supply_button(x,y,w,s,cmd,on=false):
 var r=Rect2(x,y,w,48)
 rect(r,Color("165649") if on else Color("242f35"),8,JADE if on else RIM)
 script(s,x,y+31,18,PAPER,w,false)
 pad.append([r,cmd])

func provision_panel(mid,y,tall,w):
 var f=g.supplies;var b=g.bamboo;var id=b.selected
 var label=f.NAMES[id-3]+" ×"+str(b.data.totals[id])
 if id not in f.EDIBLE:
  supply_icon(id,Vector2(mid,y+tall*.32),tall*.51)
  script(label,mid-145,y+tall*.68,26,PAPER,290,false)
  script("材料   ·   "+("任务共享" if id==12 else ("赤汤鬼蟹" if id<8 else "渡苇兽")),mid-146,y+tall*.81,19,JADE,292,false)
  return
 y=minf(y,size.y-(310. if g.phone else 360.))
 var j=6 if id==11 else id-3
 supply_icon(id,Vector2(mid-102,y+52),78.)
 script(label,mid-62,y+42,23,PAPER,174,false)
 script("生命 +%d   %.1f 秒"%[f.HEAL[j],f.TIME[j]],mid-62,y+74,18,JADE,174,false)
 script("移动减速 %d%%  ·  最多携带 6 份"%roundi(100.-f.SPEED[j]*100.),mid-145,y+112,17,MUTED,290,false)
 supply_button(mid-131,y+130,262,"食用","provEat",true)
 for k in 2:
  var x=mid-131+135*k
  var item=f.prefs.slots[k]
  supply_button(x,y+190,127,f.NAMES[item-3] if item>=3 else "空槽 "+str(k+1),"provBind"+str(k),item==id)
  if not g.phone:
   supply_button(x,y+246,127,"请按键" if f.recording==k else "改键  "+OS.get_keycode_string(f.prefs.keys[k]),"provKey"+str(k),f.recording==k)
  else:supply_button(x,y+246,127,"解除","provClear"+str(k))
 if not g.phone:
  supply_button(mid-131,y+302,127,"解除绑定","provClear2")
  supply_button(mid+4,y+302,127,"重置按键","provReset")
 if f.flash_end>g.clock:script(f.flash,mid-157,y-26,19,gold,314,false)

func provision_press(cmd):
 var f=g.supplies;var k=int(cmd.right(1)) if cmd.right(1).is_valid_int() else 0
 f.recording=-1
 if cmd=="provEat":f.request(6 if g.bamboo.selected==11 else g.bamboo.selected-3)
 elif cmd.begins_with("provUse"):use_supply(k)
 elif cmd.begins_with("provBind"):f.bind_item(k,g.bamboo.selected)
 elif cmd.begins_with("provKey"):f.recording=k
 elif cmd=="provReset":f.prefs.keys=[KEY_4,KEY_5];g.bamboo.save()
 elif cmd.begins_with("provClear"):
  if k==2:k=f.prefs.slots.find(g.bamboo.selected)
  if k>=0:f.prefs.slots[k]=-2;g.bamboo.save()

func use_supply(k):
 if g.tide.active():return
 var f=g.supplies;var id=f.prefs.slots[k]
 if id in f.EDIBLE:f.request(6 if id==11 else id-3)
 else:f.feedback("请在背包中设置食物")

func provision_key(e):
 var f=g.supplies
 if not f.initialized or g.paused or atlas:return false
 var key=e.keycode
 if not g.bag_open:f.recording=-1
 if g.bag_open and f.recording>=0:
  if key==KEY_ESCAPE:f.recording=-1;return true
  if not ((key>=KEY_A and key<=KEY_Z) or (key>=KEY_4 and key<=KEY_9) or key==KEY_0) or key in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_Q,KEY_E,KEY_R,KEY_F,KEY_I,KEY_M,KEY_V,f.prefs.keys[1-f.recording]]:
   f.feedback("按键冲突，请换一个键");return true
  f.prefs.keys[f.recording]=key;f.recording=-1;g.bamboo.save();f.feedback("已更新快捷键");return true
 var k=f.prefs.keys.find(key)
 if k<0:return false
 if g.bag_open and g.bamboo.selected in [3,4,11] and g.bamboo.selected in filtered():f.bind_item(k,g.bamboo.selected)
 elif not g.menu:use_supply(k)
 return true

func provision_hud(w,h):
 var f=g.supplies
 if not f.initialized or not g.fight.started or g.life<=0 or g.paused:return
 var cx=w*.5
 for k in 2:
  var id=f.prefs.slots[k]
  if id<3:continue
  var count=g.bamboo.data.totals[id]
  var r=37. if g.phone else 28.
  var p=Vector2(maxf(w-332,cx+165),h-190+86*k) if g.phone else Vector2(cx-40+80*k,h-54)
  draw_circle(p,r,Color("0d1c22df"),true,-1,true)
  draw_circle(p,r,gold if count else MUTED,false,1.7,true)
  supply_icon(id,p-Vector2(3,2),r*1.51)
  if not count:draw_circle(p,r,Color("101622aa"))
  script(str(count),p.x+r*.27,p.y+r*.88,17,PAPER,23,false)
  if g.phone:pad.append([Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2.),"provUse"+str(k)])
  else:script(OS.get_keycode_string(f.prefs.keys[k]),p.x-38,p.y+22,17,gold,22,false)
 var c=f.jobs[f.me];var offer=f.context()
 var y=h-(188. if g.phone else 169.)
 if c<0 and offer<0:
  for j in 2:
   if f.left(f.me,j)<=0:continue
   if (j==0 and (g.fight.hp or g.fight.rest<=0.)) or (j==1 and (not g.hunt.active or g.hunt.result!=1)):continue
   var pos=g.crab.position+Vector3.UP*1. if j==0 else g.hunt.ground(g.hunt.pos)+Vector3.UP*2.7
   if pos.distance_to(g.body.position)>14. or g.cam.is_position_behind(pos):continue
   var v=g.cam.unproject_position(pos)
   if v.y<153. or v.y>h-70.:continue
   var seconds=ceili(g.fight.rest if not j else 60.-g.hunt.age)
   draw_colored_polygon(PackedVector2Array([v+Vector2(0,-10),v+Vector2(7,0),v+Vector2(0,10),v+Vector2(-7,0)]),gold)
   script("剥取  %ds"%maxi(0,seconds),v.x-71,v.y-18,18,Color("ff9566") if seconds<=5 else PAPER,142,false)
 if (c>=0 or offer>=0) and not g.story.op() and not (g.story.work and g.story.worker==f.me):
  var id=c if c>=0 else offer
  var prefix="" if g.phone else "E  "
  var text=""
  if id==6:text="烤蟹肉   %.1f 秒"%maxf(0.,f.TIME[id]-g.clock+f.since[f.me])
  elif id>=4:text=prefix+"取用  "+f.NAMES[id-4]+("  ·  补货中" if not f.spare(f.me,id-4) else "")
  elif id>=2:
   var sec=ceili(g.fight.rest if id==2 else 60.-g.hunt.age)
   text=("长按 "+prefix if c<0 else "")+"剥取   剩余 %d/3   ·   %ds"%[f.left(f.me,id-2),sec]
  else:text=f.NAMES[id]+"   %.1f 秒"%maxf(0.,f.TIME[id]-g.clock+f.since[f.me])
  var area=Rect2(cx-157,y,314,62)
  rect(area,Color("0d1b20ea"),13,RIM)
  script(text,cx-151,y+34,20,PAPER,302,false)
  if c>=0:
   var u=clampf((g.clock-f.since[f.me])/f.TIME[c],0.,1.)
   rect(Rect2(cx-139,y+45,278,7),Color("395159"),3)
   if u>.01:rect(Rect2(cx-139,y+45,278*u,7),JADE,3)
  if g.phone and offer>=0:pad.append([area,"provTake"])
 if f.flash_end>g.clock:
  var off=clampf((f.flash_end-g.clock)*3.,0.,1.)
  if f.flash_id>=0:supply_icon(f.flash_id,Vector2(cx-94,y-34.+off*9.),40.)
  script(f.flash,cx-196,y-28.+off*13.,21,Color(gold,off),392,false)

