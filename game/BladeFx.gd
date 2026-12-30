extends Node3D
# One transient mesh per player, no particle scene or per-hit audio allocation.
const JADE=Color("38eec4")
const GOLD=Color("ffa531")
const EDGE=Color("fffacb")
var g
var batches=[]
var sounds=[]
var old=["",""]
var times=[0.,0.]
var anchors=[Vector3.ZERO,Vector3.ZERO]
var headings=[0.,0.]
var mesh:ImmediateMesh
var close_view=false
var wet=false
var low=false
var n=0
var alpha=1.
var floor_y=0.
var volume=0.

func setup(game):
 g=game
 var mat=StandardMaterial3D.new()
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 mat.vertex_color_use_as_albedo=true;mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mat.render_priority=2
 for i in 2:
  var inst=MeshInstance3D.new();inst.mesh=ImmediateMesh.new()
  inst.material_override=mat;inst.layers=2;inst.cast_shadow=0
  add_child(inst);batches.append(inst)
 var rng=RandomNumberGenerator.new();rng.seed=24112
 for j in 6:
  var player=AudioStreamPlayer.new();player.max_polyphony=3
  var wave_file=AudioStreamWAV.new()
  wave_file.format=AudioStreamWAV.FORMAT_16_BITS;wave_file.mix_rate=22050
  var data=PackedByteArray()
  var length=[.16,.18,.17,.41,.61,.72][j]
  var count=roundi(length*22050);data.resize(count*2)
  var air=0.;var slow=0.
  for k in count:
   var t=k/22050.;var u=t/length
   var noise=rng.randf_range(-1.,1.)
   air=lerpf(air,noise,.32);slow=lerpf(slow,air,.078)
   var wave=0.
   match j:
    0,3:wave=(air-slow+slow*1.4)*sin(PI*pow(u,.68))*(.64 if j==0 else 1.58)
    1:wave=(noise*.57+sin(t*6480.)*.48)*exp(-t*84.)+(sin(t*(1250.-t*1560.))*.63+air*.54)*exp(-t*25.)
    2:wave=(sin(4200.*t)*.52+sin(9760.*t)*.16)*exp(-t*28.)+noise*.58*exp(-t*113.)
    4:wave=(sin(t*(635.-216.*t))*.78+slow*1.5)*exp(-t*6.)+(noise*.5+air)*exp(-t*28.)
    5:wave=(slow*1.1+air*.31+sin(t*(620.+t*440.))*.112)*sin(PI*u*u)
   data.encode_s16(k*2,int(clampf(wave*minf(t*1100.,1.)*minf(1.,(1.-u)*8.),-1.,1.)*30500))
  wave_file.data=data;player.stream=wave_file;add_child(player);sounds.append(player)

func sound(i,pitch=1.,gain=0.):
 var p=sounds[i]
 p.pitch_scale=pitch;p.volume_db=[-9.,-7.,-10.,-7.,-5.,-8.][i]+gain;p.play()

func render():
 for i in 2:
  var key=g.action if i==0 else g.their_move
  var t=g.age if i==0 else g.their_age
  if not i and g.flow.charging:key="C";t=g.flow.pose_time()
  var p=g.body.position if i==0 else g.friend.position
  var inst=batches[i]
  if g.paused or (i and (not g.have or p.distance_squared_to(g.body.position)>625.)):key=""
  var special=key.begins_with("F")
  if key=="" or (not special and key!="C"):
   old[i]="";inst.hide();continue
  var prev=times[i]
  if old[i]!=key or t<prev-.18:
   prev=-.01;anchors[i]=p;headings[i]=g.attack_dir if not i else g.frot-PI
   if not i:anchors[i]=g.flow.origin
  old[i]=key;times[i]=t
  close_view=g.first_person and not i
  low=g.phone or i==1
  alpha=.52 if close_view else (.78 if i else 1.)
  inst.position=anchors[i] if special else p
  inst.rotation.y=headings[i] if special else (g.frot-PI if i else g.yaw)
  wet=inst.position.y<-.18
  floor_y=maxf(.08,-inst.position.y+.02) if wet else .08
  volume=-clampf(p.distance_to(g.body.position)*1.1,0.,27.) if i else 0.
  mesh=inst.mesh;mesh.clear_surfaces();n=0
  mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
  if not close_view:
   var offset=p-inst.position
   offset=offset.rotated(Vector3.UP,-inst.rotation.y)
   ward(offset,g.clock)
  match key:
   "C":charge(t)
   "F1":
    if prev<.09 and t>=.09:sound(3,1.42,volume)
    line_cut(t)
   "F2":
    if prev<.14 and t>=.14:sound(3,1.1,volume)
    if prev<.52 and t>=.52:sound(3,.91,volume)
    sweep(t-.22,4.4,1,.25)
    sweep(t-.60,5.6,-1,.61)
   "F3":
    if prev<.31 and t>=.31:sound(3,.88,volume)
    if prev<.96 and t>=.96:sound(3,.77,volume)
    if prev<1.21 and t>=1.21:sound(5,1.,volume)
    if prev<1.94 and t>=1.94:sound(4,.92,volume)
    if prev<2.14 and t>=2.14:
     g.punch=maxf(g.punch,.26*clampf(1.+volume/17.,0.,1.));g.kick_age=0.
    if t<.34:charge(1.58+t)
    sweep(t-.42,5.,1,.15)
    sweep(t-1.05,7.,1,.55)
    if t>1.25 and t<1.95:draw_in((t-1.25)/.70)
    moon(t-1.96)
    wave(t-2.14)
  if not n:tri(Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Color.TRANSPARENT,0.,0.,0.)
  mesh.surface_end();inst.visible=n>3

