extends RefCounted

# Keep contacts in world space. The trunk moves past a planted foot until
# the next transfer of weight. The wrist is independent of the elbow.
class Foot:
 var root:Vector3
 var bend:Vector3
 var ankle:Vector3
 var upper:float
 var lower:float
 var plant:Vector3
 var heading:float
 var from:Vector3
 var from_heading:float
 var phase=1.
 var duration=.3
 var ground_pose=Transform3D.IDENTITY
 var previous=Transform3D.IDENTITY
 var release=Transform3D.IDENTITY
 var release_time=0.
 var on_ground=false
 var lift=0.
 var up=Vector3.UP
 func _init(j):
  var side=-1. if j%2==0 else 1.
  var z=(1.02 if j<2 else -1.55)+.28*side
  root=Vector3(1.12*side,1.61,z-.06)
  bend=Vector3(1.58*side,1.015,z+(-.34 if j<2 else .31))
  ankle=Vector3(1.45*side,.39,z+.04)
  upper=root.distance_to(bend);lower=bend.distance_to(ankle)

var feet=[Foot.new(0),Foot.new(1),Foot.new(2),Foot.new(3)]
var last=Vector3.INF
var last_face=0.
var last_state=""
var generation=-1
var cadence=0.
var moving=0.
var velocity=Vector3.ZERO
var yaw_rate=0.
var reset=false
var moving_state=false
var airborne=false
const ORDER=[2,0,3,1]
var next_foot=0
var distance_left=.12
var lift_mask=0
var pace=0.

func advance(h,dt):
 var at=Vector3(h.pos.x,0.,h.pos.y)
 var distance=at.distance_to(last)
 var angle=angle_difference(last_face,h.face)
 reset=generation!=h.generation or dt>.26 or distance>1.4 or absf(angle)>.82
 airborne=h.state in ["swim","dive","land","shore","release","kill"] or h.depth>.3
 moving_state=not airborne and h.state in ["walk","flee","warn","sniff","eat","bask"]
 lift_mask=0
 if reset:
  next_foot=0;distance_left=.12;pace=0.
  velocity=Vector3.ZERO;yaw_rate=0.;moving=0.;cadence=0.
 elif moving_state:
  velocity=velocity.lerp((at-last)/maxf(.001,dt),1.-exp(-dt*15.))
  yaw_rate=lerpf(yaw_rate,clampf(angle/maxf(.001,dt),-3.15,3.15),1.-exp(-dt*14.))
  var travel=maxf(distance,absf(angle)*1.91)
  pace=maxf(velocity.length(),absf(yaw_rate)*1.91)
  if moving==0. and travel>.001:
   yaw_rate=angle/dt
   velocity=(at-last)/dt
   pace=travel/dt
  var fast=pace>1.94 or travel>1.94*dt
  var stride=1.45 if fast else 1.24
  if absf(yaw_rate)>2.26:stride=1.32
  cadence=fposmod(cadence+travel/stride,1.)
  distance_left-=travel
  var free=2
  for foot in feet:
   if foot.phase<1.:free-=1
  if distance_left<=0. and travel>.0005 and free>0:
   if fast:
    var first=next_foot%2
    if free==2:
     lift_mask=(1<<first)|(1<<(3-first))
     next_foot=1-first
     distance_left=maxf(.30,distance_left+stride*.5)
   elif feet[ORDER[next_foot]].phase>=1.:
    lift_mask=1<<ORDER[next_foot]
    next_foot=(next_foot+1)%4
    distance_left=maxf(.08,distance_left+stride*.25)
  elif pace<.18 and free==2:
   var far=.14
   for i in 4:
    var delta=feet[i].ankle.rotated(Vector3.UP,h.face)+at-feet[i].plant
    var reach=Vector2(delta.x,delta.z).length()
    if reach>far:far=reach;lift_mask=1<<i
   if lift_mask:distance_left=.11
  moving=move_toward(moving,minf(1.,travel/maxf(.001,dt)),dt*5.6)
 else:
  velocity=Vector3.ZERO;yaw_rate=0.;moving=move_toward(moving,0.,dt*6.)
 generation=h.generation;last=at;last_face=h.face

