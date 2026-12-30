extends Skeleton3D
var poses=[]
var close_mesh
var field_mesh
var model

func build(mobile):
 prepare_contacts()
 # Packed Godot arrays were prepared offline, including the skin weights.
 var f=FileAccess.open("res://dusk_assets/reed.bin",FileAccess.READ)
 var offset=f.get_32()
 if not mobile:close_mesh=read_mesh(f)
 f.seek(offset)
 field_mesh=read_mesh(f)
 model=MeshInstance3D.new();model.mesh=field_mesh if mobile else close_mesh
 var mat=StandardMaterial3D.new();mat.vertex_color_use_as_albedo=true;mat.roughness=.71
 model.material_override=mat
 var skin=Skin.new()
 for i in 23:
  add_bone("reed%d"%i);skin.add_bind(i,Transform3D.IDENTITY);poses.append(Transform3D.IDENTITY)
 model.skin=skin;model.skeleton=NodePath("..");model.extra_cull_margin=3.;add_child(model)
 if mobile:model.layers=2
 else:
  # Shadow cascades don't need another copy of every small scale.
  var shadow=MeshInstance3D.new()
  shadow.mesh=field_mesh;shadow.skin=skin;shadow.skeleton=NodePath("..")
  shadow.extra_cull_margin=3.;shadow.material_override=mat
  shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
  model.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(shadow)

func read_mesh(f):
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,f.get_var(false))
 return mesh

func distance_detail(distance):
 if close_mesh:
  if distance>18. and model.mesh!=field_mesh:model.mesh=field_mesh
  elif distance<15. and model.mesh!=close_mesh:model.mesh=close_mesh

func joint(i,parent,pivot,angles,offset=Vector3.ZERO):
 var basis_local=Basis.from_euler(angles)
 var t=parent*Transform3D(basis_local,pivot-basis_local*pivot+offset)
 poses[i]=t
 set_bone_pose_rotation(i,t.basis.get_rotation_quaternion())
 set_bone_pose_position(i,t.origin)
 return t

# The animated paw and terrain constraint must release on the same frame.
var paw_lift=0.
var struck_from=Transform3D.IDENTITY

var gait=preload("ReedFeet.gd").new()
func place(i,orientation,offset):
 poses[i]=Transform3D(orientation,offset)
 set_bone_pose_rotation(i,orientation.get_rotation_quaternion())
 set_bone_pose_position(i,offset)

