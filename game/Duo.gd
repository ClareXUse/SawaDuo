extends Node3D
var garden=preload("res://Garden.gd").new()
var cam=Camera3D.new()
var body=CharacterBody3D.new()
var friend=AnimatableBody3D.new()
var own=preload("res://Fox.gd").new()
var pal=preload("res://Fox.gd").new()
var ui=preload("res://Hud.gd").new()
var phone=OS.has_feature("android") or "--guest" in OS.get_cmdline_user_args()
var joining=phone
var sock=WebSocketPeer.new()
var connected=false
var online=false
var code=""
var status=""
var waiting=false
var wait_start=0.
var retry=0.
var wave=0.
var yaw=1.34
var pitch=.255
var zoom=2.08
var clock=0.
var send_time=0.
var send_budget_time=0.
var last_motion=[]
var heartbeat=0.
var score=0
var fpos=Vector3.ZERO
var frot=0.
var fwave=0.
var have=false
var power_path="user://graphics.cfg"
var battery=false
var backgrounded=false
var app_paused=false
var render_cap=-1

func refresh_power():
 if not phone:return
 var covered=joining or menu or paused
 var asleep=backgrounded or app_paused
 var cap=8 if asleep else (15 if covered else (24 if battery else 30))
 if cap!=render_cap:
  render_cap=cap
  Engine.max_fps=cap
  garden.suspend_fx=covered or asleep

func render_size():
 var pixels=Vector2(get_window().size)
 var budget=960.*540. if battery else 1280.*720.
 get_viewport().scaling_3d_scale=clampf(sqrt(budget/maxf(1.,pixels.x*pixels.y)),.25,1.)

func configure_power():
 garden.power_mode(battery)
 render_size()
 refresh_power()

func toggle_power():
 if not phone:return
 battery=not battery
 var pref=ConfigFile.new()
 pref.set_value("graphics","battery",battery)
 pref.save(power_path)
 configure_power()
 ui.queue_redraw()
var talk=preload("res://AsunTalk.gd").new()
var tide=preload("Tide.gd").new()
var flow=preload("res://BladeFlow.gd").new()
var hunt=preload("res://Hunt.gd").new()
var bamboo=preload("res://Bamboo.gd").new()
var supplies=preload("res://Provisions.gd").new()
var story=supplies.chapter
var bag_open=false
var release_attack=false

func _ready():
 garden.mobile=phone
 add_child(garden)
 add_child(bamboo);bamboo.setup(self)
 add_child(hunt);hunt.setup(self)
 add_child(flow);flow.setup(self)
 add_child(tide);tide.setup(self)
 talk.setup(self)
 if phone:
  var pref=ConfigFile.new()
  if pref.load(power_path)==OK:battery=pref.get_value("graphics","battery",false)
  get_viewport().size_changed.connect(render_size)
  configure_power()
 add_child(cam);cam.current=true;cam.near=.055;cam.far=140;cam.fov=68
 for a in [body,friend]:
  add_child(a);a.collision_layer=2;a.collision_mask=11
  var col=CollisionShape3D.new();var capsule=CapsuleShape3D.new()
  capsule.height=1.36;capsule.radius=.318;col.shape=capsule;col.position.y=.71;a.add_child(col)
 friend.sync_to_physics=false
 body.motion_mode=CharacterBody3D.MOTION_MODE_FLOATING
 body.add_child(own);own.build(int(phone));friend.add_child(pal);pal.build(1-int(phone));reset_peer()
 var layer=CanvasLayer.new();add_child(layer);ui.g=self;layer.add_child(ui)
 make_post()
 spawn()
 start_play()
 gearbag.setup(self);ui.equip.setup(ui)
 add_child(supplies);supplies.setup(self)
 add_child(story);story.setup(self)
 if not phone and not handoff:
  if not OS.has_feature("editor"):
   var base=OS.get_executable_path().get_base_dir().get_base_dir()
   var path=OS.get_environment("LOCALAPPDATA")+"/Programs/Python/Python311/pythonw.exe"
   OS.create_process(path,[base+"/private/host.pyw",str(OS.get_process_id())])
  status="正在开房";retry=.5

func height_at(x,z):
 if z>=28.:return garden.wild.floor_at(x,z)
 if z>10.0:
  var ground=lerpf(.237,.04,clampf((z-10.6)/2.4,0.,1.))
  if absf(x-1)<1.1 and absf(z-16.8)<2.6:
   ground+=.34*cos((z-16.8)*PI/5.2)
  return ground
 if x>=7.44:return .237
 if x>=4.76:return .108
 return lerp(-.72,.108,clamp((x-3.12)/1.64,0.,1.))

func spawn():
 tide.cancel()
 story.interrupt()
 supplies.stop()
 ui.reset_move()
 sprinting=false
 dodge_left=0.
 clear_combo()
 knockback=Vector3.ZERO;air=0.;vspeed=0.;dash=0.
 body.position=Vector3(5.63,.108,-.45 if phone else .78)
 yaw=1.97 if phone else 1.19;pitch=.205;zoom=2.36;own.rotation.y=yaw+PI
# Keep position frames below the room's event range (x >= 12).

func wire_pos(p):
 return Vector3(9.+p.x*.026,p.y*.2 if p.y>=0. else p.y*.4,p.z*.1 if p.z<=92. else 9.2+(p.z-92.)*.028)

func world_pos(p):
 return Vector3((p.x-9.)/.026,p.y*5. if p.y>=0. else p.y*2.5,p.z*10. if p.z<=9.2 else 92.+(p.z-9.2)/.028)

func zone():
 var p=body.position
 var travel=garden.wild.mill.routes
 var local=p-garden.wild.mill.position
 if travel.ride>=0:return "运料索"
 if travel.platform(local):return "滑索台" if local.y>7 else "轮机台"
 if travel.on_ramp(local):return "竹林折桥"
 if local.x< -100:return "回水坞"
 if local.x< -47:return "中继台"
 if local.z>24:return "绞盘房"
 if p.z>104.75 and p.z<118.21:return garden.wild.mill.level_name(p)
 if p.z>=27.7:return garden.wild.region(p.x,p.z)
 if p.distance_to(POST)<3.6:return "演武场"
 if p.z>9.95:
  if p.z<13.1:return "灯廊"
  if p.z>20.6 and p.x<3.8:return "听雨亭"
  if p.z>23 and p.x>6:return "枫庭茶屋"
  if p.x<4.7:return "月见池"
  return "枫庭"
 if body.position.x<4.8:return "露天汤池"
 if body.position.x<9.3:return "木廊"
 if body.position.z>3.3:return "茶室"
 if body.position.z< -3.3:return "冲洗间"
 return "更衣室"

func limit_pitch(value:float)->float:
 if phone:return clampf(value,-1.35 if first_person else -.08,1.35 if first_person else .78)
 if first_person:return clampf(value,deg_to_rad(-88.),deg_to_rad(88.))
 return clampf(value,deg_to_rad(-75.),deg_to_rad(82.))

func turn(d):
 yaw=wrapf(yaw-d.x,-PI,PI);pitch=limit_pitch(pitch+d.y)
var device_path="user://sawa_device.key"
var badge=""
var sent_device=false
var reconnect_delay=2.

func device_key():
 if FileAccess.file_exists(device_path):
  var saved=FileAccess.get_file_as_string(device_path)
  if saved.length()==64 and saved.is_valid_hex_number(false):return saved
 var value=Crypto.new().generate_random_bytes(32).hex_encode()
 var f=FileAccess.open(device_path,FileAccess.WRITE)
 if not f or value.length()!=64:return ""
 f.store_string(value);f.close()
 return value if FileAccess.get_file_as_string(device_path)==value else ""

func retry_join():
 if phone and joining and not waiting:
  reconnect_delay=2.
  retry=0.

func stop_join(reason):
 sock.close()
 waiting=false;joining=true;connected=false;badge=""
 retry=INF;status=reason

func reset_peer(guest_left=false):
 garden.wild.mill.disconnect_peer(phone)
 tide.reset_peer()
 if guest_left:flow.reset_guest()
 else:flow.reset()
 their_move=""
 supplies.reset();story.disconnect_peer()
 hunt.seen_peer=false;hunt.hold_until=0.;hunt.last_hold=false
 if phone and hunt.active:hunt.depart()
 bamboo.reset()
 last_motion.clear()
 online=false;have=false;friend.visible=false;friend.position=Vector3(0,-30,0)

func connect_now():
 sent_device=false;badge=""
 sock=WebSocketPeer.new()
 var url="wss://sawa.seniorghser.cc/duo" if phone else "ws://127.0.0.1:19744/duo"
 waiting=true;status="连接中…";wait_start=clock
 if sock.connect_to_url(url)!=OK:lost()

func lost():
 gearbag.disconnected()
 talk.cancel()
 wait_peer=false;direct_offer=false;applying=false;sync_required=false
 fetching=0;clear_combo()
 if boot:boot.abort_download()
 paused=false;menu=false;voted=false;other_vote=false;stats=[]
 clear_range()
 fight=preload("res://PoolFight.gd").new()
 for m in mobs:m[0].visible=false
 connected=false;waiting=false;reset_peer()
 if phone:
  joining=true;badge="";status="暂未连上庭院，正在重试…"
  ui.reset_move();ui.look_id=-1
  retry=clock+reconnect_delay
  reconnect_delay=minf(15.,reconnect_delay*2.)
 else:status="等待本机服务";retry=clock+2.

func send(data):
 if fetching and data[0] in ["prepared","failed"] and data[1]==fetching:
  finish_fetch(data);return
 if connected and sock.get_ready_state()==WebSocketPeer.STATE_OPEN:
  sock.send_text(JSON.stringify(data))
  # Track bursts against a 40/s target, reserving space for hit and team events.
  send_budget_time=maxf(clock,send_budget_time)+.025

# Input events may arrive just after the physics poll. Flush their edges
# now so a first-frame guard or cut does not wait another phone tick.
func flush_edge():
 if connected and sock.has_method("poll") and sock.get_ready_state()==WebSocketPeer.STATE_OPEN:sock.poll()