func vertex(p:Vector3,c:Color,a:float):
 mesh.surface_set_color(Color(c,clampf(a*alpha,0.,1.)));mesh.surface_add_vertex(p)
 n+=1

func tri(a,b,c,tint,x,y,z):
 vertex(a,tint,x);vertex(b,tint,y);vertex(c,tint,z)

func band(a,b,c,d,tint,x,y,u,v):
 tri(a,b,c,tint,x,y,u);tri(b,d,c,tint,y,v,u)

func rad(a:float)->Vector3:
 return Vector3(sin(a),0.,-cos(a))

# Taper the broad wash towards the inside and lay a bright, thin edge along its crest.
func arc(start,span,r,y,rise,width,tint,fade,tilt=0.,closed=false):
 var steps=maxi(6,ceili(absf(span)*(4.5 if low else 7.8)))
 var a;var b;var c;var q=0.
 for j in steps+1:
  var u=j/float(steps);var angle=start+span*u
  var d=rad(angle);var fat=1. if closed else sin(u*PI)
  var tip=d*(r+.057*cos(angle*4.+start))+Vector3.UP*(y+rise*u+tilt*d.x)
  var inner=tip-(d+Vector3.UP*.24)*width*fat
  var rim=tip+(d+Vector3.UP*.6)*(.018+width*.056)*fat
  var k=fade*minf(1.,fat*3.5)
  if j:
   band(a,b,inner,tip,tint,0.,q,0.,k)
   band(b,c,tip,rim,EDGE,q,q*.73,k,k*.73)
  a=inner;b=tip;c=rim;q=k

func leaf(p:Vector3,d:Vector3,size:float,tint:Color,f:float):
 var a=p-d*size*.7;var b=p+d*size
 var v=Vector3(-d.z,.55,d.x)*size*.24
 tri(a,p+v,b,tint,.1*f,f,f)
 tri(a,p-v,b,tint.lightened(.57),.1*f,f,.88*f)

# Two narrow open strokes on the protected avatar. First person uses the HUD only.
func ward(offset,t):
 for side in [-1.,1.]:
  var a;var b;var q=0.
  for j in 11:
   var u=j*.1
   var d=rad(side*(.32+u*1.92+.06*sin(t*5.)))
   var k=sin(PI*u)
   var tip=offset+d*.68+Vector3.UP*(floor_y+.1+u*.34+.03*sin(t*7.))
   var rim=tip+(d*.034+Vector3.UP*.029)*k
   if j:band(a,b,tip,rim,JADE,q*.52,q,k*.52,k)
   a=tip;b=rim;q=k

func charge(t):
 var k=minf(t/1.58,1.)
 var y=floor_y+.08
 for j in 2:
  arc(t*4.+PI*j,2.55,.77+k*.28,y,.18+.42*k,.08+.095*k,JADE,.76,.09)
 if t>.32:arc(-t*5.,-4.1,1.15,y,.46,.13,GOLD,.73,-.06)
 for j in (8 if low else 16):
  var u=fposmod(t*1.3+j*.381,1.);var a=j*2.4+u*1.8+t*3.
  var p=rad(a)*lerpf(1.86,.44,u)+Vector3.UP*(y+.7*sin(PI*u)+.15*cos(j))
  leaf(p,rad(a+2.1)+Vector3.UP*.35,.16,GOLD if t>.92 and j%2 else JADE,sin(u*PI))
 for j in 3:
  if t<[0.,.92,1.58][j]:continue
  var at=Vector3(-.43-j*.098,.91+.119*j,.18)
  leaf(at,Vector3.UP+Vector3(.18,0.,.22),.097,EDGE,1.)

func sweep(t,r,side,height):
 if t<-.12 or t>.56:return
 var u=clampf((t+.12)/.68,0.,1.)
 var e=1.-pow(1.-u,4.)
 var radius=.78+(r-.78)*e
 var a=side*(e*5.3-3.45)
 var y=floor_y+height*(1.-u)+.05
 var f=sin(PI*pow(u,.52))
 arc(a,side*4.84,radius,y,.23,.26+.82*f,JADE,f,.22)
 arc(a+PI,side*3.5,radius*.86,y+.05,.14,.55,JADE,f*.97,-.29)
 if not low:arc(a-.36,side*3.8,radius+.13,y+.15,.12,.095,JADE,f*.93,.23)
 if t>0.:
  arc(a,TAU,r*minf(1.,.55+t*2.8),floor_y,.0,.19,EDGE,f*.42,0.,true)
 for j in (18 if low else 36):
  var v=fposmod(sin(j*23.53)*83.73,1.)
  var theta=j*2.4+side*e*(1.4+v)
  var p=rad(theta)*(.65+e*r*(.12+v*.78))+Vector3.UP*(floor_y+sin(PI*u)*(.28+1.36*v))
  leaf(p,rad(theta+side*.97)+Vector3.UP*.38*cos(j+u*8.),.11+v*.145,JADE if j%3 else EDGE,f)