func pose(h,dt,near=true):
 gait.advance(h,dt)
 var s=h.state;var t=h.age;var u=h.g.clock;var phase=h.stride
 var air=sin(u*2.45)
 var swim=h.depth
 var walk=gait.moving
 phase=gait.cadence*TAU
 var dead=smoothstep(0.,2.4,t) if s=="kill" else 0.
 var fall=maxf(dead,smoothstep(0.,.32,t)-smoothstep(2.35,3.,t) if s=="fall" else 0.)
 var rest=sin(PI*clampf(t/4.,0,1)) if s=="rest" else 0.
 var struggle=sin(t*15.) if s=="net" else 0.
 var eat=(smoothstep(0.,.85,t)-smoothstep(3.85,5.,t)) if s=="eat" else 0.
 var nose=sin(PI*minf(1.,t*.5)) if s=="sniff" else 0.
 var warning=smoothstep(.0,.6,t) if s=="warn" else 0.
 if s=="bask":rest=smoothstep(.0,1.,t)-smoothstep(7.,8.,t)
 var lunge=.53*sin(PI*minf(1.,t/2.5)) if s=="shore" else 0.
 var side=-1. if s=="left" else 1.
 var palm=s=="left" or s=="right"
 var load_back=0.;var press=0.;var counter=0.;var sweep=0.
 var snap=0.;var draw=0.;var open=0.;var spout=0.;var recoil=0.
 var pitch=0.;var turn=0.;var roll=0.;var shift=Vector3.ZERO
 var neck_pitch=0.;var neck_push=0.;var brace=0.
 paw_lift=0.
 if palm:
  var hit=h.MOVES[s][0]
  var drive=clampf((t-hit+.19)/.19,0.,1.)
  var rise=smoothstep(.18,1.08,t)
  paw_lift=rise-drive*drive*(2.-drive)
  load_back=smoothstep(.0,.27,t)-smoothstep(.28,.82,t)
  var coil=smoothstep(.13,1.13,t)-smoothstep(hit-.21,hit+.035,t)
  var weight=smoothstep(hit-.105,hit+.125,t)-smoothstep(hit+.55,hit+1.9,t)
  var settle=smoothstep(hit+.10,hit+.275,t)-smoothstep(hit+.28,hit+.63,t)
  press=weight-.22*settle
  pitch=.056*load_back-.09*coil+.125*press
  roll=side*(.185*coil-.093*press)
  turn=side*(-.105*coil+.06*press)
  shift=Vector3(-side*.135*coil,-.118*load_back+.048*coil-.12*press,-.155*coil+.195*press)
  neck_pitch=.064*coil+.077*(smoothstep(hit,hit+.175,t)-smoothstep(hit+.21,hit+.83,t))
  counter=side*(.172*coil-.123*(smoothstep(hit-.04,hit+.21,t)-smoothstep(hit+.34,hit+1.45,t)))
  brace=maxf(load_back,maxf(coil,weight))
 elif s=="bite":
  var hit=h.MOVES[s][0]
  draw=smoothstep(.02,.54,t)-smoothstep(.64,hit,t)
  snap=smoothstep(.64,hit+.015,t)-smoothstep(.99,1.99,t)
  open=smoothstep(.1,.59,t)-smoothstep(.685,hit,t)
  pitch=-.06*draw+.081*snap
  shift=Vector3(0.,-.085*draw,-.18*draw+.34*snap)
  neck_push=.51*snap-.215*draw
  neck_pitch=.095*snap-.11*(smoothstep(hit,hit+.068,t)-smoothstep(hit+.07,hit+.33,t))
  brace=maxf(draw,snap)
 elif s=="tail":
  var hit=h.MOVES[s][0]
  sweep=smoothstep(.04,.81,t)-2.*smoothstep(hit-.14,hit+.23,t)+smoothstep(1.58,2.82,t)
  turn=-.222*sweep
  roll=-.089*sweep
  brace=smoothstep(0.,.6,t)-smoothstep(1.54,2.81,t)
  shift.y=-.085*brace
 elif s=="jet":
  var hit=h.MOVES[s][0]
  spout=smoothstep(.05,1.29,t)-smoothstep(2.22,3.68,t)
  recoil=smoothstep(hit,hit+.095,t)-smoothstep(hit+.15,hit+.53,t)
  var send=smoothstep(1.39,hit,t)-smoothstep(2.18,3.24,t)
  open=spout
  pitch=-.074*spout+.103*send-.052*recoil
  shift=Vector3(0.,.08*spout-.13*send,-.13*spout+.27*send-.23*recoil)
  neck_push=.24*send-.17*recoil
  neck_pitch=.133*send-.093*recoil+.018*sin((t-hit)*22.)*send
  brace=spout
 elif s=="land":
  var hit=h.MOVES[s][0]
  lunge=smoothstep(.37,1.17,t)-smoothstep(1.2,hit,t)
  press=smoothstep(hit-.064,hit+.136,t)-smoothstep(1.99,3.54,t)
  pitch=.157*press
  shift=Vector3(0.,.075*lunge-.14*press,.21*press)
  neck_pitch=.086*(smoothstep(hit,hit+.21,t)-smoothstep(hit+.22,hit+.67,t))
  brace=press
 elif s=="fall":
  var buckle=smoothstep(.035,.34,t)-smoothstep(.38,.64,t)
  shift.y=-.135*buckle
  pitch=.09*buckle;roll=.065*buckle
  neck_pitch=.14*(smoothstep(.15,.44,t)-smoothstep(.44,.92,t))
 elif s=="rest":
  shift.y=.053*sin(t*4.9)*rest
  neck_pitch=.067*sin(t*4.9-.82)*rest

 if h.g.story.opening():
  var clock=h.g.story.age
  var up=smoothstep(2.47,3.62,clock)-smoothstep(3.63,3.96,clock)
  var shove=smoothstep(3.44,4.12,clock)-smoothstep(4.26,5.32,clock)
  var sniff=smoothstep(4.45,5.22,clock)-smoothstep(5.38,6.22,clock)
  nose=0.;paw_lift=up;load_back=up*.56
  press=shove;lunge=.38*shove;open=.54*shove+.17*sniff
  neck_pitch=-.10*up+.18*shove+.245*sniff+.024*sin(clock*16.)
  neck_push=.28*shove+.16*sniff
  roll=.105*up-.068*shove;pitch=-.088*shove
  turn=clampf(-h.g.story.PLOTS[h.g.story.site].x*.13,-.22,.22)*sniff
  shift.y=.17*up-.15*sniff
 air*=1.-.84*brace
 var angles=Vector3(.04*air+.035*fall-.19*lunge+pitch,turn+.07*struggle,.056*sin(phase)*walk+fall*(.14+dead*1.07)+roll)
 shift.y+=.045*air+.062*walk*cos(phase*2.)-.045*fall-.05*rest-.08*eat+.28*lunge
 shift.x+=walk*.103*sin(phase-.64)
 angles.y+=.077*walk*sin(phase+.46)
 angles.x+=.031*walk*cos(phase*2.-.68)
 if s=="fall" and gait.last_state in ["left","right","jet","land"]:
  struck_from=poses[0]
 var trunk=joint(0,Transform3D.IDENTITY,Vector3(0,1.2,0),angles,shift)
 if s=="fall" and t<.27:
  trunk=struck_from.interpolate_with(trunk,smoothstep(0.,.27,t))
  place(0,trunk.basis,trunk.origin)
 if near:belly_contact(h)
 gait.solve(self,h,dt,trunk,near)
 var chain=trunk
 for j in 4:
  var wave=counter*(1.-.14*j)
  if s=="tail":
   var a=t-.052*j
   var lash=smoothstep(.04,.81,a)-2.*smoothstep(.965,1.36,a)+smoothstep(1.48,2.71,a)
   wave=lash*(.54-.057*j)
  var drag=0.
  if s=="land":drag=.092*(smoothstep(.67,1.25,t)-smoothstep(1.41+.065*j,1.78+.065*j,t))
  chain=joint(5+j,chain,Vector3(0,1.,-1.84-j*1.02),Vector3(.03*sin(u*3.-j)+drag+(.35 if j==3 and h.broken&4 else 0.),(.055+.14*swim)*sin(u*(2.+swim*3.)-.84*j)+wave,.09*struggle))
 var neck=joint(9,trunk,Vector3(0,1.59,1.63),Vector3(.12*rest+.116*fall+.19*nose+eat*(.31+.022*sin(t*6.))-.14*warning-.2*open+neck_pitch+.04*air,.32*sweep+.06*sin(u*1.6)+.09*eat*sin(t*2.4)+h.attention+.23*struggle,-roll*.33),Vector3(0,0,neck_push))
 joint(10,neck,Vector3(0,1.295,1.63),Vector3(.079+.36*open+.065*eat+.08*warning+.05*air+.07*rest,0,0))
 for j in 2:
  var d=j*2-1
  joint(11+j,neck,Vector3(1.18*d,1.59,1.63),Vector3(0,-d*(.08*air+.59*spout+.34*warning-.11*eat-.29*fall),d*(.21 if h.broken&8 else 0.)))
  joint(13+j,neck,Vector3(1.*d,1.8,2.5),Vector3(0,.029*sin(u*2.),0))