func net():
 if not waiting and not connected:
  if clock>=retry and (not phone or (joining and not app_paused)):connect_now()
  return
 sock.poll()
 if waiting and clock-wait_start>(56. if badge!="" else 15.):sock.close();lost();return
 if sock.get_ready_state()==WebSocketPeer.STATE_CLOSED and not sock.get_available_packet_count():lost();return
 if phone and waiting and not sent_device and sock.get_ready_state()==WebSocketPeer.STATE_OPEN:
  var key=device_key()
  if key=="":stop_join("设备信息保存失败，请检查存储空间");return
  sock.send_text(JSON.stringify(["device",key,nickname]))
  sent_device=true;status="正在加入庭院…"
 while sock.get_available_packet_count():
  var msg=JSON.parse_string(sock.get_packet().get_string_from_utf8())
  if not msg is Array:continue
  match msg[0]:
   "pairing":
    badge=msg[1];wait_start=clock;status="请在电脑上核对标记并允许加入"
   "remember":
    sock.send_text("ready");status="正在记住这台手机…"
   "denied":
    stop_join("电脑未允许加入，或确认已超时");return
   "later":
    stop_join("稍后再试，电脑正在处理申请");return
   "offline":
    lost();status="等待电脑开房…";return
   "busy":
    if phone:stop_join("庭院已有两人，请稍后重试")
    else:lost();status="房间已满"
    return
   "wrong":
    stop_join("请先退出并重新打开电脑端游戏");return
   "hello":
    connected=true;waiting=false;joining=false;status="等待伙伴"
    badge="";reconnect_delay=2.
    send(["version",boot.rev if boot else 200]);send(["nick",nickname])
   "online":
    if not msg[1]:reset_peer(not phone);status="等待伙伴"
    else:
     online=true;garden.wild.mill.next_sync=0.
   "p":
    if roundi(msg[1]*10.) in [131,132]:
     if not paused:garden.wild.mill.receive(self,msg)
     continue
    if msg[1]>=11.99:
     if fight.started and not paused:fight.read_frame(msg)
     continue
    fpos=world_pos(Vector3(msg[1],msg[2],msg[3]));frot=msg[4];read_motion(msg[5])
    if not have:friend.position=fpos;have=true;friend.visible=true
   _:handle(msg)
 if clock>=send_time and not paused:
  send_pose()
  # Remote sword poses advance locally between samples. Leave room for
  # actual hits, meter and team frames under the room's message limit.
  var interval=.05
  if gear==1 and (action!="" or priming()):
   var load_time=send_budget_time-clock
   if load_time>.24:interval=.25
   elif load_time>.055:interval=.10
  send_time=clock+interval
func send_pose():
 var p=wire_pos(body.position)
 var motion=["p",snappedf(p.x,.00001),snappedf(p.y,.0001),snappedf(p.z,.0001),snappedf(own.rotation.y,.001),motion_code()]
 if motion!=last_motion or clock>=heartbeat:
  send(motion)
  last_motion=motion
  heartbeat=clock+.25

const SPRINT_FACTOR=1.6
var sprinting=false
var run_blend=0.
var dodge_left=0.

func move_input():
 if talk.active or story.choosing or garden.wild.mill.choosing or garden.wild.mill.routes.ride>=0:return Vector2.ZERO
 if joining or menu or paused or life<=0:return Vector2.ZERO
 var keys=Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
 return (ui.stick+keys).limit_length()

func _physics_process(dt):
 if phone:refresh_power()
 elif gear==1 and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
  flow.lost_release()
 clock+=dt;net();check_transfer();tick(dt);wave=max(0.,wave-dt)
 var mill=garden.wild.mill
 mill.advance(self,dt)
 talk.step(dt);story.actor_animation()
 if have:
  var old_friend=friend.position
  if fpos.z>=mill.position.z+mill.HIGH and absf(fpos.y-old_friend.y)>2.:
   friend.position=fpos
  else:friend.position=friend.position.lerp(fpos,1.-exp(-dt*15.))
  pal.rotation.y=lerp_angle(pal.rotation.y,frot,1.-exp(-dt*18.))
  if absf(fpos.x-mill.position.x)<2. and mill.carriage(fpos.z-mill.position.z) and mill.carriage(friend.position.z-mill.position.z):
   friend.position.y=mill.position.y+mill.lift_y
  var ground=mill.player_floor(friend.position) if friend.position.z>92. else height_at(friend.position.x,friend.position.z)
  pal.move_pose(friend.position-old_friend,friend.position.y-ground,fwave>.01,clock,dt)
  if their_move!="" and not paused:
   their_age+=dt
   if their_age>FORMS[their_move][2]:their_move=""
  pal.arm.rotation.x=0.;pal.arm.rotation.y=0.
  for j in 3:tools[1][j].visible=j==int(fight.weapons[1-int(phone)])
  sword_pose(pal,1,their_move,their_age,guest_guard)
  supplies.pose(1,pal);story.pose(1,pal);mill.routes.pose(pal,1)
 var v=move_input()
 sprinting=not flow.charging and not tide.walking() and v.length()>.3 and dash<=0. and action=="" and (ui.touch_sprint if phone else Input.is_key_pressed(KEY_SHIFT))
 run_blend=move_toward(run_blend,float(sprinting),dt*6.)
 var dir=Vector3(v.x,0,v.y).rotated(Vector3.UP,yaw)
 var speed=1.83 if body.position.x<4.7 and body.position.z<10. else 3.05
 if sprinting:speed*=SPRINT_FACTOR
 speed*=tide.speed()*supplies.slow()*(.40 if flow.charging else 1.)
 body.velocity=dash_dir*11.0 if dash>0 and not paused and life>0 else dir*speed
 if v.length()>.08 and recoil<=0:own.rotation.y=lerp_angle(own.rotation.y,atan2(dir.x,dir.z),min(1.,dt*15.))
 if not paused and not menu and action!="" and dash<=0:
  body.velocity=dir*speed*(0. if flow.tier else .47)+Vector3.FORWARD.rotated(Vector3.UP,attack_dir)*step_push
 if not paused and life>0:
  body.velocity+=knockback
  knockback=knockback.move_toward(Vector3.ZERO,30.*dt)
 else:knockback=Vector3.ZERO
 var old_pos=body.position
 body.move_and_slide()
 var p=body.position
 if hunt.active:p=hunt.separate(p)
 if absf(p.z-talk.actor.position.z)<.58 and air<.8:
  var diff=p-talk.actor.position;diff.y=0.
  if diff.length_squared()<.58*.58:
   var away=diff.normalized() if not diff.is_zero_approx() else Vector3.FORWARD
   p+=away*(.58-diff.length())
 if old_pos.x>=-32.:p.x=clampf(p.x,-32.,44.) if p.z>=28. else clampf(p.x,-4.,14.16)
 p.z=maxf(p.z,-9.55)
 if p.z>78. or old_pos.z>78. or mill.routes.ride>=0:p=mill.routes.move(p,old_pos)
 if not paused:
  vspeed-=16.*dt;air=maxf(0.,air+vspeed*dt)
  if air<=0:vspeed=0.
 p.y=(mill.player_floor(p) if p.z>92. else height_at(p.x,p.z))+air
 if mill.routes.ride>=0:p=mill.routes.position_on_rail()
 elif mill.routes.on_ramp(p-mill.position):p.y=mill.player_floor(p)+air
 body.position=p
 own.move_pose(p-old_pos,air,wave>0.,clock,dt)
 own.arm.rotation.x=-recoil*4.
 own.arm.rotation.y=0.;own.rotation.z=0.;own.rotation.x=0.
 if tide.active():own.rotation.y=yaw+PI
 if action!="":own.rotation.y=attack_dir+PI
 if action=="" and priming() and not paused and not menu:
  own.rotation.y=yaw+PI
  sword_pose(own,0,prime_form(),prime_age(),prior_guard if flow.charging else GUARD)
 else:sword_pose(own,0,action,age,prior_guard)
 flow.fx.render()
 supplies.pose(0,own);story.pose(0,own);mill.routes.pose(own,0)
 sleeve.visible=hand_blade.visible
 if sleeve.visible:
  # Keep the first-person weapon in front of close doors, at its usual angular size.
  var depth=.27 if p.z>100. and p.z<118.21 else 1.
  hand_blade.scale=Vector3.ONE*(.68*depth)
  hand_blade.position*=depth
  var cuff=Vector3(.32,-.42,-.175)*depth
  var offset=hand_blade.position-cuff
  sleeve.position=cuff+offset*.47
  sleeve.basis=Basis(Quaternion(Vector3.UP,offset.normalized()))*Basis.from_scale(Vector3(.143*depth,offset.length()+.012*depth,.136*depth))
 if first_person:
  cam.position=p+Vector3.UP*1.02
  own.visible=false
 else:
  var target=p+Vector3.UP*(1.19-air*.36)
  var shoulder=Vector3.RIGHT.rotated(Vector3.UP,yaw)*.56
  var cast_side=PhysicsRayQueryParameters3D.create(target,target+shoulder*1.3,5)
  if not get_world_3d().direct_space_state.intersect_ray(cast_side):target+=shoulder
  var rot=Vector3(0,sin(pitch),cos(pitch)).rotated(Vector3.UP,yaw)
  # Retract along the sight line when looking up, without changing scroll zoom.
  var reach=zoom
  if not phone and rot.y<-.001:
   reach=minf(zoom,maxf(.1,(target.y-p.y+air-.24)/-rot.y))
  var offset=target+rot*reach
  var ray=PhysicsRayQueryParameters3D.create(target,offset,5)
  var hit=get_world_3d().direct_space_state.intersect_ray(ray)
  if hit:offset=hit.position-rot*.18
  if not phone and pitch<0. and p.z<=92.:
   offset.y=maxf(offset.y,height_at(offset.x,offset.z)+.24)
  if offset.z>28. and p.z<=92.:offset.y=maxf(offset.y,garden.wild.floor_at(offset.x,offset.z)+.32)
  if p.z>92.:offset=mill.inside_camera(offset,p)
  if hunt.active:offset=hunt.camera_limit(target,offset)
  cam.position=offset
  own.visible=offset.distance_to(p+Vector3.UP*1.1)>1.054 if p.z>92. else offset.distance_to(target)>.72
 cam.rotation=Vector3(-pitch,yaw,0)
 kick_age+=dt
 var kick=punch*pow(maxf(0.,1.-kick_age/.17),2.)*(.55 if first_person else 1.)
 var tremor=hunt.impact_fx.camera(kick)
 cam.h_offset=kick*.24*sin(kick_age*65.)+tremor.x
 cam.v_offset=kick*.19*cos(kick_age*53.)+tremor.y
 cam.fov=68.+kick*10.+run_blend*3.
 talk.frame_camera()
 tide.draw()
 ui.queue_redraw()

