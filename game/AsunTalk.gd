extends RefCounted
# One local conversation per screen. Gameplay and the peer's camera continue normally.
var g
var actor
var active=false
var closing=false
var include_player=false
var framing=Vector3.ZERO
var seen=false
var progress=0.
var age=0.
var reply=-1
var selected=0
var lines=[]
var choices=[]
var targets=[]
var exit_box=Rect2()
var ready=false
var next_start=0.
var skip=false
const SPEED=19.
var FOCUS=Vector3(-.77,1.245,-2.82)
const AIM=Vector3(0,.83,0)
const FIRST=["嘘，帮我听听。","咚、咚……第三声打哪儿来的？"]
const AGAIN=["今天安静多了。","你再听听？"]
const DIRECTIONS=["过朱桥，绕到神社背后。","石阶尽头的工坊里有升降厢。"]

func setup(game):
 g=game;actor=preload("Asun.gd").new()
 g.add_child(actor);actor.setup(g)

# The roaming beast exists even when both players are peacefully exploring.
func in_combat():
 return g.hunt.combat and g.hunt.near(int(g.phone))

func available():
 return not (g.paused or g.menu or g.joining or g.life<=0 or g.hurt>0. or in_combat() or g.hunt.context(int(g.phone))!="")

func check_range():
 var delta=actor.position-g.body.position
 if delta.length_squared()>3.24 or absf(delta.y)>.65 or not available():return false
 if g.air>0. or g.dash>0. or g.action!="" or g.clock<next_start:return false
 delta.y=0.
 if delta.normalized().dot(Vector3.FORWARD.rotated(Vector3.UP,g.yaw))<.5:return false
 var aim=actor.position+Vector3.UP*.86
 var ray=PhysicsRayQueryParameters3D.create(g.body.position+Vector3.UP*.91,aim,1)
 return g.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func release_controls():
 g.ui.reset_move();g.ui.look_id=-1;g.ui.fire_id=-1
 g.hunt.held=false;g.hunt.touch=-1;g.hold=false;g.flush_input()
 g.release_attack=true;g.ui.pad.clear()

func begin():
 if active or not ready or not available() or g.story.work or g.supplies.jobs[int(g.phone)]>=0:return false
 # Keep an unobstructed third-person two-shot when the player stands to one side.
 FOCUS=Vector3(.48,1.245,2.82) if g.story.phase<g.story.BUILD else (Vector3(-2.68,1.36,-.2) if g.story.phase<g.story.DINNER else Vector3(-.77,1.245,-2.82))
 var offset=g.body.position-actor.position
 var relative=Vector2(offset.x,offset.z)
 var axis=Vector2(FOCUS.x,FOCUS.z)
 var depth=axis.length()-relative.dot(axis.normalized())
 var side=absf(relative.cross(axis.normalized()))
 include_player=not g.first_person and depth>1.95 and side>maxf(1.09,.38*depth)
 framing=offset.slide(Vector3(axis.x,0.,axis.y).normalized())*.156 if include_player else Vector3.ZERO
 framing.y=0.
 active=true;closing=false;progress=0.;ready=false
 selected=0;reply=-1;age=0.;skip=false
 choices=["又响了。" if seen else "你尾巴上。","我想去高地。","回头见。" if seen else "你慢慢听。"]
 lines=AGAIN if seen else FIRST
 g.story.dialogue(self)
 targets.clear();exit_box=Rect2()
 release_controls();actor.stop_beats()
 if g.can_control_mouse():Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 return true

func finish():
 active=false;closing=false;progress=0.;ready=false;next_start=g.clock+.32
 actor.stop_beats();reply=-1;age=2.;targets.clear()
 release_controls();g.pal.visible=true
 if g.can_control_mouse() and not g.menu and not g.joining:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func cancel():
 if active:finish()

func leave():
 closing=true;actor.stop_beats()

func length_chars():
 return lines[0].length()+lines[1].length()

func complete():
 return skip or age*SPEED>=length_chars()

