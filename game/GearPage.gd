extends RefCounted
const GOLD=Color("f6cc80")
const JADE=Color("95ecd0")
const PAPER=Color("fff3d7")
const MUTED=Color("bdcac1")
const RULE=Color("435054")
var u
var g
var m
var icons=[]
var opened=false
var from_sheet=false
var prev=[]
var item=-1
var target=-1
var alt=false
var old_life=0
var pointer=-1
var down=""
var origin=Vector2.ZERO
var opened_at=-1.
var chosen_at=-1.
var offset=Vector2.ZERO
var ratio=1.

func setup(hud):
 u=hud;g=u.g;m=g.gearbag

func reset():
 opened=false;from_sheet=false;prev=[]
 unpress()

func unpress():
 pointer=-1;down="";u.finger=-1;u.tip_id=-1

func enter(source):
 if opened or not m.can_change():return
 var via_sheet=g.show_stats
 if via_sheet:
  g.bag()
 if not g.bag_open:return
 from_sheet=via_sheet
 prev=[u.bag_group,u.bag_page,g.bamboo.selected]
 unpress();u.pad.clear();u.close_time=-1.;g.supplies.recording=-1
 opened=true;old_life=g.life;opened_at=g.clock;m.message=""
 pick(source if m.items.has(source) else m.current)
 g.bamboo.sound(3)

func leave(close=false):
 if not opened:return
 unpress();u.pad.clear()
 opened=false
 u.bag_group=prev[0];u.bag_page=prev[1];g.bamboo.selected=prev[2]
 if close:g.menu_toggle()
 elif from_sheet:g.sheet()
 else:u.bag_time=g.clock-.12
 from_sheet=false

func interrupted():
 unpress()
 if opened:leave(true)

func pick(id):
 if not m.items.has(id):return
 item=id;chosen_at=g.clock;target=m.slots.find(item)
 if target<0:target=m.slots.find(m.EMPTY)
 alt=false;m.message=""

func remove_ok():
 return m.slots.has(item) and m.slots.count(m.EMPTY)<2

func action_name():
 if m.pending>=0:return "切换中…"
 if target<0:return "请选择装备位"
 var src=m.slots.find(item)
 var old=m.slots[target]
 if target==src:return "已手持" if m.current==item else "拿在手上"
 if old==m.EMPTY:return ("移动到 " if src>=0 else "装备到 ")+str(target+1)+" 号位"
 if src>=0:return "互换 %d、%d 号位"%[mini(src,target)+1,maxi(src,target)+1]
 return ("替换并改持" if old==m.current else "替换为")+m.label(item)

func do_action(cmd):
 if cmd=="gearOpen":enter(-1);return
 if cmd=="gearFrom":enter(g.bamboo.selected);return
 if not opened:return
 if cmd=="gearBack":leave();return
 if cmd=="gearClose":leave(true);return
 if not m.can_change():return
 if cmd.begins_with("gearItem"):
  pick(int(cmd.substr(8)));g.bamboo.sound(3)
 elif cmd.begins_with("gearSlot"):
  target=int(cmd.right(1));alt=false;m.message="";g.bamboo.sound(3)
 elif cmd in ["gearMain","gearRemove"]:
  var remove=cmd=="gearRemove"
  if remove and not remove_ok():return
  var change=m.plan(item,target,not remove and target==m.slots.find(item),remove)
  if m.apply(change):
   alt=false
   if m.pending<0 and remove:target=m.slots.find(m.EMPTY)
   u.pad.clear()

func hit(p):
 for b in u.pad:
  if b[0].has_point(p):return b[1]
 return ""

func input(e):
 if not opened:return false
 if e is InputEventKey and e.pressed and not e.echo:
  var code=e.keycode
  if code==KEY_ESCAPE:leave();return true
  if code==KEY_I:leave(true);return true
  if m.pending>=0:return true
  if code==KEY_LEFT or code==KEY_RIGHT:
   var i=posmod(m.items.find(item)+(1 if code==KEY_RIGHT else -1),m.items.size())
   do_action("gearItem"+str(m.items[i]))
  elif code in [KEY_UP,KEY_DOWN,KEY_TAB]:
   if remove_ok() and target==m.slots.find(item):alt=not alt
  elif code>=KEY_1 and code<=KEY_3:do_action("gearSlot"+str(code-KEY_1))
  elif code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:do_action("gearRemove" if alt else "gearMain")
  return true
 var touch=e is InputEventScreenTouch
 var mouse=e is InputEventMouseButton and not g.phone and e.button_index==MOUSE_BUTTON_LEFT
 if not mouse and not touch:return true
 var key=e.index if touch else -2
 if e.pressed:
  if pointer==-1:
   pointer=key;origin=e.position;down=hit(origin)
 elif pointer==key:
  var cmd=down
  unpress()
  if touch and (e.canceled or origin.distance_to(e.position)>=18.):return true
  if cmd!="" and hit(e.position)==cmd:do_action(cmd)
 return true