func _notification(what):
 if is_node_ready() and what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:talk.cancel();tide.cancel()
 if phone and is_node_ready():
  match what:
   NOTIFICATION_APPLICATION_FOCUS_OUT:backgrounded=true
   NOTIFICATION_APPLICATION_FOCUS_IN:backgrounded=false
   NOTIFICATION_APPLICATION_PAUSED:app_paused=true
   NOTIFICATION_APPLICATION_RESUMED:app_paused=false
  if what in [NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_RESUMED]:refresh_power()
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
  if is_inside_tree() and not phone and not menu and not joining:menu_toggle()
  ui.reset_move();ui.look_id=-1;ui.dragging=false

var boot
var nickname="赤狐"
var partner="伙伴"
var handoff={}
var menu=false
var paused=false
var sync_required=false
var voted=false
var other_vote=false
var newest=223
var goal=223
var tip=""
var sense=1.
var gear=0
var gearbag=preload("GearBag.gd").new()
var life=100
var xp=0
var kills=0
var level=1
var partner_life=100
var air=0.
var vspeed=0.
var dash=0.
var dash_dir=Vector3.ZERO
var cool={"shot":0.,"nova":0.,"dash":0.}
var fight=preload("res://PoolFight.gd").new()
var crab=preload("res://Crab.gd").new()
var knockback=Vector3.ZERO
var mobs=[]
var stats=[]
var tools=[]
var hurt=0.
var recoil=0.
var toast=""
var notice=0.
var first_sync=true
var shot_target=-1
const WEAPONS=["灵弹杖","竹刃","长弓"]
const PATCH_TITLE="双人庭院"
var first_person=false
var camera_path="user://camera.cfg"

func set_view(first):
 if paused or joining:return
 first_person=first
 pitch=limit_pitch(pitch)
 var cfg=ConfigFile.new()
 cfg.set_value("view","first",first)
 if cfg.save(camera_path)!=OK:push_warning("Camera preference not saved")
 if not menu:say("第一人称" if first else "第三人称")
 ui.queue_redraw()

func start_play():
 var cfg=ConfigFile.new()
 if cfg.load(camera_path)==OK:first_person=cfg.get_value("view","first",false)
 get_tree().auto_accept_quit=false
 add_child(crab);crab.build(garden);crab.hide()
 mobs.append([crab,crab.shell,crab.warning])
 for avatar in [own,pal]:
  var list=[]
  for k in 3:
   var item=Node3D.new();avatar.arm.add_child(item);item.position=Vector3(.04,-.23,.11)
   if k==0:fit_staff(item)
   elif k==1:
    garden.box(Vector3(0,0,.642),Vector3(.073,.105,1.12),garden.material("d4a859","",.22),item)
    garden.box(Vector3(0,.052,.665),Vector3(.076,.019,1.09),garden.material("fff0c4","",.75),item)
    garden.box(Vector3(0,0,-.056),Vector3(.08,.078,.27),garden.material("513126"),item)
    for i in 3:garden.box(Vector3(0,0,.26+.36*i),Vector3(.084,.117,.024),garden.material("905727"),item)
    garden.box(Vector3(0,0,.10),Vector3(.11,.26,.048),garden.material("c28736"),item)
   else:fit_bow(item)
   item.visible=k==0;list.append(item)
  tools.append(list)
 build_ribbons()
 build_range_views()
 hand_blade=tools[0][1].duplicate()
 cam.add_child(hand_blade);hand_blade.visible=false;hand_blade.scale=Vector3.ONE*.68
 own.part(Vector3(0.,0.,-.022),Vector3(.168,.154,.18),"f4dfcb",hand_blade)
 sleeve=own.part(Vector3.ZERO,Vector3.ONE,own.robe,cam)
 sleeve.visible=false;sleeve.layers=2;sleeve.cast_shadow=0
 for child in hand_blade.get_children():child.layers=2;child.cast_shadow=0
 if handoff:
  connected=true;joining=false;sock=handoff.socket;online=handoff.online;code=handoff.code
  body.position=handoff.pos;yaw=handoff.yaw;pitch=limit_pitch(handoff.pitch);zoom=handoff.zoom;gear=handoff.gear;life=handoff.life
  air=handoff.jump;vspeed=handoff.v;cool=handoff.cool;xp=handoff.xp;kills=handoff.kills;sense=handoff.sense
  paused=true;status="等待伙伴";send(["version",boot.rev]);send(["nick",nickname]);say("更新完成   "+boot.version())
 if can_control_mouse():Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func say(t):
 notice=2.;toast=t

func can_control_mouse():
 return not phone and DisplayServer.get_name()!="headless" and get_window().has_focus() and get_tree().current_scene!=null

func menu_toggle():
 if joining:return
 talk.cancel()
 menu=!menu;hold=false;flush_input();tide.cancel()
 if not menu:
  show_stats=false;bag_open=false;ui.equip.reset()
  release_attack=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
 ui.reset_move();ui.look_id=-1
 if can_control_mouse():Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if menu else Input.MOUSE_MODE_CAPTURED

func jump_now():
 if garden.wild.mill.routes.ride>=0:return
 if not paused and not menu and life>0 and air<=0.:story.interrupt();supplies.stop();vspeed=5.7

func switch_tool(n):
 if not menu:gearbag.choose(n)

func stop_weapon_input():
 tide.cancel();supplies.stop();clear_combo();range_time[0]=-10.
 hold=false;release_attack=true;ui.fire_id=-1

func attack(spell):
 if gearbag.pending>=0 and spell in ["shot","heavy"]:return
 if garden.wild.mill.routes.ride>=0:return
 story.interrupt()
 if gear==1 and spell in ["shot","heavy"]:
  if spell=="heavy":flow.heavy()
  else:blade("L")
  return
 if spell=="heavy" or not connected or paused or menu or life<=0 or cool[spell]>0:return
 supplies.stop()
 if spell=="dash":
  if not flow.can_dodge():return
  clear_combo()
 elif flow.charging or flow.tier:return
 if spell!="shot":tide.cancel()
 var angles=shot_aim(spell)
 var aim=angles.x
 var elev=angles.y
 if spell=="dash":
  var axis=move_input()
  dash_dir=Vector3(axis.x,0.,axis.y).normalized() if axis.length()>.25 else Vector3.FORWARD
  dash_dir=dash_dir.rotated(Vector3.UP,yaw)
  dash=.18
  dodge_left=fight.DODGE_TIME
 cool[spell]={"shot":[.36,.53,.77][gear],"nova":5.1,"dash":3.1}[spell]
 if spell=="shot":own.rotation.y=aim+PI;recoil=.23
 fight.request(spell,aim,elev)

func shot_aim(spell,charged=false):
 var height=body.position.y+(.525 if charged else .82)
 var aim=yaw
 var elev=pitch
 if spell=="shot" and not phone:
  var best=74.
  for j in stats.size():
   var loc=mobs[j][0].position
   if stats[j][2]<=0 or cam.is_position_behind(loc):continue
   var sep=cam.unproject_position(loc).distance_to(get_viewport().get_visible_rect().size*.5)
   if sep<best:
    var v=loc-body.position
    aim=atan2(-v.x,-v.z);elev=atan2(height,Vector2(v.x,v.z).length());best=sep
 if spell=="shot" and phone:
  var best=1.45
  for k in stats.size():
   var vec=mobs[k][0].position-body.position
   var d=absf(wrapf(atan2(-vec.x,-vec.z)-yaw,-PI,PI))+.042*vec.length()
   if stats[k][2]>0 and d<best:
    aim=atan2(-vec.x,-vec.z);elev=atan2(height,Vector2(vec.x,vec.z).length());best=d
 if hunt.near(int(phone)) and spell=="shot":
  var v=hunt.aim();aim=v.x;elev=v.y
 return Vector2(aim,elev)

func handle(msg):
 var me=int(phone)
 match msg[0]:
  "build":
   var previous=newest
   goal=int(msg[1]);newest=int(msg[2])
   applying=int(msg[4])!=0
   voted=int(msg[3][me])==newest
   other_vote=int(msg[3][1-me])==newest
   direct_offer=msg.size()>7 and bool(msg[7]) and newest>goal
   var mismatch=boot.rev!=goal or (online and int(msg[6][1-me])!=goal)
   wait_peer=boot.rev>goal and newest>goal and (not online or not int(msg[6][1-me]))
   sync_required=boot.rev!=goal and not direct_offer and not wait_peer
   paused=applying or mismatch
   if fetching and fetching!=newest:
    stop_transfer("已有新版，请重新确认 "+target_text())
   elif previous!=newest and newest>goal:
    tip="当前更新目标   "+target_text()
   if (wait_peer or sync_required or (direct_offer and mismatch)) and not menu:menu_toggle()
  "download":
   var v=int(msg[1])
   if v!=newest and not (sync_required and v==goal):
    send(["failed",v]);return
   paused=true
   if boot.prepared==v and (cached_rev==v or boot.rev==v):
    tip="切换版本";send(["prepared",v])
   else:
    fetching=0;tip="正在同步房间版本";boot.download(v)
  "commit":
   boot.call_deferred("commit",int(msg[1]))
  "note":tip=msg[1]
  "cancel":
   fetching=0;boot.abort_download();tip=msg[1];voted=false;other_vote=false;applying=false;paused=boot.rev!=goal;say(tip)
  "scene":
   if not paused:fight.init(self,msg)
  "claw":
   crab.strike(int(msg[1]))
   var center=Vector3(msg[2],-.06,msg[3])
   if crab.swing==2:
    var ring=TorusMesh.new();ring.inner_radius=1.92;ring.outer_radius=2.05;ring.rings=48;ring.ring_segments=5
    var ripple=garden.put(ring,center,garden.material("72eaff","",1.45),self)
    ripple.scale=Vector3.ONE*.12
    var wave_fx=create_tween()
    wave_fx.tween_property(ripple,"scale",Vector3.ONE,.23)
    wave_fx.tween_callback(ripple.queue_free)
   burst(center+Vector3(sin(msg[4]),0,cos(msg[4]))*(1.61 if crab.swing==3 else .93),"85ffe7")