func line_cut(t):
 if t<.07 or t>.51:return
 var u=(t-.07)/.44;var f=sin(PI*pow(u,.51))
 var tip=Vector3(0.,floor_y+.32,-5.5*minf(1.,u*4.8))
 var start=Vector3(0.,floor_y+.49,-.1)
 for j in [-1.,1.]:
  var out=Vector3(j,.18,0.)
  var mid=start.lerp(tip,.57)
  tri(start,mid+out*.43,tip,JADE,f,0.,f)
  tri(start,mid+out*.063,tip,EDGE,f,f,f)
  for k in 7:
   leaf(start.lerp(tip,k/7.)+out*u*1.4,Vector3(j,.4,-.7),.164,JADE,f)

func draw_in(u):
 var f=sin(u*PI)
 for j in (12 if low else 24):
  var a=j*2.4+u*3.;var v=fposmod(sin(j*23.53)*83.73,1.)
  var p=rad(a)*(.16+(1.-u)*v*3.5)+Vector3.UP*(floor_y+.1+u*(.84+v*1.8))
  leaf(p,Vector3.UP+rad(a+2.4)*.65,.24,GOLD if j%3 else EDGE,f)
 if u>.39:
  var p=Vector3(-.36,1.84,.28)
  for d in [Vector3.UP,Vector3.RIGHT]:
   tri(p-d*f,p+d*f,p+Vector3(.12,.11,.1),EDGE,0.,0.,f)

func moon(t):
 if t<-.115 or t>.465:return
 var u=(t+.115)/.58
 var stroke=smoothstep(.0,.245,u)
 var f=sin(PI*pow(u,.54))
 var a;var b;var c;var q=0.
 var steps=21 if low else 37
 for j in steps+1:
  var v=j/float(steps)
  var theta=lerpf(-.16,1.57*stroke,v)
  var y=cos(theta)*5.25
  var tip=Vector3(-y*.38+.86*sin(theta*2.),floor_y+y,-.65-sin(theta)*9.35)
  var w=sin(PI*v)
  var across=Vector3(1.54,-1.21,-.1)*w
  var k=f*minf(1.,w*4.)
  if j:
   band(a,b,tip-across,tip,GOLD,0.,q,0.,k)
   band(b,c,tip,tip+across*.20,EDGE,q,.81*q,k,.81*k)
   if not low:
    band(a+(b-a)*.42,a+(b-a)*.46,tip-across*.58,tip-across*.54,EDGE,q*.81,q*.6,k*.81,k*.6)
   if not low:band(c,c+(b-a)*.82,tip+across*.20,tip+across,GOLD,q*.72,0.,k*.72,0.)
  a=tip-across;b=tip;c=tip+across*.2;q=k
 if t<0.:return
 for j in (14 if low else 28):
  var v=fposmod(sin(j*122.45)*494.39,1.)
  var axis=Vector3((1. if j%2 else -1.)*(.21+absf(sin(j*6.75))),.23+.84*v,-.41)
  var p=Vector3(0.,floor_y,-.85-8.65*v)+axis*sqrt(t)*3.
  leaf(p,axis,.36,GOLD if j%3 else EDGE,f)

func wave(t):
 if t<-.14 or t>.74:return
 var u=(t+.14)/.88;var e=1.-pow(1.-u,5.)
 var f=sin(PI*pow(u,.48))
 var y=floor_y
 arc(u,TAU,10.*e,y+.11,.0,1.22,GOLD,f,0.,true)
 for j in 2:
  arc(j*PI+u*4.5,2.64,1.+e*2.18,y+.19,-.19,.34,GOLD,f,.17)
 for j in 3:
  arc(j*2.094+u*2.,1.89,.9+5.6*e,y,.36,.56,GOLD,f,.09)
 if not low:arc(0.,TAU,9.65*e,y,.0,.18,EDGE,f*.8,0.,true)
 for j in (30 if low else 62):
  var v=fposmod(sin(j*23.53)*83.73,1.);var d=rad(j*2.4)
  var p=d*(.34+e*(.46+v*8.4))+Vector3.UP*(y+sin(u*PI)*(.12+1.42*absf(sin(j*17.4))))
  var tint=GOLD if j%3 else (Color("cffffe") if wet else Color("efce9e"))
  leaf(p,d+Vector3.UP*(1.2-3.1*u)*cos(j*57.21),.065+.21*v,tint,f)
  if j%3==0 and not low:
   var p2=d*(.2+e*(1.12+v*6.25))+Vector3.UP*(y+sin(u*PI)*.17)
   leaf(p2,rad(j*2.4+1.57)+Vector3.UP*.24,.10+.13*v,tint,f)