# Probe the sole, toe tips and tail edge in world space after skeletal animation.

func clearance(h,bone,samples):
 var xf=transform*poses[bone]
 var lift=-INF
 for v in samples:
  var p=xf*v
  lift=maxf(lift,h.g.height_at(p.x,p.z)+.026-p.y)
 return lift

func raise_joint(bone,distance):
 var xf=poses[bone]
 xf.origin+=transform.basis.inverse()*Vector3.UP*distance
 poses[bone]=xf;set_bone_pose_position(bone,xf.origin)

var soles=[]
var tail_edges=[]
func prepare_contacts():
 for j in 4:
  var side=-1. if j%2==0 else 1.
  var z=(1.02 if j<2 else -1.55)+.28*side
  var foot=Vector3(1.215*side,.008,z)
  var samples=[]
  for pad in [Vector3(.26,0,.33),Vector3(.65,.02,1.20),Vector3(-.12,.02,1.20),Vector3(.27,.005,1.38),Vector3(.26,.086,-.12)]:
   pad.x*=side;samples.append(foot+pad.rotated(Vector3.UP,side*.32))
  for pad in [Vector3(1.03,.033,.82),Vector3(.91,.023,1.12),Vector3(.13,.027,1.27),Vector3(-.17,.05,.59),Vector3(.73,.065,.19)]:
   pad.x*=side;samples.append(foot+pad)
  samples.append(foot+Vector3(.57*side,-.004,.14))
  if j>=2:
   samples.append(foot+Vector3(.825*side,-.046,.4))
   samples.append(foot+Vector3(.08*side,.04,-.11))
  else:samples.append(foot+Vector3(.81*side,.03,1.144))
  soles.append(samples)
 for j in 4:
  var z=-2.61-j*1.03
  var y=[.28,.12,.14,.06][j]
  var edge=[Vector3(0,y,z),Vector3(.57,y+.09,z-.16),Vector3(-.57,y+.09,z-.16),Vector3(0,y,z-.57)]
  if j>=2:edge.append_array([Vector3(1.21,.125,-5.37),Vector3(-1.21,.125,-5.37),Vector3(0,.028,-6.29),Vector3(-.67,.11,-6.13),Vector3(.67,.11,-6.13),Vector3(1.,.024,-5.81),Vector3(-1.,.024,-5.81),Vector3(1.21,.16,-4.68),Vector3(-1.21,.16,-4.68)])
  tail_edges.append(edge)

func belly_contact(h):
 var weight=1.-smoothstep(.02,.82,h.depth)
 if weight<=0.:return
 var belly=clearance(h,0,[Vector3(0,.1,0),Vector3(0,.12,-.82),Vector3(0,.18,-1.48),Vector3(0,.13,.76),Vector3(.75,.3,0),Vector3(-.75,.3,0),Vector3(.39,.214,.98),Vector3(-.39,.214,.98)])
 if belly>0.:position.y+=minf(.45,belly)*weight

func contact(h):
 var weight=1.-smoothstep(.02,.82,h.depth)
 if weight<=0.:return
 var trail=0.
 for j in 4:
  var lift=clearance(h,5+j,tail_edges[j])
  trail=maxf(trail*.58,lift+(.075 if j>=2 else .045))
  raise_joint(5+j,weight*minf(2.08,trail))
 var chin=clearance(h,10,[Vector3(0,.79,3.92),Vector3(-.82,.77,3.19),Vector3(.82,.77,3.19)])
 for j in 2:
  chin=maxf(chin,clearance(h,11+j,[Vector3((j*2-1)*1.97,.74,1.29)]))
 if chin>0.:
  for j in range(9,15):raise_joint(j,weight*minf(.6,chin))