var bolts=[]
var show_stats=false
var impacts=[]
var hold=false

func bag():
 if joining or paused or life<=0 or ui.atlas:return
 if bag_open:
  menu_toggle();return
 if not menu:menu_toggle()
 if action!="" and phase==0:clear_combo()
 bag_open=true;show_stats=false;hold=false;ui.fire_id=-1
 ui.reset_bag();ui.pad.clear();bamboo.sound(3)

func sheet():
 bag_open=false
 if joining or paused:return
 show_stats=not show_stats
 if menu!=show_stats:menu_toggle()

func projectile(d):
 if d[1]>=0:
  launch_range(d);return
 var src=Vector3(d[2][0],d[2][1],d[2][2]);var dst=Vector3(d[3][0],d[3][1],d[3][2])
 var enemy=d[1]<0;var bow=int(d[5])==2
 var hue="ff4d49" if enemy else ("ffe895" if bow else "4cebdc")
 var m=garden.material(hue,"",1.65)
 var a=Node3D.new();add_child(a);a.position=src
 var b=SphereMesh.new();b.radius=.148 if enemy else .082;b.height=b.radius*2;b.radial_segments=9;b.rings=5
 garden.put(b,Vector3.ZERO,m,a)
 if bow:garden.box(Vector3(0,0,.14),Vector3(.035,.035,.65),garden.material("dca55d"),a)
 var tail=[]
 for k in 7:
  var spark=garden.put(b,src,m,self);spark.scale=Vector3.ONE*(.85-.108*k);tail.append(spark)
 var ring
 if enemy:
  var mesh=TorusMesh.new();mesh.inner_radius=.91;mesh.outer_radius=1.02;mesh.rings=36;mesh.ring_segments=5
  ring=garden.put(mesh,Vector3(dst.x,maxf(-.06,height_at(dst.x,dst.z)+.038),dst.z),m,self)
 bolts.append([a,src,dst,float(d[4]),0.,tail,ring,1.02 if enemy else (.46 if bow else .14)])

func trajectory(b,t):
 return b[1].lerp(b[2],t)+Vector3.UP*4.*b[7]*t*(1.-t)

func animate_bolts(dt):
 fly_range(dt)
 for b in bolts.duplicate():
  b[4]+=dt
  var t=clampf(b[4]/b[3],0,1)
  var pos=trajectory(b,t)
  b[0].position=pos
  if t<.997:b[0].look_at(trajectory(b,t+.015))
  for k in 7:b[5][k].position=trajectory(b,maxf(0.,t-(k+1)*.017/b[3]))
  if t>=1.:
   if b[6]:b[6].queue_free()
   for a in b[5]:a.queue_free()
   burst(pos,"fa7251" if b[6] else "ffe6a1")
   b[0].queue_free();bolts.erase(b)
# Seven sparks share one draw and one animation per impact.
var spark_mesh=BoxMesh.new()

func burst(p,hue):
 var batch=MultiMesh.new()
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.mesh=spark_mesh
 batch.instance_count=7
 var sparks=MultiMeshInstance3D.new()
 sparks.multimesh=batch
 sparks.material_override=garden.material(hue,"",1.2)
 sparks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(sparks)
 sparks.position=p
 scatter_sparks(0.,batch)
 var tw=sparks.create_tween()
 tw.tween_method(scatter_sparks.bind(batch),0.,1.,.28)
 tw.tween_callback(sparks.queue_free)

func scatter_sparks(t,batch):
 var size=Basis.IDENTITY.scaled(Vector3(.042,.086,.042)*(1.-.98*t))
 for i in 7:
  var r=Vector3(cos(i*2.),sin(i*4.)+.35,sin(i*2.))
  batch.set_instance_transform(i,Transform3D(size,r*.48*minf(1.,t*.28/.26)))

func hit_enemy(d):
 var m=mobs[int(d[2])]
 if int(d[1])==int(phone):impact(m[0].position,gear==1 and action!="")
 crab.flinch=.16
 if d.size()>4 and int(d[4])==3:pass # Tide owns the contact.
 elif d.size()>4 and int(d[4]) in [0,2]:range_hit(crab.position,int(d[4])==2)
 else:burst(crab.position,"ffbc51")
 impacts.append([m[0].position+Vector3.UP*.45,str(int(d[3])),.78,int(d[1])==int(phone)])

func fx(msg):
 var src=body if int(msg[1])==int(phone) else friend
 if msg[2]=="shot":
  if src!=body:
   var toward=POST-friend.position;toward.y=0.
   if toward.length()<2.65 and toward.dot(Vector3.FORWARD.rotated(Vector3.UP,msg[3]))>.04:
    burst(POST+Vector3.UP,"afedff")
  return
 var o=src.position+Vector3.UP*.65
 var light=garden.material("75fbd6" if src==body else "ffc78b","",1.5)
 var tween=create_tween()
 var me=TorusMesh.new();me.inner_radius=.92;me.outer_radius=1.;me.rings=48;me.ring_segments=5
 var a=garden.put(me,o,light,self);a.scale=Vector3.ONE*.18
 tween.tween_property(a,"scale",Vector3.ONE*(3.65 if msg[2]=="nova" else .8),.32)
 tween.tween_callback(a.queue_free)

func tick(dt):
 gearbag.advance();ui.equip.update()
 if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):release_attack=false
 if (bag_open or show_stats) and (life<=0 or paused or joining or not connected):
  bag_open=false;show_stats=false;menu=paused
  if can_control_mouse() and not joining:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if menu else Input.MOUSE_MODE_CAPTURED
 if paused:
  tide.reset_peer();story.interrupt();supplies.stop();clear_range();ui.reset_move();flush_input();flow.clear_peer();return
 if life<=0:ui.reset_move()
 if garden.wild.mill.choosing or app_paused or backgrounded:flush_input()
 dodge_left=maxf(0.,dodge_left-dt)
 story.step(dt)
 flow.prepare()
 hunt.step(dt)
 fight.step(dt)
 bamboo.step(dt)
 supplies.step()
 flow.advance_peer()
 train_tick(dt)
 animate_bolts(dt)
 for it in impacts.duplicate():
  it[2]-=dt
  if it[2]<=0:impacts.erase(it)
 if garden.wild.mill.routes.ride<0 and not garden.wild.mill.choosing and not talk.active and not story.choosing and (hold or (not release_attack and not phone and not menu and not joining and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))):
  if gear==2:attack("shot")
 for s in cool:cool[s]=maxf(0,cool[s]-dt)
 tide.step()
 hurt=maxf(hurt-dt,0);recoil=maxf(0,recoil-dt);notice=maxf(0,notice-dt);dash=maxf(0,dash-dt)
 if body.position.z>27. and (phone or not have or fpos.z>27.):crab.hide()
 elif not stats.is_empty():
  var row=stats[0]
  var target=fight.render_pos()
  var p=Vector3(target.x,.385,target.y)
  if not crab.visible:crab.position=p
  var prev=crab.position
  crab.visible=row[2]>0 or fight.rest>0.;crab.position=crab.position.lerp(p,minf(1.,dt*16.))
  crab.pose(row,dt,crab.position-prev,clock)
  crab.resting_pose(fight.rest if not row[2] else -1.)

# Download with the existing signed updater, but vote only after local validation.
var fetching=0
var cached_rev=0
var wait_peer=false
var direct_offer=false
var applying=false
var last_bytes=0
var progress_at=0
var retries=0

func target_text():
 return "v0.2."+str(newest-200)

func stop_transfer(reason):
 fetching=0
 boot.abort_download()
 tip=reason
 say(tip)

func begin_transfer():
 last_bytes=0
 progress_at=Time.get_ticks_msec()
 boot.download(fetching)

func check_transfer():
 if not fetching:return
 if not online or not connected or fetching!=newest:
  stop_transfer("更新目标或连接已变化，请重新确认");return
 var now=Time.get_ticks_msec()
 var count=boot.req.get_downloaded_bytes()
 if count>last_bytes:
  last_bytes=count;progress_at=now
 if now-progress_at<16000:return
 boot.abort_download()
 if retries>=1:
  stop_transfer("下载无进展，请检查网络后重试");return
 retries+=1
 begin_transfer()

func request_patch():
 if fetching or applying or wait_peer:return
 if sync_required:
  send(["vote",goal]);return
 if paused and not direct_offer:return
 if newest<=goal:tip="已是最新版本";return
 if not online:tip="请等伙伴加入再更新";return
 if cached_rev==newest and boot.prepared==newest:
  send(["vote",newest]);return
 retries=0;fetching=newest;tip="正在准备 "+target_text()
 begin_transfer()

func patch_status():
 if not fetching:return ""
 var size=boot.req.get_body_size()
 var amount=boot.req.get_downloaded_bytes()
 var progress=str(clampi(roundi(100.*amount/size),0,100))+"%" if size>0 else str(maxi(0,amount)/1024)+" KB"
 return ("重试 " if retries else "下载 ")+target_text()+"   "+progress

func finish_fetch(data):
 var v=fetching;fetching=0
 if data[0]=="failed":
  tip="下载或校验失败，可在菜单重试";say(tip);return
 cached_rev=v
 if v!=newest or not online or not connected:
  tip="更新状态已变化，请重新确认";say(tip);return
 tip="已校验 "+target_text()+"，等待伙伴";send(["vote",v])

const POST=Vector3(11.24,.04,18.2)
var hand_blade
var sleeve
var post=Node3D.new()
var tally=0
var streak=0
var last_impact=-10.
var first_impact=0.
var last_power=0
var post_motion=0.
var chain=""
var chain_end=0.
var queued=""
var head_expiry=-1.
var pressed_at=-1.

func priming():
 return (flow.charging or pressed_at>=0.) and gear==1 and life>0 and connected

func prime_form():
 if flow.charging:return "C"
 return chain+"L" if FORMS.has(chain+"L") else "L"

func prime_age():
 if flow.charging:return flow.pose_time()
 # Use only the anticipation poses. No hitbox, stamina or movement on touch down.
 return minf(CUTS[prime_form()][0][0]*.92,.02+maxf(0.,clock-pressed_at)*.93)

func begin_press():
 if garden.wild.mill.routes.ride>=0:return
 story.interrupt()
 supplies.stop()
 pressed_at=clock
 if clock<=chain_end:chain_end=maxf(chain_end,clock+.34)