func update():
 if not opened:return
 if not g.bag_open or not g.menu:reset();return
 if g.life<old_life or g.paused or g.joining or not g.connected or g.app_paused or g.backgrounded:
  interrupted()
  return
 old_life=g.life

func icon(id,center,size):
 prepare()
 var tex=icons[m.ITEMS.find(id)]
 if not tex:return
 var box=Rect2(center-Vector2.ONE*size*.5,Vector2.ONE*size)
 u.draw_texture_rect(tex,Rect2(box.position+Vector2(1,3),box.size),false,Color("05070ab0"))
 u.draw_texture_rect(tex,box,false)

func tag(id,cell):
 var i=m.slots.find(id)
 if i<0:return
 var s=clampf(cell.size.x*.25,22.,32.)
 u.rect(Rect2(cell.position.x+3,cell.end.y-s-3,s,s),Color("11191dfc"),4)
 u.txt(str(i+1),cell.position.x+3,cell.end.y-s*.27-3,roundi(s*.72),GOLD if id==m.current else PAPER,s)

func bag_info(id,mid,y,tall,w):
 var width=minf(310.,w*.21)
 var s=minf(tall*.45,width*.5)
 var x=mid-width*.5
 icon(id,Vector2(mid,y+tall*.25),s)
 u.script(m.label(id),x,y+tall*.59,32,PAPER,width)
 var pos=m.slots.find(id)
 var state="未装备" if pos<0 else ("手持" if id==m.current else "已装备")+" · "+str(pos+1)+" 号位"
 u.txt("武器 · "+state,x,y+tall*.72,19,MUTED,width)
 var zone=Rect2(x,y+tall*.8,width,60 if g.phone else 52)
 u.rect(zone,GOLD,6)
 u.txt("去装备",x,zone.get_center().y+7,21,Color("39270b"),width)
 u.pad.append([zone,"gearFrom"])

func header(x,y,active,mobile):
 var h=94. if mobile else 64.
 var w=207. if mobile else 146.
 u.rect(Rect2(x,y-h,2*w,h+1),Color("10191df7"),8)
 for j in 2:
  var left=x+j*w
  u.script(["属性" if from_sheet else "背包","装备"][j],left,y-h*.33,40 if mobile else 33,GOLD if active==j else MUTED,w)
  if j==active:u.stroke(left+w*.18,y-10,w*.64,4,GOLD)
  else:button_area(Rect2(left,y-h,w,h),"gearBack" if opened else "gearOpen")
 u.draw_line(Vector2(x+w,y-h*.77),Vector2(x+w,y-h*.25),RULE,2)

func button_area(box,cmd):
 u.pad.append([Rect2(offset+box.position*ratio,box.size*ratio),cmd])

func bag_header(y):
 offset=Vector2.ZERO;ratio=1.
 header(32.,y,0,g.phone)

func corners(r):
 for dx in [-1,1]:
  for dy in [-1,1]:
   var p=r.get_center()+Vector2(dx,dy)*(r.size*.5-Vector2.ONE*5)
   u.draw_polyline(PackedVector2Array([p-Vector2(dx*12,0),p,p-Vector2(0,dy*12)]),PAPER,3.,true)

func action(r,label,cmd,primary,live,focus=false):
 var hover=not g.phone and r.has_point((u.get_local_mouse_position()-offset)/ratio)
 var fill=GOLD if primary else Color("243035")
 if not live:fill=Color("243035")
 elif down==cmd:fill=fill.darkened(.16)
 elif hover:fill=fill.lightened(.12)
 u.rect(r,fill,6,GOLD if primary and live else RULE)
 if primary and live:u.rect(r.grow(-4),Color.TRANSPARENT,3,Color("73471073"))
 if focus and live:corners(r)
 var text=Color("352611") if primary and live else PAPER if live else MUTED
 var px=29 if g.phone else 23
 px=mini(px,int((r.size.x-18.)/maxi(label.length(),1)))
 u.txt(label,r.position.x,r.get_center().y+px*.35,px,text,r.size.x)
 if live:button_area(r,cmd)