func track(foot,h,j,dt,neutral):
 var xz=Vector3(neutral.x,0.,neutral.z)

 if reset or airborne:
  foot.phase=1.;foot.plant=xz;foot.heading=h.face;foot.release_time=0.
 elif foot.phase>=1.:
  if moving_state and lift_mask&(1<<j):
   foot.phase=0.;foot.from=foot.plant;foot.from_heading=foot.heading
   foot.duration=clampf(.403-.062*pace,.121,.35)
   var predict=foot.duration+.371/maxf(1.25,pace)-dt*.75
   var yaw=clampf(yaw_rate*predict,-.65,.65)
   var aim=xz+velocity*predict+(xz-last).rotated(Vector3.UP,yaw)-(xz-last)
   foot.plant=xz+(aim-xz).limit_length(1.42)
   foot.heading=h.face+yaw
  elif not moving_state and last_state!=h.state:
   foot.plant=xz;foot.heading=h.face
 if foot.phase<1.:
  foot.phase=minf(1.,foot.phase+dt/foot.duration)
  if not moving_state:
   foot.plant=xz;foot.heading=h.face
   foot.phase=minf(1.,foot.phase+dt*2.7)
 var swing=sin(foot.phase*PI) if foot.phase<1. else 0.
 var reach=smoothstep(.02,.96,foot.phase)
 var point=foot.from.lerp(foot.plant,reach) if foot.phase<1. else foot.plant
 if not moving_state and not airborne:
  point=point.lerp(xz,smoothstep(0.,.33,h.age))
 var yaw=lerp_angle(foot.from_heading,foot.heading,reach) if foot.phase<1. else foot.heading
 var sway=(-1. if j%2==0 else 1.)*swing*.085
 point+=Vector3(sway,neutral.y,0.).rotated(Vector3.UP,yaw)
 var curl=swing*(.145+.22*cos(foot.phase*PI))
 foot.lift=.235*swing*swing+.045*swing
 foot.on_ground=foot.phase>=1. and not airborne
 foot.ground_pose=Transform3D(Basis.from_euler(Vector3(curl,yaw,0.)),point)