func flush_input():
 flow.cancel()
 queued="";head_expiry=-1.;pressed_at=-1.;ui.cancel_blade()

func can_start(path):
 return cool.shot<=FORMS[path][1]+.025

func predicted(key):
 return chain+key if clock<=chain_end and FORMS.has(chain+key) else key

func put_input(key):
 # Queue a complete four-button branch, including both contacts of intermediate moves.
 if queued.length()>=3:return
 var previous=(chain if clock<=chain_end else "")+queued
 var left=maxf(0.,FORMS[action][2]-age) if action!="" else cool.shot
 if flow.tier:
  if left>.35 or queued!="":return
 elif not FORMS.has(previous+key):
  if left>.35 or queued!="":return
 queued+=key

func queue_ready(path):
 # Only the head expires, and only after its first executable link frame.
 if head_expiry<0.:head_expiry=clock+.35
 if clock>head_expiry:
  queued="";head_expiry=-1.;return false
 return can_start(path)

func take_key():
 var key=queued.left(1)
 queued=queued.substr(1);head_expiry=-1.
 return key
var action=""
var age=0.
var phase=0
var next_cut=0.
var grip=0.
var grip_pose=0.
var punch=0.
var kick_age=0.
var attack_dir=0.
var slash_power=1.
var step_push=0.
var pose_sign=1.
var hit_flash=0.
# Contact time, total duration, optional second contact delay, reserved, advance.
const FORMS={
 "L":["横切",0.11,0.4,0.0,0.0,0.15],
 "LL":["返斩",0.13,0.43,0.0,0.0,0.17],
 "LLL":["踏步纵斩",0.28,0.71,0.0,0.0,1.1],
 "LH":["回身双斩",0.17,0.88,0.36,0.0,0.22],
 "LLH":["破势二连",0.25,1.02,0.4,0.0,0.6],
 "H":["挑斩",0.26,0.63,0.0,0.0,0.36],
 "HL":["追身突斩",0.16,0.54,0.0,0.0,1.56],
 "HH":["落月斩",0.39,0.86,0.0,0.0,0.76],
 "LHL":["退燕",0.15,0.56,0.0,0.0,-1.08],
 "HLH":["折岳",0.32,0.85,0.0,0.0,0.9],
 "LLHL":["接竹",0.14,0.74,0.32,0.0,0.24],
 "C":["蓄势",99.0,1.7,0.0,0.0,0.0],
 "F1":["穿叶",0.16,0.62,0.0,0.0,0.0],
 "F2":["回澜",0.22,1.13,0.38,0.0,0.0],
 "F3":["千篁落",0.42,3.06,0.63,0.0,0.0]
}

func make_post():
 garden.add_child(post);post.position=POST
 garden.obstacle(POST+Vector3.UP*.92,Vector3(.76,2.85,.76))
 garden.shade(POST.x,POST.z,1.85,1.85)
 var wood=garden.local_wood(garden.material("b8824c","oak.jpg"))
 var dark=garden.local_wood(garden.material("553524","oak.jpg"))
 var cord=garden.material("dcaf69")
 for item in [[.11,.52,.2,dark],[.24,.39,.12,wood],[1.,.22,1.62,wood],[1.825,.27,.08,dark]]:
  var mesh=CylinderMesh.new();mesh.top_radius=item[1];mesh.bottom_radius=item[1]*1.08;mesh.height=item[2];mesh.radial_segments=16
  garden.put(mesh,Vector3.UP*item[0],item[3],post)
 for j in 13:
  var rope=TorusMesh.new();rope.inner_radius=.215;rope.outer_radius=.272;rope.rings=20;rope.ring_segments=5
  garden.put(rope,Vector3.UP*(.64+.057*j),cord if j not in [1,6,7,11] else garden.material("973724"),post)
 for s in [-1,1]:
  garden.box(Vector3(0,1.49,s*.34),Vector3(.122,.119,.56),dark,post).rotation.x=-s*.21
  garden.box(Vector3(0,1.543,s*.56),Vector3(.145,.135,.08),cord,post)
 for j in 3:
  var disc=CylinderMesh.new();disc.top_radius=[.256,.183,.098][j];disc.bottom_radius=disc.top_radius;disc.height=.04
  garden.put(disc,Vector3(-.25-j*.023,1.,0),cord if j==1 else garden.material("b53c26"),post).rotation.z=PI*.5
 garden.light(POST+Vector3(-1.3,2.,-.6),3.5,1.25)

func clear_combo():
 chain="";action="";flush_input();step_push=0.;grip=0.

func blade(key,linked=false):
 if gearbag.pending>=0:return
 if flow.charging or (flow.pending and not linked) or talk.active or story.choosing or garden.wild.mill.choosing:return
 if clock<flow.stagger_until:
  if key in ["L","H"] and clock>=flow.stagger_until-.10 and queued=="":put_input(key)
  return
 story.interrupt()
 if not connected or paused or menu or life<=0 or gear!=1:return
 if not linked and (action!="" or queued!="" or not can_start(predicted(key))):
  put_input(key)
  return
 supplies.stop()
 var next=predicted(key)
 var ready_pose=priming() and not linked and action==""
 var lead=prime_age() if ready_pose else 0.
 var start_pose=sample_move(prime_form(),lead,GUARD) if ready_pose else GUARD
 prior_guard=link_pose(action,age,prior_guard,next) if linked else start_pose
 action=next;chain=action;age=0.;phase=0
 if ready_pose:
  # Retain the wind-up already seen on screen, including the first part of a long press.
  age=clampf(lead,0.,maxf(0.,FORMS[action][1]-cool.shot-.035))
  if key=="L" and age>0.:prior_guard=GUARD
 flow.start_swing(action,age)
 next_cut=FORMS[action][1];attack_dir=yaw
 chain_end=clock+FORMS[action][2]+.58
 own.rotation.y=attack_dir+PI

func train_tick(dt):
 var q=clock-last_impact
 post.rotation.z=sin(q*28.)*exp(-maxf(0.,q)*8.)*post_motion
 hit_flash=maxf(0.,hit_flash-dt)
 if life<=0 or not connected or gear!=1:
  clear_combo();return
 if flow.tier:
  flow.advance(dt)
  if flow.tier:return
 if flow.charging or clock<flow.stagger_until:return
 if action=="":
  if clock>chain_end:chain=""
  if queued!="" and queue_ready(predicted(queued.left(1))):consume_input()
  return
 grip=maxf(0.,grip-dt)
 var form=FORMS[action]
 # Overlap wind-up and recovery without moving the hit ahead of the weapon cooldown.
 if phase==0:
  age=maxf(age,minf(age+dt,next_cut-cool.shot)) if cool.shot>.001 else age+dt
 else:age+=dt
 if phase==0 and age>=maxf(0.,next_cut-.10):step_push=form[5]*6. if age<next_cut else 0.
 if age>=next_cut and cool.shot<=.001:
  var follow=phase>0
  phase+=1
  next_cut=form[1]+form[3] if form[3]>0 and not follow else 99.
  step_push=0.
  var heavy=flow.heavy_form(action)
  pose_sign=-1. if (action=="LL" or follow) else 1.
  slash_power=1.55 if heavy else 1.
  var aim=attack_dir
  if action=="LH":aim+=.42*pose_sign

  cool.shot=.33 if next_cut>90. else minf(.30,form[3]-.022);recoil=.17
  bamboo.strike(aim,heavy)
  flow.cut(action,phase,aim)
  var v=POST-body.position;v.y=0
  var front=v.dot(Vector3.FORWARD.rotated(Vector3.UP,aim))
  if v.length()<2.65 and front>.04 and absf(v.dot(Vector3.RIGHT.rotated(Vector3.UP,aim)))<1.85 and absf(body.position.y-POST.y)<1.1:
   strike_post(46+3*(level-1))
   if flow.practice:flow.drill=mini(300,flow.drill+flow.GAIN[action][phase-1])
 if next_cut>90. and age>=form[1]+.145:
  var key=queued.left(1)
  if key!="" and FORMS.has(chain+key) and queue_ready(chain+key):
   take_key()
   blade(key,true);return
 if age>=form[2] and next_cut>90.:
  action="";step_push=0.
  if queued!="" and queue_ready(predicted(queued.left(1))):consume_input()

func strike_post(dmg,water=false):
 if clock-last_impact>3.:
  tally=0;streak=0;first_impact=clock
 last_power=dmg;last_impact=clock;tally+=dmg;streak+=1
 post_motion=.112*slash_power
 var at=POST+Vector3.UP*(.78 if action in ["L","LH","HL"] else 1.21)
 if action in ["HH","LLL"] or (action=="LLH" and phase==2):
  burst(POST+Vector3.UP*.24+Vector3.FORWARD.rotated(Vector3.UP,attack_dir)*-.56,"e6a15e")
 impacts.append([at+Vector3.UP*.22+Vector3(0,0,.25 if streak%2==0 else -.25),str(dmg),.78,true])
 impact(at,not water)

func impact(at,blade_hit):
 hit_flash=.16;kick_age=0.
 if blade_hit:
  grip=0. if flow.tier else .031*slash_power;grip_pose=age
  punch=.096*slash_power
  flow.fx.sound(1,.81 if slash_power>1. else 1.07)
  burst(at,"ffb545" if slash_power>1. else "a6ffec")
 else:punch=.048

func consume_input():
 blade(take_key(),true)

