extends RefCounted
# Local host opt-in. Never put the switch in the shared update or player settings.
const LABELS=["池边接委托","讨伐鬼蟹","交付蟹钳","河边搭篝火","架上蟹钳","翻烤蟹钳","破岩登场","迎战渡苇兽","河边晚餐"]
const SLOT="chapter_debug"
var visible=false
var was_menu=false
var check_at=0
var waiting=0
var received=[]
var error=""

func enabled(g):
 var root=OS.get_environment("LOCALAPPDATA")
 if g.phone or root.is_empty() or not OS.has_feature("windows"):return false
 var path=root.path_join("SawaDuo/chapter-tools.enabled")
 return FileAccess.file_exists(path) and FileAccess.get_file_as_string(path).strip_edges()=="1"

func available(g):
 return not g.phone and g.connected and g.fight.started and g.story.data!=null and not (g.joining or g.paused or g.fetching or g.applying or g.wait_peer or g.sync_required or g.voted)

func close(g):
 visible=false
 if not was_menu and g.menu and not g.joining:g.menu_toggle()
 g.ui.queue_redraw()

func panel(ui):
 return Rect2((ui.size-Vector2(476,276))*.5,Vector2(476,276))

func button(ui,i):
 return Rect2(panel(ui).position+Vector2(28+i*216,148),Vector2(204,55))

func input(ui,e):
 var g=ui.g
 if g.phone:return false
 if e is InputEventKey and e.keycode==KEY_F10:
  if e.pressed and not e.echo:
   if visible:close(g)
   elif available(g) and enabled(g):
    was_menu=g.menu
    if not g.menu:g.menu_toggle()
    error="";visible=true;ui.queue_redraw()
  return visible
 if not visible:return false
 if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:close(g)
 elif e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
  for i in 2:
   if button(ui,i).has_point(e.position):
    if not available(g) or not enabled(g):close(g)
    elif commit(g,i==1):visible=false
    ui.queue_redraw()
    break
 return true

func draw(ui):
 var g=ui.g
 if not available(g) or not g.menu or (Time.get_ticks_msec()>=check_at and not enabled(g)):
  close(g);return
 if Time.get_ticks_msec()>=check_at:check_at=Time.get_ticks_msec()+400
 var r=panel(ui);var x=r.position.x;var y=r.position.y
 var old=g.bamboo.data.get(SLOT,{}).get("undo",{})
 ui.draw_rect(Rect2(Vector2.ZERO,ui.size),Color("08111399"))
 ui.rect(r,Color("152427fa"),15,Color("a38e64"))
 ui.script("开发者工具",x+28,y+47,27,ui.PAPER)
 ui.script("仅房主   /   临时调试",x+294,y+44,15,ui.gold,-1,false)
 ui.draw_line(Vector2(x+28,y+66),Vector2(x+448,y+66),Color("92876e80"))
 ui.script("第一章   ·   "+LABELS[g.story.phase],x+28,y+102,21,ui.JADE)
 ui.script(("可撤销至   "+LABELS[old.phase]) if old else "重置时自动保留一次进度",x+28,y+130,15,ui.MUTED,-1,false)
 for i in 2:
  var b=button(ui,i);var ok=i==0 or not old.is_empty()
  var tint=ui.gold if not i else ui.JADE
  ui.rect(b,Color(tint,.23 if ok and b.has_point(ui.get_local_mouse_position()) else .07),8,Color(tint,.72 if ok else .15))
  ui.script(["重置第一章","撤销上次重置"][i],b.position.x,y+183,20,tint if ok else Color("81908c"),204)
 ui.script(error if error else "F10 / Esc  隐藏     ·     保留等级和普通物品",x,y+246,15,ui.MUTED,476,false)

func commit(g,undo):
 if not available(g) or not enabled(g):return false
 var s=g.story;var bag=s.bag;var d=bag.data
 var old=d.get(SLOT,{})
 if undo and not old.has("undo"):return false
 var meta={"seq":old.get("seq",0)%9998+1}
 var next=s.data.duplicate(true)
 if undo:
  next=old.undo.duplicate(true)
  # Do not roll back guest payment receipts.
  next.paid=s.data.paid;next.last=s.data.last
  if next.phase==s.BREACH:next.phase=s.BATTLE
  next.fallback=next.phase==s.SHELL and d.totals[6]<=0
 else:
  meta.undo=s.data.duplicate(true)
  next.merge({"phase":s.ASK,"site":1,"spin":0,"due":{},"extra":0,"fallback":false},true)
  next.erase("epilogue")
 var claw=d.totals[12];var existed=d.has(SLOT)
 d[SLOT]=meta;d.supper=next;d.totals[12]=int(next.phase in [s.BUILD,s.FIRE])
 if not bag.save():
  d.supper=s.data;d.totals[12]=claw
  if existed:d[SLOT]=old
  else:d.erase(SLOT)
  error="保存失败，章节进度未变"
  return false
 s.data=next
 waiting=(bag.guest if bag.guest else -1) if g.online and g.have else 0
 apply_stage(g,next.phase)
 s.send_state();g.hunt.sync();g.fight.sync_team();g.supplies.send_left()
 g.say("已恢复 · "+LABELS[next.phase] if undo else "第一章已重置 · 去池边找阿榫")
 return true