func choose(idx):
 if closing or progress<1. or age<.17:return
 if not complete():skip=true;return
 if reply>=0:
  if g.story.second_line(self):return
  if reply==0 and g.story.spoken<0:seen=true
  leave();return
 if idx<0 or idx>2:return
 reply=idx;age=0.;skip=false;targets.clear()
 actor.stop_beats()
 if g.story.reply(self,idx):return
 match reply:
  0:
   lines=["……这回咱俩","都当没听见。"] if seen else ["……我还给这水车","换了三回轴。"]
   actor.reset_beats(true)
  1:lines=DIRECTIONS
  2:lines=["成，回头见。",""] if seen else ["成。","等它再转一圈。"]

func input(e):
 if closing:return
 if e is InputEventKey and e.pressed and not e.echo:
  match e.keycode:
   KEY_ESCAPE:leave()
   KEY_UP,KEY_LEFT,KEY_W,KEY_A:selected=posmod(selected-1,3)
   KEY_DOWN,KEY_RIGHT,KEY_S,KEY_D:selected=(selected+1)%3
   KEY_1,KEY_2,KEY_3:choose(e.keycode-KEY_1)
   KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_E:choose(selected)
 elif e is InputEventMouseMotion and not g.phone:
  for i in targets.size():
   if targets[i].has_point(e.position):selected=i
 elif (e is InputEventScreenTouch and e.pressed and not e.canceled) or (e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT and not g.phone):
  if exit_box.has_point(e.position):leave();return
  if not complete() or reply>=0:choose(selected);return
  for i in targets.size():
   if targets[i].has_point(e.position):choose(i);return

func step(dt):
 if not active:
  ready=check_range()
  actor.update_pose(dt,0.,-1,2.,false)
  return
 if not available() or g.body.position.distance_to(actor.position)>2.5:
  finish();return
 var previous=progress
 progress=move_toward(progress,0. if closing else 1.,dt/(.40 if closing else .61))
 if closing and progress==0.:
  finish();return
 if progress==1.:
  if previous<1. and g.story.spoken<0:actor.reset_beats(false)
  age+=dt
  if reply==0 and complete() and g.story.spoken<0:seen=true
 var weight=smoothstep(0.,1.,progress)
 actor.update_pose(dt,weight,reply,age,progress==1. and not complete())
 var delta=actor.position-g.body.position
 g.own.rotation.y=lerp_angle(g.own.rotation.y,atan2(delta.x,delta.z),minf(1.,dt*10.))

# Applied after the usual chase/first person camera so yaw, pitch and zoom stay intact.
func frame_camera():
 if not active:return
 var c=g.cam
 var t=smoothstep(0.,1.,progress)
 var center=actor.position+AIM
 var offset=c.position-center
 var end=FOCUS-AIM
 var start_yaw=atan2(offset.x,offset.z)
 var end_yaw=atan2(end.x,end.z)
 var around=lerp_angle(start_yaw,end_yaw,t)
 var range_xz=lerpf(Vector2(offset.x,offset.z).length(),Vector2(end.x,end.z).length(),t)
 var dest=center+Vector3(sin(around)*range_xz,lerpf(offset.y,end.y,t)+sin(t*PI)*.16,cos(around)*range_xz)
 if t>0. and t<1.:
  var hit=g.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(center,dest,5))
  if hit:dest=hit.position+(center-hit.position).normalized()*.11
 var look=Basis.looking_at(center+framing*t-dest,Vector3.UP)
 c.position=dest;c.basis=c.basis.slerp(look,smoothstep(0.,.66,t)).orthonormalized()
 c.fov=lerpf(c.fov,44.,t)
 g.own.visible=g.own.visible and (include_player or t<.18)
 g.pal.visible=t<.18
 g.hand_blade.hide();g.sleeve.hide()
 for idx in g.near_range:g.near_range[idx].hide()

func prompt(ui):
 var p=Vector2(ui.size.x*.5,ui.size.y*.72)
 ui.stroke(p.x-78,p.y+8,151,49,Color("0d1b1ce6"))
 if g.phone:
  ui.draw_circle(p+Vector2(-39,32),13.,ui.cream)
  for j in [-1,0,1]:ui.draw_circle(p+Vector2(-39+j*6,32),1.8,ui.dark)
 else:
  ui.draw_arc(p+Vector2(-39,32),14.,0.,TAU,32,ui.gold,1.5,true)
  ui.script("E",p.x-53,p.y+38,17,ui.gold,28,false)
 ui.script("交谈",p.x-16,p.y+40,24,ui.PAPER,68)
 ui.pad.push_front([Rect2(p.x-83,p.y,166,66),"asun"])