func slot(i,r):
 var id=m.slots[i]
 var active=id==m.current
 var focus=target==i
 var from=m.slots.find(item)
 var moving=from>=0 and target>=0 and from!=target
 var outgoing=moving and i==from
 var col=JADE if focus or outgoing else GOLD if active else MUTED
 var fill=Color("183e38") if focus or outgoing else Color("302d26") if active else Color("1b2629")
 var time=g.clock-m.marked_at
 var pulse=m.marked.has(i) and time<.18
 if pulse:fill=fill.lightened(.09*(1.-time/.18))
 u.rect(r,fill,6,JADE if focus or outgoing else Color("89744f") if active else RULE)
 if id<0:
  var line=PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y),r.position])
  for j in 4:u.draw_dashed_line(line[j],line[j+1],col,2.,9.)
 var x=r.position.x;var y=r.get_center().y
 u.rect(Rect2(x+17,y-16,32,32),Color("10191d70"),4,col)
 u.txt(str(i+1),x+17,y+8,22,col,32)
 if id>=0:icon(id,Vector2(x+96,y),minf(75.,r.size.y*.9))
 else:
  u.draw_line(Vector2(x+85,y),Vector2(x+107,y),JADE,2.)
  u.draw_line(Vector2(x+96,y-11),Vector2(x+96,y+11),JADE,2.)
 u.txt(m.label(id),x+141,y+9,27 if g.phone else 24,PAPER if id!=-1 and not active else col)
 var state=""
 if outgoing:state="移到 "+str(target+1)
 elif focus and id!=item:
  if id<0:state="待装入"
  elif from<0:state="将收回"
  else:state="移到 "+str(from+1)
 elif active:state="手持"
 elif focus:state="已装备"
 if state=="手持":u.stroke(r.end.x-96,y-17,78,35,Color("69512b"))
 u.txt(state,r.end.x-113,y+8,23 if g.phone else 19,col,110)
 if pulse:
  var f=smoothstep(0.,.08,time)
  var a=1.-smoothstep(.08,.18,time)
  u.draw_line(Vector2(r.get_center().x-(r.size.x-28)*.5*f,r.end.y-3),Vector2(r.get_center().x+(r.size.x-28)*.5*f,r.end.y-3),Color(GOLD,a),3.)
 button_area(r,"gearSlot"+str(i))

func caption(x,y,title,w,ext=""):
 u.script(title,x,y,36 if g.phone else 30)
 if ext!="":u.right_text(ext,x+w,y-1,24 if g.phone else 19,MUTED)
 if not g.phone:
  u.draw_line(Vector2(x,y+16),Vector2(x+w,y+16),RULE)
  u.rule(x,y+16,36)

func details(x,y,w,height):
 var id=m.ITEMS.find(item)
 var name=m.label(item)
 var fs=56 if g.phone else 48
 u.script(name,x,y+fs,fs)
 var sx=x+name.length()*fs+16
 u.rect(Rect2(sx,y+5,30,49),Color("ac402e"),4,Color("d96745"))
 u.script("近" if id==1 else "远",sx,y+25,20,PAPER,30)
 u.script("战" if id==1 else "程",sx,y+47,20,PAPER,30)
 var nums=m.stats(id)
 var labels=["基础伤害","距离" if id==1 else "射程","攻击间隔"]
 if g.phone:
  u.draw_line(Vector2(x,y+74),Vector2(x+w,y+74),RULE)
  for j in 3:
   u.txt(labels[j],x,y+119+49*j,26,MUTED)
   u.right_text(nums[j],x+w,y+119+49*j,29,PAPER)
 else:
  u.txt(["长按蓄力，1.50 秒蓄满。","轻重连段蓄势，也能砍竹。","拉开距离，瞄准后射击。"][id],x,y+93,21,MUTED)
  u.draw_line(Vector2(x,y+118),Vector2(x+w,y+118),RULE)
  for j in 3:
   var a=x+w*[0.,.38,.70][j]
   u.txt(labels[j],a,y+155,20,MUTED)
   u.txt(nums[j],a,y+196,26,PAPER)
 var bh=96 if g.phone else 61
 var bottom=y+height-bh
 var same=target>=0 and target==m.slots.find(item)
 if same:
  action(Rect2(x,bottom,w*.48,bh),"收回背包" if remove_ok() else "至少保留一把","gearRemove",false,remove_ok() and m.can_change(),alt)
  x+=w*.52;w*=.48
 action(Rect2(x,bottom,w,bh),action_name(),"gearMain",true,m.can_change() and target>=0 and not (same and m.current==item),not alt and same and m.current!=item)