# Ordered room frames. Only the host issues a relocation. Block stale actions
# until the current guest acknowledges, keeping inventory receipts flowing.
func sync(s):
 if not waiting:return
 if waiting==-1:waiting=s.bag.guest
 if waiting!=s.bag.guest:waiting=0;return
 s.g.fight.packet(18,2,s.phase,s.bag.data[SLOT].seq,s.data.paid.get(waiting,0))

func filter_frame(g,k,y,z,a,b):
 var s=g.story
 if k==18 and y in [2.,3.]:
  if not s.data or a<1 or a>9998:return true
  if g.phone and y==2 and int(z) in range(9):
   var token=[s.bag.host,int(a)]
   if token!=received:
    received=token
    if s.data.tx:s.settle(s.data.host==s.bag.host and s.data.tx==int(b))
    apply_stage(g,int(z))
    g.say("房主已调整进度 · "+LABELS[int(z)])
   g.fight.packet(18,3,0,a,0)
  elif not g.phone and y==3 and waiting and waiting==s.bag.guest and s.bag.data.get(SLOT,{}).get("seq",0)==int(a):
   waiting=0
  return true
 return not g.phone and waiting!=0 and k not in [6,10]

func apply_stage(g,n):
 var s=g.story;var h=g.hunt;var f=g.supplies;var fight=g.fight
 g.talk.cancel();g.talk.seen=false;g.talk.ready=false
 s.work=0;s.worker=0;s.payer=0;s.began=0.;s.ticket=0;s.awaiting=false;s.choosing=false
 s.spoken=-1;s.speech_time=-20.;s.phase=n;s.age=0.;s.refresh=0.;s.next_hint=0.
 s.site=1 if g.phone else s.data.site;s.spin=0 if g.phone else s.data.spin
 s.prize=not g.phone and (s.data.due.has(0) or s.data.extra==-1)
 s.extra=not g.phone and s.data.extra!=0;s.recovery=not g.phone and s.data.fallback
 s.preview=1;s.facing=0;s.idle=0.;s.reset_due=n==s.BATTLE;s.other_has=false;s.started=true
 s.actor_place();s.props.stamp=-1.;s.props.sizzle.stop()
 s.bag.data.totals[12]=int(n in [s.BUILD,s.FIRE])
 h.pending.clear();h.depart();h.result=0;h.hold_until=0.;h.progress=[0.,0.];h.doing=["",""]
 h.last_hold=false;h.seen_peer=false;h.last_status=-1;h.broken=0;h.voice.stop()
 if not g.phone:h.generation=h.generation%9000+1
 f.jobs=[-1,-1];f.held=false;f.touch=-1;f.lease=0.;f.recording=-1;f.wait_until=0.
 f.taken=[{},{}];f.remaining=[0,0];f.flash_end=0.
 fight.hp=0 if s.cleared() else fight.MAX_HP
 fight.pos=fight.HOME;fight.rest=0.;fight.wind=0.;fight.guard=false;fight.combo=0;fight.focus=-1
 fight.leg=0;fight.pace=0.;fight.face=0.;fight.recovery_length=0.;fight.velocity=Vector2.ZERO
 fight.sample_time=-1.;fight.shots.clear();fight.ready=[{},{}];fight.downs=[0.,0.];fight.immune=[0.,0.]
 fight.health=[f.cap(0),f.cap(1)];fight.next_sync=0.;fight.display();fight.show_team()
 g.crab.hide();g.crab.warning.hide();g.crab.spawn_age=0.;g.crab.rotation.z=0.
 g.flow.reset();g.their_move="";g.spawn();g.clear_range();g.impacts.clear()
 for bolt in g.bolts:
  bolt[0].queue_free()
  for node in bolt[5]:node.queue_free()
  if bolt[6]:bolt[6].queue_free()
 g.bolts.clear();g.cool={"shot":0.,"nova":0.,"dash":0.};g.hurt=0.;g.recoil=0.;g.wave=0.
 g.ui.atlas=false;g.ui.fire_id=-1;g.ui.close_time=-1.;g.garden.wild.mill.choosing=false;g.hold=false
 if g.menu:g.menu_toggle()
 g.release_attack=true;g.last_motion.clear();g.send_time=0.