# Authored poses in the attack frame (+Z forward).
# time, torso turn, sink, lean, bank, reach yaw/lift, sword yaw/lift, stride
const GUARD=[0.,0.,0.,0.,0.,28.,-66.,28.,18.,0.]
const CUTS={
 "L":[[0.0563,46,0.09,11,-9,88,-12,123,14,-0.3],[0.11,-15,0.13,14,6,2,4,0,4,0.88],[0.2308,-81,0.12,15,11,-89,11,-119,5,1.0],[0.3009,-69,0.085,8,6,-73,10,-106,13,0.78]],
 "LL":[[0.0664,-74,0.16,21,13,-71,-30,-103,-14,0.74],[0.13,7,0.07,2,-7,18,10,0,15,-0.7],[0.2581,65,-0.035,-14,-16,81,43,102,59,-1.0],[0.3407,58,0.0,-8,-11,72,36,94,55,-0.82]],
 "LLL":[[0.0725,32,0.135,17,-8,67,38,83,51,-0.55],[0.1594,8,-0.05,-28,-6,26,88,12,117,-0.94],[0.2108,3,-0.03,-20,-8,25,80,7,105,-0.75],[0.28,-12,0.06,18,-6,7,18,1,11,1.0],[0.3625,-24,0.18,38,-9,-4,-15,-9,-14,1.28],[0.5189,-18,0.155,31,-6,2,-19,-10,-11,1.05]],
 "H":[[0.1216,50,0.18,24,-17,73,-40,94,-12,-0.75],[0.1891,39,0.17,22,-15,48,-30,64,-13,-0.66],[0.26,-12,0.045,4,8,0,0,0,9,0.66],[0.3862,-53,-0.055,-20,14,-55,65,-52,103,1.0],[0.4689,-43,-0.03,-16,9,-56,55,-47,91,0.86]],
 "HL":[[0.0667,56,0.105,14,-6,97,-23,4,5,-0.81],[0.1206,38,0.14,21,-5,68,-13,0,3,-0.45],[0.16,-58,0.085,26,0,-6,5,0,0,1.33],[0.2546,-59,0.09,27,0,-3,8,0,0,1.25],[0.3492,-28,0.1,14,-3,17,2,13,9,0.68]],
 "HH":[[0.093,-25,0.19,31,7,-2,-27,-33,-12,0.4],[0.2397,36,-0.16,-24,-19,49,79,54,136,-0.8],[0.3006,28,-0.245,-24,-18,51,78,51,105,-0.6],[0.39,-18,0.09,24,7,-6,16,0,3,1.18],[0.4633,-55,0.2,38,19,-39,-12,-39,-14,1.23],[0.6401,-41,0.175,26,12,-31,-15,-52,-10,1.0]],
 "LH":[[0.0835,-77,0.12,8,12,-90,4,-131,12,0.46],[0.17,2,0.115,10,-4,18,0,0,0,-0.94],[0.2911,127,0.15,12,-9,152,2,132,-3,-0.58],[0.3837,214,0.13,8,-7,239,4,209,1,0.61],[0.53,365,0.065,1,-8,387,22,360,15,1.0],[0.6866,440,0.09,9,-13,470,26,471,21,0.72]],
 "LLH":[[0.1037,55,0.135,11,-15,73,52,106,54,-0.54],[0.1804,54,0.08,-9,-14,72,56,86,69,-0.45],[0.25,-16,0.09,16,2,0,16,0,7,0.68],[0.355,-73,0.165,28,15,-65,-10,-101,-12,0.9],[0.5188,-64,0.085,-8,16,-63,53,-88,68,0.43],[0.65,11,0.1,22,-3,13,8,0,4,-0.92],[0.7592,62,0.16,30,-18,64,-11,88,-14,-1.0],[0.8433,52,0.12,25,-13,60,-12,79,-10,-0.75]],
 "LHL":[[0.064,61,0.09,10,-9,74,-7,102,4,0.63],[0.15,-15,0.16,20,7,2,-14,0,-7,-0.24],[0.244,-78,0.11,3,16,-82,5,-128,-3,-1.14],[0.362,-54,0.04,-12,9,-69,20,-94,18,-0.91]],
 "HLH":[[0.094,-20,0.18,24,11,-11,-16,-11,-4,0.53],[0.204,30,-0.1,-22,-14,43,81,36,129,-0.88],[0.253,19,-0.13,-25,-9,29,86,20,116,-0.71],[0.32,-11,0.065,26,4,2,12,0,4,1.22],[0.418,-38,0.19,37,15,-22,-11,-29,-11,1.28],[0.6,-30,0.147,23,11,-20,-7,-36,-7,0.96]],
 "LLHL":[[0.06,59,0.08,10,-15,74,6,98,14,-0.75],[0.14,-11,0.104,12,7,-4,9,0,7,0.58],[0.218,-52,0.115,17,11,-62,18,-86,22,0.95],[0.337,22,0.1,6,-5,68,-11,20,1,-0.42],[0.394,43,0.14,21,-4,84,-12,5,3,-0.7],[0.46,-52,0.087,24,1,-4,7,1,2,1.26],[0.55,-44,0.093,20,0,-5,8,0,3,1.13]],
 "C":[[0.14,27,0.045,8,-3,47,-31,65,12,-0.36],[0.32,49,0.139,19,-12,79,-30,131,2,-0.78],[0.62,43,0.11,14,-8,74,-32,125,4,-0.71],[0.92,66,0.135,18,-16,103,-14,150,4,-0.96],[1.22,59,0.11,13,-11,92,-17,145,7,-0.87],[1.58,75,0.169,24,-18,115,-22,167,-3,-1.12]],
 "F1":[[0.072,41,0.18,23,-12,88,-25,68,1,-0.78],[0.127,24,0.145,20,-6,50,-4,14,2,-0.22],[0.16,-51,0.084,19,1,-5,7,-1,1,1.29],[0.233,-68,0.101,24,6,-28,10,-34,8,1.35],[0.347,-49,0.078,12,1,-48,9,-66,19,0.96]],
 "F2":[[0.115,69,0.16,21,-17,97,-20,135,-6,-1.09],[0.22,-8,0.156,25,1,3,-9,1,-6,0.94],[0.317,-76,0.098,16,17,-95,13,-129,6,1.15],[0.44,-68,0.062,2,9,-89,25,-118,28,0.7],[0.6,11,0.023,1,-11,17,24,0,19,-1.03],[0.736,79,0.072,12,-15,102,12,131,11,-1.16],[0.9,55,0.109,16,-7,83,-2,97,8,-0.81]],
 "F3":[[0.14,54,0.101,10,-14,86,-14,158,6,-0.86],[0.29,79,0.177,21,-18,117,-17,175,0,-1.18],[0.42,-10,0.143,20,4,1,-6,0,-4,0.9],[0.55,-103,0.088,11,12,-130,12,-145,5,1.13],[0.76,-199,0.105,16,8,-214,21,-236,11,0.2],[0.9,-272,0.06,9,4,-262,31,-244,25,-0.91],[1.05,-376,0.039,6,7,-365,27,-360,16,1.09],[1.18,-439,0.138,22,15,-460,32,-491,32,1.19],[1.34,-414,0.18,26,8,-425,12,-440,8,0.77],[1.57,-340,0.004,-12,-13,-322,68,-321,104,-0.61],[1.745,-328,-0.17,-27,-17,-318,85,-321,137,-0.98],[1.822,-330,-0.202,-30,-16,-320,84,-326,138,-0.87],[1.91,-353,-0.104,-12,-6,-343,63,-351,94,0.19],[1.96,-376,0.109,24,4,-363,12,-360,3,1.24],[2.035,-388,0.208,42,8,-373,-18,-376,-12,1.3],[2.14,-382,0.157,32,4,-368,-10,-370,-9,1.23],[2.34,-385,0.181,38,7,-371,-15,-373,-13,1.23],[2.59,-378,0.145,21,6,-374,-12,-380,-6,0.95],[2.84,-338,0.04,3,-4,-320,2,-310,33,0.42]]
}
const CUT_NAMES=["L", "LL", "LLL", "H", "HL", "HH", "LH", "LLH", "LHL", "HLH", "LLHL", "C", "F1", "F2", "F3"]
var their_move=""
var their_age=0.
var prior_guard=GUARD
var guest_guard=GUARD
var ribbons=[]

func motion_code():
 if action=="":
  if priming():return -(CUT_NAMES.find(prime_form())+1)*4.-snappedf(prime_age(),.001)
  return snappedf(wave,.01)
 return -(CUT_NAMES.find(action)+1)*4.-snappedf(age,.001)

func read_motion(value):
 fwave=value
 var idx=floori(-value*.25)-1
 var name=CUT_NAMES[idx] if idx>=0 and idx<CUT_NAMES.size() else ""
 var elapsed=clampf(-value-(idx+1)*4.,0.,3.1)
 if name!=their_move or elapsed<their_age-.18:
  guest_guard=link_pose(their_move,their_age,guest_guard,name) if their_move!="" and (name.begins_with(their_move) or name=="C" or their_move=="C") else GUARD
  their_move=name
 their_age=elapsed
# Use a shared velocity through each key, braking only at a reversal.

func tangent(left,right):
 if left*right<=0.:return 0.
 return 2.*left*right/(left+right)
const SPIN_END=[0.,360.,0.,0.,0.,388.,-66.,388.,18.,0.]

const BACK_SPIN=[0.,-360.,0.,0.,0.,-332.,-66.,-332.,18.,0.]

func link_pose(key,t,guard,_next):
 var p=sample_move(key,t,guard)
 if key=="LH" and p[1]>180.:
  p=p.duplicate()
  for j in [1,5,7]:p[j]-=360.
 return p

func sample_move(key,t,initial):
 if key=="":return GUARD
 var frames=CUTS[key]
 var end=SPIN_END if key=="LH" else (BACK_SPIN if key=="F3" else GUARD)
 var duration=FORMS[key][2]
 for j in range(frames.size()+1):
  var b=frames[j] if j<frames.size() else end
  var stop=b[0] if j<frames.size() else duration
  if t>stop:continue
  var a=frames[j-1] if j else initial
  var prev=frames[j-2] if j>=2 else initial
  var after=frames[j+1] if j+1<frames.size() else end
  var span=stop-a[0]
  var u=clampf((t-a[0])/span,0.,1.)
  var out=[0.]
  for i in range(1,10):
   var v=(b[i]-a[i])/span
   var vi=tangent((a[i]-prev[i])/(a[0]-prev[0]),v) if j else 0.
   var vo=tangent(v,(after[i]-b[i])/((after[0] if j+1<frames.size() else duration)-stop)) if j<frames.size() else 0.
   out.append(lerpf(a[i],b[i],u*u*(3.-2.*u))+span*u*(1.-u)*((1.-u)*vi-u*vo))
  return out
 return GUARD

func path_dir(az,up):
 return Basis(Vector3.UP,deg_to_rad(az))*Basis(Vector3.RIGHT,-deg_to_rad(up))*Vector3.BACK

