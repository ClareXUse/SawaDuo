extends Node3D
# Immutable indexed surfaces. A vertex stores a path id, strand and section,
# not a world position. Both players share the templates, even during overlap.
const SOUND=preload("TideSound.gd")
const WATER=preload("tide.gdshader")
const CREST=0
const FEED=1
const BOLT=2
const BREAK=3
const SPRAY=4
const MISS=5
var g
var me
var audio=[[],[]]
var events=[]
var lamps=[]
var watt=[0.,0.]
var focus=[Vector3.ZERO,Vector3.ZERO]
var extent=[0.,0.]
var layers=15 # crest / threads and spray / surface / local light
var gems=[[],[]]
var lit=[false,false]
var templates=[[],[]]
var pool=[]
var used=0
var busy=false
var primed=false
var lite=0
var noise=[]
var verts=PackedVector3Array()
var uv=PackedVector2Array()
var section=PackedVector2Array()
var randoms=PackedColorArray()
var indices=PackedInt32Array()
var tributaries=PackedVector4Array()

func setup(game):
 g=game;me=int(g.phone)
 for clip in SOUND.CLIPS:
  var stream=AudioStreamOggVorbis.load_from_buffer(Marshalls.base64_to_raw(clip))
  for i in 2:
   var player=AudioStreamPlayer.new();add_child(player)
   player.stream=stream;player.max_polyphony=2;audio[i].append(player)
 for i in 2:
  var lamp=OmniLight3D.new();add_child(lamp);lamp.hide()
  lamp.light_color=Color("47ffed");lamp.omni_range=1.12;lamp.shadow_enabled=false
  lamps.append(lamp)
 var rng=RandomNumberGenerator.new();rng.seed=13475
 for j in 72:noise.append(Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
 tributaries.resize(5)
 for level in [1] if g.phone else [0,1]:build(level)
 noise.clear()
 for j in 12:
  var node=MeshInstance3D.new()
  var mat=ShaderMaterial.new();mat.shader=WATER;mat.render_priority=3
  node.material_override=mat;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  if g.phone:node.layers=2 # Omit the duplicate geometry pass in the small reflection view.
  mat.set_shader_parameter(&"layers",layers)
  node.hide();add_child(node);pool.append(node)

func build(level):
 for mode in 6:
  match mode:
   CREST:
    for j in (5 if level else 8):
     tube(0,j,29 if level else 51,(6 if level else 9) if j<2 else 3)
    for j in (25 if level else 59):billboard(1,j)
    for j in 3:billboard(2,j)
   FEED:
    for j in (3 if level else 5):
     tube(3,j,12 if level else 16,3)
     for k in 3:billboard(4,3*j+k)
     tube(5,j,16 if level else 22,3)
   BOLT:
    tube(6,0,12 if level else 16,6 if level else 8)
    for j in 3:tube(7,j,11 if level else 15,3)
    for j in 2:billboard(8,j)
    tube(5,6,17 if level else 25,3)
   BREAK:billboard(8,2);billboard(8,3)
   SPRAY:
    for j in (5 if level else 8):tube(9,j,12 if level else 18,5 if j<3 else 3)
    for j in 3:tube(5,7+j,20 if level else 34,3)
    for j in (31 if level else 68):billboard(10,j)
    billboard(8,4);billboard(8,5)
   MISS:
    for j in 9:billboard(11,j)
  var data=[]
  data.resize(Mesh.ARRAY_MAX)
  data[Mesh.ARRAY_VERTEX]=verts;data[Mesh.ARRAY_TEX_UV]=uv
  data[Mesh.ARRAY_TEX_UV2]=section;data[Mesh.ARRAY_COLOR]=randoms;data[Mesh.ARRAY_INDEX]=indices
  var mesh=ArrayMesh.new()
  mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
  var extent=[.78,3.8,3.2,.62,3.1,.75][mode]
  mesh.custom_aabb=AABB(-Vector3.ONE*extent,Vector3.ONE*extent*2.)
  templates[level].append(mesh)
  verts.clear();uv.clear();section.clear();randoms.clear();indices.clear()

func quad(a:int,b:int,c:int,d:int):
 indices.append(a);indices.append(b);indices.append(c)
 indices.append(c);indices.append(d);indices.append(a)

func billboard(kind,j):
 var idx=verts.size()
 for d in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
  verts.append(Vector3(kind,j,0.));section.append(Vector2.ZERO)
  uv.append(d);randoms.append(noise[j])
 quad(idx,idx+1,idx+2,idx+3)

func tube(kind,j,steps,sides):
 for a in steps+1:
  var idx=verts.size()
  for b in sides+1:
   var turn=float(b)/sides
   verts.append(Vector3(kind,j,0.))
   section.append(Vector2.from_angle(TAU*turn))
   uv.append(Vector2(float(a)/steps,turn));randoms.append(noise[j])
   if a and b:quad(idx+b-sides-2,idx+b-1,idx+b,idx+b-sides-1)

func sound(i,k,gain):
 var dist=0. if i==me else g.body.position.distance_to(g.friend.position)
 if dist>24.:return
 var player=audio[i][k]
 player.volume_db=[-7.,-6.,-4.,-4.,-6.][k]+linear_to_db(gain)-(0. if i==me else 4.+dist*.72)
 player.play()

func stop_gather(i):
 audio[i][1].stop()

func fire(i,p,q):
 sound(i,3,.57+.43*q)
 events.append([i,p,g.clock,q,-1,Vector3.ZERO])

func contact(s,p,result):
 if result:sound(s.i,4,.55+.45*s.q)
 events.append([s.i,p,g.clock,s.q,result,s.dir])

func reset():
 events.clear()
 for group in audio:
  for player in group:player.stop()
 for lamp in lamps:lamp.hide()
 for i in 2:glaze(i,0.)
 for node in pool:node.hide()
 used=0;busy=false

func glaze(i,value):
 if value<=0. and not lit[i]:return
 lit[i]=value>0.
 if not gems[i]:
  var items=[g.tools[int(i!=me)][0]]
  if i==me:items.append(g.near_range[0])
  for item in items:
   var core=item.get_node("Jade")
   var mat=core.get_active_material(0).duplicate()
   core.material_override=mat;gems[i].append(mat)
 for mat in gems[i]:
  mat.set_shader_parameter("tide",value)
  mat.set_shader_parameter("beat",g.clock)

func light(i,p,power,reach):
 if not layers&8 or power<.01:return
 if watt[i]>power:return
 if g.phone and i!=me and g.cam.position.distance_squared_to(p)>64.:return
 watt[i]=power;focus[i]=p;extent[i]=reach

func surface(p):
 if absf(p.x)<4.8 and absf(p.z)<8.34 and g.height_at(p.x,p.z)<-.17:return -.076
 if absf(p.x-1.)<2.98 and absf(p.x-1.)>1.1 and absf(p.z-17.)<2.:return -.052
 if p.z>50. and p.z<62.:
  var field=g.garden.wild
  if field.bank(p.x,p.z)<2.12 and field.floor_at(p.x,p.z)<.05:return field.WATER+.032
 return -INF

func water_data(p):
 var level=surface(p)
 if not is_finite(level):return Vector2(g.height_at(p.x,p.z)-p.y+.023,0.)
 # Limit the expanding rings to the nearby bank. No per-vertex terrain queries.
 var r=2.
 if p.z>50.:r=2.12-g.garden.wild.bank(p.x,p.z)
 elif p.z>10.:r=minf(2.-absf(p.z-17.),minf(absf(p.x-1.)-1.1,2.98-absf(p.x-1.)))
 else:r=minf(8.34-absf(p.z),minf(4.8+p.x,4.2-p.x))
 return Vector2(level-p.y,maxf(0.,r))

func submit(id,p,age,q,extra=0.):
 var node=pool[used]
 used+=1
 var mesh=templates[lite][id]
 if node.mesh!=mesh:node.mesh=mesh
 node.position=p
 if not node.visible:node.show()
 var mat=node.material_override
 mat.set_shader_parameter(&"timing",Vector4(age,q,extra,g.clock))
 if layers!=15 or mat.get_meta(&"inspect",false):
  mat.set_shader_parameter(&"layers",layers);mat.set_meta(&"inspect",layers!=15)
 return mat

func prime():
 # Draw two degenerate quads during scene setup. This pays the driver
 # compilation cost before the first player presses attack.
 primed=true
 var node=pool[-1]
 node.mesh=templates[int(g.phone)][BREAK]
 node.material_override.set_shader_parameter(&"timing",Vector4(.18,0.,0.,0.))
 node.position=g.cam.position-g.cam.global_basis.z
 node.show()
 RenderingServer.frame_post_draw.connect(node.hide,CONNECT_ONE_SHOT)

func render(tide):
 if not primed and DisplayServer.get_name()!="headless":prime()
 if not busy and not events and not tide.flights and not tide.hand[0] and not tide.hand[1]:return
 var old=used;used=0
 watt[0]=0.;watt[1]=0.
 lite=int(g.phone or (not tide.hand[0].is_empty() and not tide.hand[1].is_empty()) or events.size()>1)
 for i in 2:
  var s=tide.hand[i]
  if not s or (i!=me and g.cam.position.distance_squared_to(g.friend.position)>625.):
   glaze(i,0.);continue
  var age=g.clock-s.start
  var q=clampf((age-.18)/1.32,0.,1.)
  var snap=smoothstep(0.,.08,g.clock-s.release) if s.release>=0. else 0.
  var close=i==me and g.first_person
  var center=tide.jade(i)
  var basis=g.cam.global_basis if close else Basis(Vector3.UP,(g.own if i==me else g.pal).rotation.y-PI)
  var pulse=exp(-pow((age-1.51)/.058,2.)) if s.full else 0.
  glaze(i,minf(1.,q+.14))
  var size=(.35+1.04*smoothstep(.29,1.42,age)-.21*smoothstep(1.42,1.5,age))*(1.-.76*snap)
  size*=1.+.031*sin(maxf(0.,age-1.5)*TAU/.9)
  if not close:size*=1.68
  var fade=smoothstep(.16,.68,age)*(1.-snap)
  light(i,center,.085+.34*fade+.28*pulse,.58+.53*q)
  var mat=submit(CREST,center,age,q,snap)
  mat.set_shader_parameter(&"frame",basis)
  mat.set_shader_parameter(&"curl",Vector4(size,fade,pulse,.066 if close else .092))
  if age>.17 and age<1.48 and layers&2:
   var base=g.fight.point(i)
   for j in (3 if lite else 5):
    var start=base+basis.x*(.17+j*.196)-basis.z*(1.44+j*.204)
    var data=water_data(start)
    start.y+=data.x
    var off=start-center
    tributaries[j]=Vector4(off.x,off.y,off.z,data.y if absf(start.y-base.y)<1.25 else -1.)
   mat=submit(FEED,center,age,q,snap)
   mat.set_shader_parameter(&"frame",basis)
   mat.set_shader_parameter(&"source",tributaries)
 for s in tide.flights:
  if s.dist>=10.5 or g.cam.position.distance_squared_to(s.p)>1600.:continue
  var offset=s.muzzle-s.src
  var p=s.p+offset*(1.-smoothstep(.0,2.6,s.dist))
  var mat=submit(BOLT,p,maxf(0.,g.clock-s.start),s.q,s.dist)
  mat.set_shader_parameter(&"axis",s.dir)
  mat.set_shader_parameter(&"offset",offset)
  mat.set_shader_parameter(&"level",water_data(p))
  light(s.i,p,.85*(.51+.49*s.q),1.3)
 for j in range(events.size()-1,-1,-1):
  var e=events[j];var t=g.clock-e[2]
  if t>(.85 if e[4]>0 else .18):
   events.remove_at(j);continue
  if g.cam.position.distance_squared_to(e[1])>1600. or used>=pool.size():continue
  var fade=1.-smoothstep(.0,.154,t)
  if e[4]<0:
   submit(BREAK,e[1],t,e[3]);light(e[0],e[1],1.37*fade,.94)
  else:
   var mat=submit(SPRAY if e[4] else MISS,e[1],t,e[3])
   mat.set_shader_parameter(&"axis",e[5])
   mat.set_shader_parameter(&"level",water_data(e[1]))
   if e[4]:light(e[0],e[1],2.12*fade*(.49+.51*e[3]),2.1)
 for j in range(used,old):pool[j].hide()
 for i in 2:
  var lamp=lamps[i]
  if watt[i]>0.:
   lamp.position=focus[i];lamp.omni_range=extent[i];lamp.light_energy=watt[i]
   if not lamp.visible:lamp.show()
  elif lamp.visible:lamp.hide()
 busy=used>0
