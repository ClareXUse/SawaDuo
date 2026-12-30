extends Node3D
var paws=[]
var tail
var head
var chest=Node3D.new()
var offhand
var arm
var robe:Color
func part(pos,dim,c,par=self,cone=false):
 var a=MeshInstance3D.new()
 if cone:
  var v=CylinderMesh.new();v.top_radius=.04;v.bottom_radius=.5;v.height=1;v.radial_segments=8;a.mesh=v
 else:
  var v=SphereMesh.new();v.radial_segments=16;v.rings=10;a.mesh=v
 var m=StandardMaterial3D.new();m.albedo_color=Color(c);m.roughness=.81
 a.material_override=m;a.scale=dim;a.position=pos;par.add_child(a)
 return a
func build(i):
 var fur=Color("eb7939") if i==0 else Color("c4d5e0")
 robe=Color("1c6475") if i==0 else Color("af3e48")
 var cream=Color("fff2d4")
 var black=Color("281d22")
 head=Node3D.new();add_child(head);head.position.y=.99
 part(Vector3.ZERO,Vector3(.71,.59,.6),fur,head)
 for j in [-1,1]:
  part(Vector3(j*.22,.285,0),Vector3(.26,.33,.23),fur,head,true).rotation.z=-j*.23
  part(Vector3(j*.22,.28,.067),Vector3(.16,.24,.13),"63322e",head,true).rotation.z=-j*.23
  part(Vector3(j*.124,.014,.28),Vector3(.059,.092,.052),black,head)
  part(Vector3(j*.092,-.094,.225),Vector3(.285,.186,.174),cream,head)
  var a=Node3D.new();add_child(a);a.position=Vector3(j*.22,.686,0)
  part(Vector3(0,-.115,0),Vector3(.185,.292,.23),robe,a)
  part(Vector3(0,-.232,0),Vector3(.13,.14,.13),fur,a);a.rotation.z=.22*j
  if j==1:arm=a
  else:offhand=a
  paws.append(part(Vector3(.105*j,.123,.03),Vector3(.16,.246,.209),black))
 part(Vector3(0,-.059,.317),Vector3(.083,.064,.055),black,head)
 part(Vector3(0,.505,0),Vector3(.49,.647,.44),robe)
 part(Vector3(0,.49,0),Vector3(.51,.16,.46),"e5ac46")
 part(Vector3(0,.775,0),Vector3(.49,.112,.47),cream)
 tail=Node3D.new();add_child(tail);tail.position=Vector3(0,.28,-.12)
 part(Vector3(0,.116,-.242),Vector3(.234,.25,.55),fur,tail).rotation.x=.46
 part(Vector3(0,.245,-.466),Vector3(.184,.21,.26),cream,tail).rotation.x=.58
 add_child(chest)
 for child in get_children():
  if child!=chest and child not in paws:child.reparent(chest,false)
 var disk=CylinderMesh.new();disk.top_radius=.29;disk.bottom_radius=.29;disk.height=.006
 var sh=MeshInstance3D.new();sh.mesh=disk;var mat=StandardMaterial3D.new();mat.transparency=1;mat.albedo_color=Color(0,0,0,.26);sh.material_override=mat;sh.position.y=.018;add_child(sh)
var phase=0.
var gait=0.
var run=0.
var airborne=0.
var landing=1.
var in_air=false
var breathing=0.
var waving=false
var lean=0.
func move_pose(delta,height,wave,t,dt):
 var travel=Vector2(delta.x,delta.z).length()
 var speed=minf(travel/dt,11.) if travel<.5 else 0.
 var air=height>.025
 if in_air and not air:landing=0.
 in_air=air
 landing+=dt
 airborne=move_toward(airborne,float(air),dt*10.)
 var blend=1.-exp(-dt*19.)
 run=lerpf(run,smoothstep(2.,5.,speed),blend)
 gait=lerpf(gait,smoothstep(.05,1.5,speed)*(1.-airborne),blend)
 lean=lerpf(lean,smoothstep(4.,10.,speed),blend)
 if not air:phase=fmod(phase+TAU*minf(speed,5.)*dt/(.83+.49*run),TAU)
 breathing=sin(t*2.)
 waving=wave
 head.position.y=1.+.011*breathing
 head.rotation.x=0.;tail.rotation.x=0.
 head.rotation.z=.035*breathing
 tail.rotation.y=.29*cos(t*3.)+.19*gait*sin(phase-.7)
 arm.rotation.z=.22 if not wave else 2.48+.45*sin(17*t)

# Applied after the guard pose so attack footwork takes precedence.
func apply_gait():
 var bounce=sin(landing*29.)*exp(-landing*13.)
 var swing=sin(phase)*gait
 var bob=absf(cos(phase))*gait
 chest.position.y+=bob*(.036+.026*run)-.139*bounce
 chest.rotation.x+=.08*gait+.09*run+.21*lean+.19*bounce
 chest.rotation.z+=.055*swing
 head.rotation.x=-chest.rotation.x*.64
 tail.rotation.x=.13*gait*sin(phase*2.-.65)+.32*airborne-.31*bounce
 offhand.rotation.x=-.55*swing-.48*airborne
 if not waving:arm.rotation.x+=.31*swing
 for i in 2:
  var side=2*i-1
  var lift=maxf(0.,side*cos(phase))*gait
  paws[i].position.z=.03+side*(swing*(.135+.075*run)+.10*airborne)
  paws[i].position.y+=lift*(.084+.049*run)+airborne*(.086+.043*side)