func sword_pose(unit,k,key,at,initial):
 if k==0 and grip>0. and key!="" and phase>0 and not flow.tier:
  at=lerpf(at,grip_pose,smoothstep(0.,.016,grip))
 var p=sample_move(key,at,initial)
 var steel=tools[k][1]
 var active=key!="" and steel.visible
 var lift=p[2];var stride=p[9]
 var torso=unit.chest
 torso.position=Vector3(0.,-lift,.055*stride)
 torso.rotation=Vector3(deg_to_rad(p[3]),deg_to_rad(p[1]),deg_to_rad(p[4]))
 torso.position+=Vector3.UP*.42-torso.basis*Vector3.UP*.42
 unit.head.rotation.y=-.5*deg_to_rad(wrapf(p[1],-180.,180.))*clampf(1.-absf(p[1])/180.,0.,1.)
 unit.tail.rotation.z=clampf(-stride*.38,-.58,.58)
 for i in 2:
  var signum=2*i-1
  var foot=unit.paws[i]
  foot.position.x=signum*(.105+absf(stride)*.073)
  foot.position.y=.123+maxf(0.,-lift-.055)+maxf(0.,-stride*signum)*.036
  if active:foot.position.z=.03+stride*signum*.21
  foot.rotation.y=stride*signum*.36
 unit.offhand.rotation=Vector3(-absf(stride)*1.02,0.,-.22-absf(stride)*.92)
 if not active:
  unit.apply_gait()
  unit.arm.scale=Vector3.ONE
  range_pose(unit,k)
  steel.scale=Vector3.ONE
  var in_mill=unit.global_position.z>100. and unit.global_position.z<118.2
  if in_mill:
   steel.global_basis=unit.global_basis*Basis(Vector3.FORWARD,.175)*Basis(Vector3.RIGHT,-1.385)
  else:steel.rotation=Vector3(-.38,.34,0.)
  steel.position=Vector3(.04,-.23,.11)
  if k==0:
   hand_blade.visible=first_person and gear==1
   hand_blade.position=Vector3(.26,-.236,-.34)
   hand_blade.rotation=Vector3(.48,PI+.25,-.25)
  ribbon(k,steel,false,false)
  return
 var reach=path_dir(p[5],p[6])
 var aim=path_dir(p[7],p[8])
 var d=torso.basis.inverse()*reach
 unit.arm.basis=Basis(Quaternion(Vector3.DOWN,d.normalized()))
 var extend=.394 if key in ["HL","F1"] or (key=="LLHL" and at>.34) else .33
 unit.arm.scale=Vector3(1.,extend/.232,1.)
 steel.position=Vector3(0,-.232,0)
 var hand=unit.arm.global_position+unit.global_basis*reach*extend
 var heading=unit.global_basis*aim
 var up=unit.global_basis*path_dir(p[7],p[8]+90.)
 steel.global_transform=Transform3D(Basis(up.cross(heading).normalized(),up,heading),hand)
 var near_cut=at>FORMS[key][1]-.119 and at<FORMS[key][1]+.207
 if FORMS[key][3]>0:
  near_cut=near_cut or (at>FORMS[key][1]+FORMS[key][3]-.15 and at<FORMS[key][1]+FORMS[key][3]+.18) or (key=="LH" and at>.14 and at<.96)
 if key=="F3":near_cut=near_cut or (at>1.83 and at<2.17)
 ribbon(k,steel,near_cut,key.ends_with("H") or key=="LLL" or (key=="F3" and at>1.8))
 if k==0:
  hand_blade.visible=first_person
  if first_person:
   var side=clampf(reach.x,-1.,1.)
   hand_blade.position=Vector3(-.265*side,.177*reach.y-.148,-.49-.16*reach.z)
   hand_blade.rotation=Vector3(deg_to_rad(p[8]),PI+deg_to_rad(p[7]),-.28)

func build_ribbons():
 for k in 2:
  var m=StandardMaterial3D.new();m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;m.cull_mode=BaseMaterial3D.CULL_DISABLED
  m.vertex_color_use_as_albedo=true;m.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
  var mesh=ImmediateMesh.new()
  var inst=garden.put(mesh,Vector3.ZERO,m,self);inst.cast_shadow=0;inst.layers=2;inst.visible=false
  ribbons.append([mesh,inst,[]])

func ribbon(k,sword,on,heavy):
 var entry=ribbons[k];var mesh=entry[0];var points=entry[2]
 while points.size()>0 and clock-points[0][2]>.15:points.pop_front()
 if on:
  var a=sword.global_position
  var b=sword.global_basis.z
  points.append([a+b*.36,a+b*1.24,clock,heavy])
 mesh.clear_surfaces();entry[1].visible=points.size()>1
 if not entry[1].visible:return
 var c=Color("ffac39") if points.back()[3] else Color("5eeede")
 for edge in [false,true]:
  mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
  for pt in points:
   var f=clampf(1.-(clock-pt[2])/.15,0.,1.)
   mesh.surface_set_color(Color(c,.88*f if edge else .0))
   mesh.surface_add_vertex(pt[0].lerp(pt[1],.95 if edge else 1.-.87*f))
   mesh.surface_set_color(Color(1.,.96,.77,f if edge else f*.67))
   mesh.surface_add_vertex(pt[1])
  mesh.surface_end()

# Weapon geometry in grip space. +Z is forward on the fox, -Z on a flying bolt.
var near_range={}
var range_time=[-10.,-10.]
var range_flight=[]
var beam_cache={}
var range_meshes={}
var brush
var jade_material

func jade_glass():
 if jade_material:return jade_material
 var sh=Shader.new()
 sh.code="""shader_type spatial;
 render_mode unshaded;
 uniform float tide=0.;
 uniform float beat=0.;
 varying vec3 local_p;
 void vertex(){local_p=VERTEX;}
 void fragment(){
  vec3 n=normalize(NORMAL);
  float rim=pow(1.-max(0.,dot(n,VIEW)),2.);
  float glint=pow(max(0.,dot(n,normalize(vec3(-.42,.6,.69)))),47.);
  vec3 gem=mix(vec3(.004,.12,.132),vec3(.036,1.1,.68),(1.-smoothstep(-.89,.43,n.y)));
  float radial=length(local_p.xz)*29.+local_p.y*7.+beat*7.;
  float flow=sin(radial+1.7*sin(7.*local_p.z+beat*4.)+sin(11.*local_p.x-beat*3.));
  gem=mix(gem,vec3(.006,.135,.188)+vec3(.18,.86,.78)*smoothstep(.2,1.,flow),.77*tide);
  float shine=pow(max(0.,dot(n,VIEW)),13.)*(1.-.75*tide);
  ALBEDO=gem+vec3(.48,1.,.96)*shine*.69+vec3(.65,1.,.91)*rim*2.8+vec3(3.)*glint;
 }"""
 jade_material=ShaderMaterial.new();jade_material.shader=sh
 return jade_material

func range_part(parent,shape,m,p=Vector3.ZERO):
 var n=garden.put(shape,p,m,parent)
 n.cast_shadow=0;n.layers=2
 return n

func rod(parent,a,b,w,m,tip=1.):
 var k=Vector2(w,tip)
 if not beam_cache.has(k):
  var shape=CylinderMesh.new()
  shape.top_radius=w*tip;shape.bottom_radius=w;shape.height=1.;shape.radial_segments=8
  beam_cache[k]=shape
 var n=range_part(parent,beam_cache[k],m)
 align_rod(n,a,b)
 return n

func align_rod(n,a,b):
 var d=b-a
 n.transform=Transform3D(Basis(Quaternion(Vector3.UP,d.normalized())).scaled_local(Vector3(1,d.length(),1)),(a+b)*.5)

func bead(parent,p,r,m):
 if not range_meshes.has("sphere"):
  var s=SphereMesh.new();s.radial_segments=14;s.rings=7
  range_meshes.sphere=s
 var n=range_part(parent,range_meshes.sphere,m,p)
 n.scale=Vector3.ONE*2.*r
 return n

func fit_staff(item):
 var wood=garden.local_wood(garden.material("814123","oak.jpg"))
 var brass=garden.material("eaa34b","",.18)
 rod(item,Vector3.DOWN*.304,Vector3.UP*.407,.026,wood,1.12)
 for y in [-.3,-.092,.092,.327,.37]:
  rod(item,Vector3.UP*y,Vector3.UP*(y+.025),.034,brass)
 rod(item,Vector3.UP*.38,Vector3.UP*.423,.049,brass,1.76)
 for i in 4:
  var d=Vector3.RIGHT.rotated(Vector3.UP,PI*.5*i)
  rod(item,Vector3.UP*.402+d*.053,Vector3.UP*.491+d*.1,.019,brass,.24)
 var core=bead(item,Vector3.UP*.508,.094,jade_glass())
 core.name="Jade"
 bead(item,Vector3(.036,.549,-.069),.019,garden.material("dbfff4","",1.85))

func fit_bow(item):
 var horn=garden.local_wood(garden.material("9a4d22","oak.jpg"))
 var tip=garden.material("ecac4e","",.22)
 rod(item,Vector3.DOWN*.11,Vector3.UP*.11,.027,garden.material("402222"))
 for j in 6:rod(item,Vector3.UP*(j*.032-.09),Vector3.UP*(j*.032-.079),.0285,tip)
 for side in [-1,1]:
  var last=Vector3.UP*.1*side
  for v in [Vector2(.166,.044),Vector2(.272,.05),Vector2(.408,-.014),Vector2(.51,-.135),Vector2(.558,-.117)]:
   var p=Vector3(0,v.x*side,v.y)
   rod(item,last,p,.028-v.x*.021,tip if v.x<.2 or v.x>.51 else horn,.88)
   last=p
  var cord=rod(item,Vector3(0,.51*side,-.135),Vector3(0,0,-.135),.004,garden.material("fff0be","",.29))
  cord.name="Upper" if side>0 else "Lower"

func build_range_views():
 for w in [0,2]:
  var n=tools[0][w].duplicate()
  cam.add_child(n);near_range[w]=n;n.hide()
  bead(n,Vector3.ZERO,.079,garden.material("f2c38e"))
  rod(n,Vector3(-.03,-.059,.0),Vector3(-.215,-.39,-.21),.077,garden.material("235766"),1.18)
 brush=StandardMaterial3D.new()
 brush.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 brush.vertex_color_use_as_albedo=true;brush.vertex_color_is_srgb=true
 brush.cull_mode=BaseMaterial3D.CULL_DISABLED
 brush.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 brush.blend_mode=BaseMaterial3D.BLEND_MODE_ADD