func cloud(ui,c,col,extra):
 ui.rect(Rect2(c-Vector2(194+extra,48+extra),Vector2(388+extra*2,96+extra*2)),col,46)
 for x in [-1,1]:
  for b in [Vector3(176,0,45),Vector3(136,-16,44),Vector3(83,-18,51),Vector3(123,15,43),Vector3(59,21,43)]:
   ui.draw_circle(c+Vector2(x*b.x,b.y),b.z+extra,col,true,-1,true)
 ui.draw_circle(c+Vector2(0,-10),66+extra,col,true,-1,true)

func draw(ui):
 if progress<.76 or closing:return
 var w=ui.size.x;var h=ui.size.y
 var s=minf(w/1100.,h/720.)
 var anchor=g.cam.unproject_position(actor.position+Vector3.UP*1.23)
 var c=Vector2(clampf(anchor.x,244*s,w-244*s),maxf(99*s,anchor.y-106*s))
 var fade=smoothstep(.76,1.,progress)
 ui.draw_set_transform(c+Vector2.DOWN*10.*(1.-fade),0.,Vector2.ONE*s*(.74+.26*fade))
 var edge=Color("794e34")
 var paper=Color("fff4d9")
 var ink=Color("382c26")
 cloud(ui,Vector2(1,5),Color("28180850"),4.)
 cloud(ui,Vector2.ZERO,edge,2.4)
 cloud(ui,Vector2.ZERO,paper,0.)
 for b in [Vector3(12,73,10),Vector3(0,91,5)]:
  var p=Vector2(b.x,b.y)
  ui.draw_circle(p,b.z+1.65,edge,true,-1,true)
  ui.draw_circle(p,b.z,paper,true,-1,true)
 ui.rect(Rect2(-168,-74,96,36),Color("315047"),18,Color("e2b96b"))
 ui.draw_string(ui.brush_font,Vector2(-163,-48),"阿榫",HORIZONTAL_ALIGNMENT_CENTER,86,24,ui.cream)
 var count=length_chars() if skip else int(age*SPEED)
 for j in 2:
  var y=10. if lines[1]=="" else -2.+j*35.
  var start=-ui.font.get_string_size(lines[j],HORIZONTAL_ALIGNMENT_LEFT,-1,25).x*.5
  ui.draw_string(ui.font,Vector2(start,y),lines[j].left(maxi(0,count)),HORIZONTAL_ALIGNMENT_LEFT,-1,25,ink)
  count-=lines[j].length()
 ui.draw_set_transform(Vector2.ZERO,0.)
 exit_box=Rect2(w-98*s,18*s,76*s,76*s)
 var x=exit_box.get_center()
 ui.mark(x,26*s,Color("122220cb"),Color("fff4d9b9"))
 for j in [-1,1]:ui.draw_line(x-Vector2(9,9*j)*s,x+Vector2(9,9*j)*s,ui.cream,2.5*s,true)
 targets.clear()
 if not complete():return
 var total=3 if reply<0 else 1
 for i in total:
  var center=Vector2(w*.5+(i-(total-1)*.5)*255.*s,h-56.*s)
  var box=Rect2(center-Vector2(119,32)*s,Vector2(238,64)*s)
  targets.append(box)
  var hot=not g.phone and (i==selected or total==1)
  ui.draw_set_transform(center,0.,Vector2.ONE*s)
  ui.rect(Rect2(-119,-29,238,60),Color("130e0c80"),30)
  ui.rect(Rect2(-119,-31,238,60),Color("ffebbc") if hot else Color("172f2cf2"),30,Color("ecc888"))
  var tone=ink if hot else paper
  if not g.phone and total>1:
   ui.draw_arc(Vector2(-88,-1),13.,0.,TAU,36,tone,1.25,true)
   ui.txt(str(i+1),-101,5,17,tone,26)
  var label=choices[i] if total>1 else ("继续" if g.story.speech_time>0. and reply==0 else "再会")
  ui.draw_string(ui.brush_font,Vector2(-100 if g.phone or total==1 else -82,8),label,HORIZONTAL_ALIGNMENT_CENTER,200,25,tone)
  ui.draw_set_transform(Vector2.ZERO,0.)