func notice():
 var s=""
 if target>=0 and target!=m.slots.find(item) and m.slots[target]>=0 and not m.slots.has(item):
  s=m.label(m.slots[target])+" 将收回背包"+("，改持"+m.label(item) if m.slots[target]==m.current else "")
 elif alt and item==m.current and remove_ok():
  s="收起后改持"+m.label(m.slots[m.next_index(target,m.slots)])
 elif target==m.slots.find(item) and item==m.current and remove_ok():
  s="收起后改持"+m.label(m.slots[m.next_index(target,m.slots)])
 if m.message_end>g.clock and m.message!="":s=m.message
 if s!="":
  u.rect(Rect2(1018,top-73,418,63),Color("11191df8"),6,RULE)
  u.txt(s,1018,top-33,21,GOLD,418)

var top=0.
func draw(w,h):
 prepare()
 u.player_panel()
 if g.hunt.show_bar():u.hunt_display(w,h)
 elif g.crab.visible and g.fight.wind>0:
  u.script("赤汤鬼蟹  ·  "+("缩壳" if g.fight.guard else ["横扫","上挑","水震","合钳"][clampi(g.fight.combo,0,3)]),w*.5-200,68,26,GOLD,400)
 u.pad.clear()
 var phone=g.phone
 top=494. if phone else 546.
 ratio=minf(w/1600.,h/(820. if phone else 900.))
 var reveal=smoothstep(0.,.11,g.clock-opened_at)
 offset=Vector2((w-1600.*ratio)*.5,h-900.*ratio+(1.-reveal)*12.)
 u.draw_set_transform(offset,0,Vector2.ONE*ratio)
 var edge=offset.x/ratio
 u.draw_texture_rect(u.bag_fade,Rect2(-edge,top-44,1600+edge*2,44),false)
 u.draw_rect(Rect2(-edge,top,1600+edge*2,900-top),Color("111a1efc"))
 u.rule(28,top,1544)
 header(58,top,1,phone)
 var center=Vector2(1508,top-(57 if phone else 36))
 var radius=40 if phone else 27
 u.draw_circle(center,radius,Color("10191dda"),true,-1,true)
 u.draw_arc(center,radius,0.,TAU,48,u.RIM,1.,true)
 u.draw_polyline(PackedVector2Array([center+Vector2(-12,-5),center+Vector2(0,7),center+Vector2(12,-5)]),PAPER,4.,true)
 button_area(Rect2(center-Vector2.ONE*50,Vector2.ONE*100),"gearClose")
 var x=60 if phone else 74
 var l=149 if phone else 146
 var gap=16 if phone else 21
 var line=top+57
 var mid=616 if phone else 640
 var right=1094 if phone else 1138
 var wide=398 if phone else 416
 for dx in [mid-39,right-42]:
  u.draw_line(Vector2(dx,top+36),Vector2(dx,861),RULE)
 caption(x,line,"背包武器",3*l+2*gap,"共 "+str(m.items.size())+" 把")
 caption(mid,line,"装备位",wide)
 for i in 3:
  var id=m.items[i]
  var cell=Rect2(x+i*(l+gap),line+(57 if phone else 36),l,l)
  var chosen=id==item
  var cmd="gearItem"+str(id)
  var over=not phone and cell.has_point((u.get_local_mouse_position()-offset)/ratio)
  u.rect(cell,Color("18443e") if chosen else Color("35444b") if over else Color("252e32"),8,JADE if chosen else Color("536063"))
  if chosen:corners(cell)
  var mult=.98 if down==cmd else 1.-.02*(1.-smoothstep(0.,.08,g.clock-chosen_at)) if chosen else 1.
  icon(id,cell.get_center(),l*1.04*mult)
  tag(id,cell)
  u.txt(m.label(id),cell.position.x,cell.end.y+(43 if phone else 37),27 if phone else 23,JADE if chosen else PAPER,l)
  button_area(Rect2(cell.position,cell.size+Vector2(0,48)),cmd)
  slot(i,Rect2(mid,top+(80+103*i if phone else 86+81*i),wide,96 if phone else 71))
 if phone:u.txt("点选武器，再选位置",x,862,25,MUTED,3*l+2*gap)
 else:
  u.txt("←  →  选择武器",x,867,19,MUTED)
  u.right_text("1 / 2 / 3  选择位置",x+3*l+2*gap,867,19,MUTED)
 details(right,top+34,446 if phone else 388,346 if phone else 280)
 notice()
 u.draw_set_transform(Vector2.ZERO)