func range_detail(item,w,t):
 if w==0:
  item.get_node("Jade").scale=Vector3.ONE*.188*(1.+.31*exp(-14.*t))
 else:
  var pull=.136+.136*exp(-24.*t)+.039*sin(94.*t)*exp(-15.*t)
  for s in [-1,1]:
   align_rod(item.get_node("Upper" if s>0 else "Lower"),Vector3(0,.51*s,-.135),Vector3(0,0,-pull))

func range_pose(unit,k):
 var w=gear if k==0 else (2 if tools[k][2].visible else (0 if tools[k][0].visible else 1))
 if k==0:
  for idx in 3:tools[0][idx].visible=idx==w
  for idx in near_range:near_range[idx].visible=first_person and w==idx
 if w==1:return
 var bow=w==2
 var t=clampf(clock-range_time[k],0.,1.)
 if (k==0 and (dash>0. or life<=0)) or unit.waving:t=1.
 var kick=exp(-9.*t)
 var sway=unit.gait*sin(unit.phase)
 # Anchor the grip to the actual paw and counter-rotate against arm swing.
 # Keep tips outboard of the head and the string clear of the chest.
 var d=Vector3(.183 if bow else .166,(-.069 if bow else -.122)+.058*kick,.179+.036*sway+.069*kick)
 if unit.waving:d=Vector3(.22,.106+.038*sin(clock*17.),.125)
 var draw=tide.pose(unit,k) if not bow else Vector3.ZERO
 d+=Vector3(.035*draw.y,.099*draw.y+.033*draw.x,-.046*draw.y+.127*draw.z)
 unit.arm.basis=Basis(Quaternion(Vector3.DOWN,d.normalized())).scaled_local(Vector3(1.,d.length()/.232,1.))
 var weapon=tools[k][w]
 var hand=unit.arm.to_global(Vector3(0,-.232,0))
 var rx=(.097 if bow else .32)+.06*sway+(.19 if not bow else -.085)*kick
 rx+=.105*draw.x-.15*draw.y+.48*draw.z
 var orientation=Basis.from_euler(Vector3(rx,.0,-.104 if bow else -.192-.08*draw.y))
 weapon.global_transform=Transform3D(unit.global_basis*orientation,hand)
 range_detail(weapon,w,t)
 if k==0 and first_person:
  var n=near_range[w]
  var drift=Vector3(.008*sway,.008*unit.gait*cos(unit.phase*2.),.038*kick)
  n.position=(Vector3(.339,-.186,-.567) if bow else Vector3(.325,-.243,-.498))+drift
  n.rotation=Vector3(.18-.085*kick if bow else .67+.18*kick,PI,.095 if bow else -.12)
  n.position+=Vector3(.021*draw.y,.032*draw.x-.028*draw.y,-.074*draw.z+.036*draw.y)
  n.rotation+=Vector3(-.105*draw.x+.135*draw.y+.21*draw.z,0.,.122*draw.y)
  n.scale=Vector3.ONE*(.77 if bow else .736)
  range_detail(n,w,t)

func arrow_model(parent):
 var light= garden.material("ffbd4b","",1.05)
 rod(parent,Vector3(0,0,.657),Vector3(0,0,.081),.013,light)
 rod(parent,Vector3(0,0,.117),Vector3.ZERO,.044,garden.material("e6f4fc","",.36),.016)
 for i in 3:
  var rot=Basis(Vector3.BACK,i*TAU/3.)
  var feather=garden.box(rot*Vector3(0,.024,.568),Vector3(.009,.041,.143),garden.material("ffeec1","",.26),parent)
  feather.basis=rot*Basis(Vector3.RIGHT,-.13);feather.layers=2;feather.cast_shadow=0

func pearl_model(parent):
 bead(parent,Vector3.ZERO,.086,jade_glass())
 bead(parent,Vector3(-.022,.035,.064),.025,garden.material("e7ffff","",2.))
 if not range_meshes.has("fin"):
  var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
  for j in 2:
   var last
   for i in 15:
    var t=i/14.
    var a=PI*j+t*3.6
    var p=Vector3(cos(a)*.138,sin(a)*.138,lerpf(-.103,.176,t))
    var width=.038*sin(PI*t)
    var edge=[p,p+Vector3(-p.x,-p.y,.106).normalized()*width]
    if i:
     for v in [last[0],last[1],edge[0],edge[0],last[1],edge[1]]:st.add_vertex(v)
    last=edge
  range_meshes.fin=st.commit()
 range_part(parent,range_meshes.fin,garden.material("abfff0","",.87))

func launch_range(d):
 var bow=int(d[5])==2
 var k=0 if int(d[1])==int(phone) else 1
 var src=Vector3(d[2][0],d[2][1],d[2][2])
 var dst=Vector3(d[3][0],d[3][1],d[3][2])
 var w=int(d[5])
 var launcher=near_range[w] if k==0 and first_person else tools[k][w]
 var muzzle=launcher.to_global(Vector3(0,.064,.116) if bow else Vector3(0,.508,0))
 if not launcher.is_visible_in_tree() or muzzle.distance_squared_to(src)>2.56:muzzle=src
 range_time[k]=clock
 if not (battery and garden.mobile):
  var flash=bead(self,muzzle,.048 if bow else .097,garden.material("ffdd87" if bow else "98ffed","",1.68))
  var tw=flash.create_tween()
  tw.tween_property(flash,"scale",Vector3.ONE*.004,.072)
  tw.tween_callback(flash.queue_free)
 var node=Node3D.new();add_child(node);node.position=muzzle
 if bow:arrow_model(node)
 else:pearl_model(node)
 var trail=range_part(self,ImmediateMesh.new(),brush)
 var flight={"node":node,"trail":trail,"muzzle":muzzle,"src":src,"dst":dst,"elapsed":0.,"duration":maxf(.15,float(d[4])),"bow":bow}
 range_flight.append(flight)
 range_frame(flight,0.)

func flight_point(f,t):
 return f.src.lerp(f.dst,t)+Vector3.UP*4.*(.46 if f.bow else .14)*t*(1.-t)+(f.muzzle-f.src)*(1.-smoothstep(.06,.86,t))

func range_frame(f,t):
 var p=flight_point(f,t)
 var delta=flight_point(f,t+.002)-p
 if delta.length_squared()<.00000001:delta=Vector3.FORWARD
 var dir=delta.normalized()
 f.node.position=p
 f.node.basis=Basis.looking_at(dir,Vector3.RIGHT if absf(dir.y)>.985 else Vector3.UP)
 if not f.bow:f.node.rotate_object_local(Vector3.BACK,f.elapsed*13.)
 else:f.node.scale.z=smoothstep(0.,.048,f.elapsed)*.96+.04
 var mesh=f.trail.mesh
 mesh.clear_surfaces()
 if t<=0.:return
 var dim=battery and garden.mobile
 var color=Color("ffac31") if f.bow else Color("25ebce")
 var width=.083 if f.bow else .154
 var stretch=minf(t,(.08 if f.bow else .071)/f.duration)
 var count=5 if dim else 10
 var edge=dir.cross((cam.global_position-p).normalized())
 if edge.length_squared()<.0003:edge=cam.global_basis.x
 edge=edge.normalized()
 for layer in (1 if dim else 2):
  mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
  for i in count+1:
   var s=i/float(count)
   var center=flight_point(f,t-stretch*s)
   var w=width*(1.-s)*(.28 if layer else 1.)
   var c=color.lightened(.51) if layer else color
   for side in [-1.,1.]:
    mesh.surface_set_color(Color(c,(1.-s)*(.71 if layer else (.52 if dim else .34))))
    mesh.surface_add_vertex(center+edge*side*w)
  mesh.surface_end()
 if not dim:
  mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
  var across=cam.global_basis.y
  for j in 7:
   var fraction=fposmod(f.elapsed*3.7+j*.382,1.)
   var center=flight_point(f,t-stretch*fraction)
   center+=edge*sin(j*9.2)*fraction*.162+across*cos(j*3.47)*.083
   var radius=.018*(1.-fraction)
   mesh.surface_set_color(Color(color.lightened(.46),1.-fraction))
   for unit in [edge,across,-edge,edge,-edge,-across]:mesh.surface_add_vertex(center+unit*radius)
  mesh.surface_end()

func fly_range(dt):
 for i in range(range_flight.size()-1,-1,-1):
  var f=range_flight[i]
  f.elapsed+=dt
  if f.elapsed>=f.duration:
   f.node.queue_free();f.trail.queue_free();range_flight.remove_at(i)
  else:range_frame(f,f.elapsed/f.duration)

func clear_range():
 for f in range_flight:
  f.node.queue_free();f.trail.queue_free()
 range_flight.clear();range_time=[-10.,-10.]

func range_hit(p,bow):
 var axis=(cam.global_position-p).normalized()
 var at=p+axis*.59+Vector3.UP*.09
 var fx_root=Node3D.new();add_child(fx_root);fx_root.position=at
 var m=garden.material("ffd070" if bow else "72ffeb","",1.3)
 var life_time=.17 if bow else .22
 var tw=fx_root.create_tween().set_parallel()
 var flash=bead(fx_root,Vector3.ZERO,.124,m)
 tw.tween_property(flash,"scale",Vector3.ONE*.008,.098)
 if bow:
  for i in (3 if battery and garden.mobile else 5):
   var normal=cam.global_basis*Vector3(cos(i*2.4),sin(i*2.4),.15).normalized()
   var sp=rod(fx_root,normal*.03,normal*.27,.016,m,.05)
   tw.tween_property(sp,"position",normal*(.38+.071*(i%3)),life_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
   tw.tween_property(sp,"scale",sp.scale*.016,life_time)
 else:
  if not range_meshes.has("ring"):
   var q=TorusMesh.new();q.inner_radius=.955;q.outer_radius=1.04;q.rings=32;q.ring_segments=5
   range_meshes.ring=q
  for i in (1 if battery and garden.mobile else 2):
   var n=range_part(fx_root,range_meshes.ring,m)
   n.basis=cam.global_basis*Basis(Vector3.RIGHT,PI*.5+i*.45)
   n.scale=Vector3.ONE*.05
   tw.tween_property(n,"scale",Vector3.ONE*(.39-i*.115),life_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
 tw.chain().tween_callback(fx_root.queue_free)