func target(rig,h,j,foot,trunk,t,side,dt,near):
 var neutral=rig.transform*foot.ankle
 track(foot,h,j,dt,neutral)
 var wrist=foot.ground_pose
 var lift=foot.lift
 var s=h.state
 var fore=j<2
 var striking=fore and ((j==0 and s=="left") or (j==1 and s=="right"))
 var curl=0.;var fan=0.;var lead=Vector3.ZERO
 if striking:
  var hit=h.MOVES[s][0]
  var flex=smoothstep(.19,.78,t)-smoothstep(hit-.16,hit,t)
  var high=rig.paw_lift
  var reach=smoothstep(.69,hit-.045,t)-smoothstep(hit-.045,hit+.012,t)
  # Forearm folds first. The claw hangs from the wrist until the final drive.
  lift=1.185*high
  curl=.41*flex+.084*high
  fan=.14*flex
  lead=Vector3(side*(.49*flex+.275*high),0.,-.17*flex+.53*reach+.10*high)
  foot.on_ground=t<.18 or t>=hit
 elif s=="land":
  var rise=smoothstep(.28,1.11,t)-smoothstep(1.18,1.4,t)
  lift=(.78 if fore else .31)*rise
  curl=(.34 if fore else .13)*rise
  lead=Vector3(side*.12*rise,0.,(.42 if fore else -.26)*rise)
 elif s=="eat" and j==0:
  var scrape=maxf(0.,sin(t*4.))*(smoothstep(0.,.85,t)-smoothstep(3.85,5.,t))
  lift+=.13*scrape;curl=.1*scrape;lead.z=.15*scrape
 elif s=="bite" and fore:
  var jab=smoothstep(.60,.76,t)-smoothstep(.76,.94,t)
  fan=.043*jab
 elif s=="tail":
  var swivel=smoothstep(.04,.85,t)-2.*smoothstep(.95,1.34,t)+smoothstep(1.64,2.85,t)
  fan=-side*.12*swivel
 elif s=="jet" and fore:
  fan=.054*(smoothstep(.15,.79,t)-smoothstep(2.52,3.74,t))
 if fore and h.broken&(1<<j) and moving_state:lift*=.61;curl+=.05*moving
 wrist.origin+=lead.rotated(Vector3.UP,h.face)
 wrist.basis=wrist.basis*Basis.from_euler(Vector3(curl,side*fan,side*fan*.5))
 var depth=smoothstep(.025,.77,h.depth)
 if s=="kill":depth=smoothstep(0.,1.5,t)
 if near and depth<1.:
  # Align the pad to the local slope, then enforce clearance of the digits.
  if reset or airborne or foot.phase<1. or not moving_state:foot.up=rig.transform.basis.y
  var normal=foot.up
  var slope=Basis(Quaternion(Vector3.UP,normal))
  wrist.basis=slope*wrist.basis
  var base=wrist.origin-wrist.basis*foot.ankle
  var level=-INF
  for sample in rig.soles[j]:
   var p=base+wrist.basis*sample
   level=maxf(level,h.g.height_at(p.x,p.z)-p.y)
  wrist.origin.y+=level+.041
 wrist.origin.y+=lift
 var relative=rig.transform.affine_inverse()*wrist
 if depth>0.:
  var stroke=sin(h.stride+.5*PI*j)
  var swim_pose=trunk*Transform3D(Basis.from_euler(Vector3(.57+.19*stroke,side*.15,side*.12)),foot.ankle+Vector3(.085*side,.31,-.36+.21*stroke))
  relative=relative.interpolate_with(swim_pose,depth)
 if not reset and s!=last_state and not airborne and not last_state.is_empty():
  foot.release=foot.previous;foot.release_time=.21 if s=="fall" else .13
 if foot.release_time>0.:
  foot.release_time=maxf(0.,foot.release_time-dt)
  foot.on_ground=false
  relative=relative.interpolate_with(foot.release,smoothstep(0.,.21 if s=="fall" else .13,foot.release_time))
 foot.previous=relative
 return relative

func solve(rig,h,dt,trunk,near):
 for j in 4:
  var foot=feet[j];var side=-1. if j%2==0 else 1.
  var goal=target(rig,h,j,foot,trunk,h.age,side,dt,near)
  var start=trunk*foot.root
  var ray=goal.origin-start
  # Slide the scapula a short way inside its socket at full reach.
  var reach=foot.upper+foot.lower-.014
  if ray.length_squared()>reach*reach:
   start+=(ray-ray.limit_length(reach)).limit_length(.175)
   ray=goal.origin-start
  var length=clampf(ray.length(),absf(foot.upper-foot.lower)+.01,foot.upper+foot.lower-.006)
  var axis=ray.normalized()
  # Analytic two-link solve. Pole lies behind the wrist for the forelegs
  # and forward for the hindlegs. No scale or translation of a whole limb.
  var pole=trunk.basis*Vector3(.32*side,.03,-.355 if j<2 else .32)
  var outward=(pole-axis*axis.dot(pole)).normalized()
  var along=(length*length+foot.upper*foot.upper-foot.lower*foot.lower)/(2.*length)
  var elbow=start+axis*along+outward*sqrt(maxf(0.,foot.upper*foot.upper-along*along))
  var end=start+axis*length
  var upper=Basis(Quaternion((foot.bend-foot.root).normalized(),(elbow-start).normalized()))
  var lower=Basis(Quaternion((foot.ankle-foot.bend).normalized(),(end-elbow).normalized()))
  rig.place(15+j,upper,start-upper*foot.root)
  rig.place(19+j,lower,elbow-lower*foot.bend)
  rig.place(1+j,goal.basis,end-goal.basis*foot.ankle)
 last_state=h.state