# Cache small vector illustrations on first opening. No new scene textures.
const ART=[
 '<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="-64 -64 128 128"><defs><linearGradient id="brass" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#875126" stop-opacity="1"/><stop offset="0.25" stop-color="#e9a248" stop-opacity="1"/><stop offset="0.5" stop-color="#fff2b2" stop-opacity="1"/><stop offset="0.75" stop-color="#f9c464" stop-opacity="1"/><stop offset="1" stop-color="#a75719" stop-opacity="1"/></linearGradient><linearGradient id="wood" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#48261e" stop-opacity="1"/><stop offset="0.3333333333333333" stop-color="#9c5831" stop-opacity="1"/><stop offset="0.6666666666666666" stop-color="#713622" stop-opacity="1"/><stop offset="1" stop-color="#431f17" stop-opacity="1"/></linearGradient><radialGradient id="core" cx=".43" cy=".42" r=".58"><stop stop-color="#073b4a"/><stop offset=".34" stop-color="#03595f"/><stop offset=".72" stop-color="#15edbd"/><stop offset=".89" stop-color="#aaffeb"/><stop offset="1" stop-color="#faffff"/></radialGradient></defs><g transform="rotate(43)"><rect x="-3.65" y="-30" width="7.3" height="88" rx="2" fill="url(#wood)" stroke="#3f241a" stroke-width="1" /><path d="M-1.8 -28L-1.8 56" fill="none" stroke="#eaae65" stroke-width="0.8" opacity="0.7" /><rect x="-5" y="-21" width="10" height="3.6" rx="0.65" fill="url(#brass)" stroke="#5a341e" stroke-width="0.35" /><path d="M-4.3 -20.5L1.4 -20.5" fill="none" stroke="#fff3ad" stroke-width="0.75" opacity="1" /><rect x="-5" y="9" width="10" height="3.6" rx="0.65" fill="url(#brass)" stroke="#5a341e" stroke-width="0.35" /><path d="M-4.3 9.5L1.4 9.5" fill="none" stroke="#fff3ad" stroke-width="0.75" opacity="1" /><rect x="-5" y="31" width="10" height="3.6" rx="0.65" fill="url(#brass)" stroke="#5a341e" stroke-width="0.35" /><path d="M-4.3 31.5L1.4 31.5" fill="none" stroke="#fff3ad" stroke-width="0.75" opacity="1" /><rect x="-5" y="54" width="10" height="3.6" rx="0.65" fill="url(#brass)" stroke="#5a341e" stroke-width="0.35" /><path d="M-4.3 54.5L1.4 54.5" fill="none" stroke="#fff3ad" stroke-width="0.75" opacity="1" /><path d="M-5 -25Q-15 -33 -15 -42L0 -36L15 -43Q14 -31 5 -25Z" fill="url(#brass)" stroke="#915021" stroke-width="1" opacity="1" /><circle cx="0" cy="-44" r="14.3" fill="url(#core)" stroke="#dbfff0" stroke-width="1" /><circle cx="-5" cy="-50" r="3.8" fill="#fbffff" stroke="none" stroke-width="1" /><circle cx="1" cy="-54" r="1.8" fill="#faffff" stroke="none" stroke-width="1" /><path d="M-15 -45Q-11 -35 -5 -30L0 -37L5 -30Q12 -36 15 -45Q14 -30 5 -25H-5Q-14 -31 -15 -45" fill="url(#brass)" stroke="#935625" stroke-width="0.6" opacity="1" /><rect x="-7" y="-27" width="14" height="4" rx="0.65" fill="url(#brass)" stroke="#5a341e" stroke-width="0.35" /><path d="M-6.3 -26.5L1.4 -26.5" fill="none" stroke="#fff3ad" stroke-width="0.75" opacity="1" /></g></svg>',
 '<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="-64 -64 128 128"><defs><linearGradient id="brass" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#875126" stop-opacity="1"/><stop offset="0.25" stop-color="#e9a248" stop-opacity="1"/><stop offset="0.5" stop-color="#fff2b2" stop-opacity="1"/><stop offset="0.75" stop-color="#f9c464" stop-opacity="1"/><stop offset="1" stop-color="#a75719" stop-opacity="1"/></linearGradient><linearGradient id="wood" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#48261e" stop-opacity="1"/><stop offset="0.3333333333333333" stop-color="#9c5831" stop-opacity="1"/><stop offset="0.6666666666666666" stop-color="#713622" stop-opacity="1"/><stop offset="1" stop-color="#431f17" stop-opacity="1"/></linearGradient><linearGradient id="blade" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#ffe8aa" stop-opacity="1"/><stop offset="0.25" stop-color="#cb893a" stop-opacity="1"/><stop offset="0.5" stop-color="#edb95d" stop-opacity="1"/><stop offset="0.75" stop-color="#ffe3a0" stop-opacity="1"/><stop offset="1" stop-color="#fff9d5" stop-opacity="1"/></linearGradient></defs><g transform="rotate(43)"><rect x="-4.5" y="28" width="9" height="32" rx="0.8" fill="url(#wood)" stroke="#3f241a" stroke-width="1" /><path d="M-4 32L4 34" fill="none" stroke="#cda773" stroke-width="1.8" opacity="0.7" /><path d="M-4 36L4 38" fill="none" stroke="#cda773" stroke-width="1.8" opacity="0.7" /><path d="M-4 40L4 42" fill="none" stroke="#cda773" stroke-width="1.8" opacity="0.7" /><path d="M-4 44L4 46" fill="none" stroke="#cda773" stroke-width="1.8" opacity="0.7" /><path d="M-4 48L4 50" fill="none" stroke="#cda773" stroke-width="1.8" opacity="0.7" /><path d="M-4 52L4 54" fill="none" stroke="#cda773" stroke-width="1.8" opacity="0.7" /><rect x="-5" y="55" width="10" height="4" rx="0.65" fill="url(#brass)" stroke="#5a341e" stroke-width="0.35" /><path d="M-4.3 55.5L1.4 55.5" fill="none" stroke="#fff3ad" stroke-width="0.75" opacity="1" /><path d="M-5 31L-5 -57L-3 -61H6V31Z" fill="url(#blade)" stroke="#3f241a" stroke-width="1.2" opacity="1" /><path d="M2 30V-58L5 -60V30Z" fill="#fffeed" stroke="none" stroke-width="1" opacity="1" /><path d="M-4 -56V30" fill="none" stroke="#f5ce6b" stroke-width="1" opacity="1" /><rect x="-5.7" y="-47" width="11.45" height="2.7" rx="0.3" fill="#8e552d" stroke="none" stroke-width="1" /><path d="M-5 -44.4L5 -44.4" fill="none" stroke="#ffe192" stroke-width="0.9" opacity="1" /><rect x="-5.7" y="-18" width="11.45" height="2.7" rx="0.3" fill="#8e552d" stroke="none" stroke-width="1" /><path d="M-5 -15.4L5 -15.4" fill="none" stroke="#ffe192" stroke-width="0.9" opacity="1" /><rect x="-5.7" y="12" width="11.45" height="2.7" rx="0.3" fill="#8e552d" stroke="none" stroke-width="1" /><path d="M-5 14.6L5 14.6" fill="none" stroke="#ffe192" stroke-width="0.9" opacity="1" /><rect x="-12.5" y="24" width="25" height="5" rx="0.65" fill="url(#brass)" stroke="#5a341e" stroke-width="0.35" /><path d="M-11.8 24.5L1.4 24.5" fill="none" stroke="#fff3ad" stroke-width="0.75" opacity="1" /><rect x="-6" y="29" width="12" height="3" rx="0.65" fill="url(#brass)" stroke="#5a341e" stroke-width="0.35" /><path d="M-5.3 29.5L1.4 29.5" fill="none" stroke="#fff3ad" stroke-width="0.75" opacity="1" /></g></svg>',
 '<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="-64 -64 128 128"><defs><linearGradient id="brass" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#875126" stop-opacity="1"/><stop offset="0.25" stop-color="#e9a248" stop-opacity="1"/><stop offset="0.5" stop-color="#fff2b2" stop-opacity="1"/><stop offset="0.75" stop-color="#f9c464" stop-opacity="1"/><stop offset="1" stop-color="#a75719" stop-opacity="1"/></linearGradient><linearGradient id="wood" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#48261e" stop-opacity="1"/><stop offset="0.3333333333333333" stop-color="#9c5831" stop-opacity="1"/><stop offset="0.6666666666666666" stop-color="#713622" stop-opacity="1"/><stop offset="1" stop-color="#431f17" stop-opacity="1"/></linearGradient></defs><g transform="rotate(49)"><path d="M-14 -56L-14 56" fill="none" stroke="#fff4bc" stroke-width="1.25" opacity="1" /><g transform="scale(1 -1)"><path d="M3 8 C11 21 9 30 3 40 Q-3 50 -12 56L-13 60L-18 57L-16 53Q-4 43 0 32Q3 24 -4 10Z" fill="url(#wood)" stroke="#492318" stroke-width="1.25" opacity="1" /><path d="M4 12C12 24 3 43 -14 55" fill="none" stroke="#ed9c4a" stroke-width="1.65" opacity="1" /><path d="M-2 16Q5 31 -12 49" fill="none" stroke="#b3723f" stroke-width="1.2" opacity="1" /><path d="M-5 8L4 7L7 17L-1 19Z" fill="url(#brass)" stroke="#3f241a" stroke-width="0.7" opacity="1" /><path d="M-15 51L-9 54L-13 61L-19 58Z" fill="url(#brass)" stroke="#3f241a" stroke-width="0.8" opacity="1" /><path d="M-9 46L-5 49L-7 51L-11 48Z" fill="#fcd381" stroke="none" stroke-width="1" opacity="1" /></g><g transform="scale(1 1)"><path d="M3 8 C11 21 9 30 3 40 Q-3 50 -12 56L-13 60L-18 57L-16 53Q-4 43 0 32Q3 24 -4 10Z" fill="url(#wood)" stroke="#492318" stroke-width="1.25" opacity="1" /><path d="M4 12C12 24 3 43 -14 55" fill="none" stroke="#ed9c4a" stroke-width="1.65" opacity="1" /><path d="M-2 16Q5 31 -12 49" fill="none" stroke="#b3723f" stroke-width="1.2" opacity="1" /><path d="M-5 8L4 7L7 17L-1 19Z" fill="url(#brass)" stroke="#3f241a" stroke-width="0.7" opacity="1" /><path d="M-15 51L-9 54L-13 61L-19 58Z" fill="url(#brass)" stroke="#3f241a" stroke-width="0.8" opacity="1" /><path d="M-9 46L-5 49L-7 51L-11 48Z" fill="#fcd381" stroke="none" stroke-width="1" opacity="1" /></g><rect x="-3.7" y="-10" width="7.4" height="20" rx="1" fill="url(#wood)" stroke="#3f241a" stroke-width="1" /><path d="M-4 -8L4 -6.9" fill="none" stroke="url(#brass)" stroke-width="1.98" opacity="1" /><path d="M-4 -4.8L4 -3.7" fill="none" stroke="url(#brass)" stroke-width="1.98" opacity="1" /><path d="M-4 -1.5999999999999996L4 -0.5" fill="none" stroke="url(#brass)" stroke-width="1.98" opacity="1" /><path d="M-4 1.6000000000000014L4 2.700000000000001" fill="none" stroke="url(#brass)" stroke-width="1.98" opacity="1" /><path d="M-4 4.800000000000001L4 5.9" fill="none" stroke="url(#brass)" stroke-width="1.98" opacity="1" /><path d="M-4 8L4 9.1" fill="none" stroke="url(#brass)" stroke-width="1.98" opacity="1" /></g></svg>'
]

func prepare():
 if icons.size():return
 for svg in ART:
  var img=Image.new()
  if img.load_svg_from_string(svg)==OK:
   img.generate_mipmaps()
   icons.append(ImageTexture.create_from_image(img))
  else:icons.append(null)
