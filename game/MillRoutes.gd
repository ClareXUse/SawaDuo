extends Node3D
# Local coordinates relative to the mill, independent of the moving car.
const LABEL=["蒸团子","轮机台","滑索台","回廊","放桥","去河岸","去竹林","挂索","下层","高台","转闸","搭桥","返程","退回"]
const A=Vector3(-14,4,-5)
const B=Vector3(-14,8,-5)
const GAP=Vector3(0,162.04,38)
const MID=Vector3(-65,162.04,38)
const BAY=Vector3(-137,-7,38)
const UPPER=Vector3(-144,-3,47)
var m
var g
var bridge
var brake
var wheel
var lid
var boards
var trolley
var basket
var ramp_end
var lines=[]
var ride=-1
var elapsed=0.
var duration=0.
var cooking=0.
var origin
var unlocked=false
var built=false
var annex
var valve
var link
var lower=0.
var gate_leaf
var stream
var state=0
var crossed=0.
var diverted=0.
var sync_at=0.
var fresh=true
var last_use=0.
var sphere=SphereMesh.new()
var rope=CylinderMesh.new()
var red
var aqua
var green
var ivory
var gold
var cream
var root

func group(at,parent=null):
 var node=Node3D.new()
 (parent if parent else self).add_child(node);node.position=at
 return node

func box(mat,x,y,z,w,h,d,rz=0.,rx=0.,mesh=null):
 m.part(mat,x,y,z,w,h,d,rz,rx,mesh)

func rod(mat,a,b,r,parent=null):
 var node=MeshInstance3D.new()
 node.mesh=rope;node.material_override=mat;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 (parent if parent else root).add_child(node)
 var axis=(b-a).normalized()
 var side=axis.cross(Vector3.UP if absf(axis.y)<.99 else Vector3.RIGHT).normalized()
 node.transform=Transform3D(Basis(side*r,axis*a.distance_to(b),side.cross(axis)*r),(a+b)*.5)

func post(x,y,z,h):
 box(m.beam,x,y+h*.5,z,.21,h,.21)
 for k in [.14,h-.18]:box(m.metal,x,y+k,z,.25,.095,.25)
 box(m.stones[2],x,y+.105,z,.33,.21,.33)

func lamp(x,y,z):
 post(x,y,z,1.18)
 m.lantern(x,y+1.4,z,.86)
 box(m.slate,x,y+1.75,z,.58,.09,.58)

func fence(x,y,z,lenx,lenz):
 var n=ceili((lenx+lenz)/2.1)
 for i in n+1:
  post(x+lenx*float(i)/n,y,z+lenz*float(i)/n,.91)
 for h in [.26,.84]:box(m.timber,x+lenx*.5,y+h,z+lenz*.5,lenx+.11,.1,lenz+.11)

func floorboards(x,y,z,w,d):
 var n=ceili(d/.36)
 for i in n:box(m.planks if i%4 else m.timber,x,y-.08,z-d*.5+(i+.5)*d/n,w,.16,float(d)/n-.008)
 for s in [-1,1]:
  box(m.beam,x+s*(w*.5-.18),y-.32,z,.29,.33,d)
  box(m.beam,x,y-.31,z+s*(d*.5-.13),w,.33,.25)

func lever(p):
 var node=group(p,root)
 box(m.stones[1],p.x,p.y-.32,p.z,.68,.64,.65)
 box(m.metal,p.x,p.y,p.z,.42,.26,.39,0.,PI*.5,m.drum)
 var prev=m.assembly;m.assembly=node
 box(m.joint,0,.26,0,.1,.69,.1)
 box(red,0,.64,0,.15,.36,.15,0.,0.,m.drum)
 box(gold,0,.46,0,.16,.06,.16,0.,0.,m.drum)
 m.assembly=prev;return node

func portal(x,y,z):
 box(m.joint,x,y+1.35,z,.18,2.7,1.85)
 for i in 9:box(m.timber if i%2 else m.planks,x-.11,y+1.15,z+(i-4)*.18,.06,2.27,.17)
 for h in [.25,2.11,2.55]:box(m.beam,x-.17,y+h,z,.16,.16,1.96)
 for k in [-1,1]:
  box(m.beam,x-.15,y+1.23,z+k*.91,.19,2.58,.14)
  box(green,x-.24,y+2.09,z+k*.43,.045,.64,.82)
  box(m.trim,x-.27,y+1.84,z+k*.43,.03,.035,.8)
 box(gold,x-.24,y+1,z-.44,.16,.35,.09)
 m.lantern(x-.36,y+2.48,z,.54)

func build(mill):
 m=mill;g=m.field.g.get_parent()
 m.add_child(self);root=self;m.assembly=self
 sphere.radial_segments=12;sphere.rings=6
 rope.height=1.;rope.radial_segments=8;rope.rings=1
 red=m.field.g.material("aa4128");aqua=m.field.g.material("347e81");green=m.field.g.material("25635a")
 gold=m.field.g.material("e3a349");ivory=m.field.g.material("ffeac1");cream=m.field.g.material("efbb75")
 kitchen()
 # Mirrored side doors, accessible before the crew and the well.
 for s in [-1,1]:
  root=group(Vector3(4.67*s,0,3.48));root.rotation.y=PI if s<0 else 0.
  m.assembly=root;portal(0,0,0)
  for j in (1 if s>0 else 2):box(gold,-.31,1.91,-.12+j*.22,.079,.24,.096)
 m.commit()
 root=group(Vector3.ZERO);m.assembly=root
 decks()
 m.commit()
 root=group(Vector3.UP*m.SHIFT);m.assembly=root
 hall()
 m.commit()
 trolley=group(Vector3.ZERO);m.assembly=trolley
 box(m.metal,0,1.81,0,.32,.28,.18,0.,PI*.5,m.drum)
 for s in [-1,1]:box(gold,s*.17,1.62,0,.045,.43,.055)
 box(m.beam,0,1.02,.21,.58,.065,.075)
 for k in [-1,1]:box(m.metal,k*.27,1.25,.13,.046,.55,.046,0.,-.38)
 box(gold,0,1.48,0,.58,.05,.08)
 trolley.hide();m.assembly=null

func kitchen():
 box(m.beam,1.66,.39,1.9,.94,.78,1.48)
 box(m.timber,1.66,.81,1.9,1.04,.09,1.58)
 for z in [1.31,1.93,2.45]:
  box(m.planks,1.18,.46,z,.07,.51,.44)
  box(gold,1.12,.52,z,.08,.062,.16)
 for j in 3:
  box(cream,1.67,.95+.16*j,1.57,.64,.17,.64,0.,0.,m.drum)
  box(m.beam,1.67,.99+.16*j,1.57,.65,.025,.65,0.,0.,m.drum)
 lid=group(Vector3(1.67,1.37,1.57));m.assembly=lid
 box(m.trim,0,0,0,.69,.07,.69,0.,0.,m.drum)
 box(m.beam,0,.065,0,.17,.09,.08);m.assembly=self
 box(green,1.57,.88,2.22,.68,.04,.53)
 for i in 5:box([ivory,cream,green,ivory,red][i],1.47+.22*(i%2)+.10*int(i==4),.982+.10*int(i==4),2.14+.2*(i/2%2)+.1*int(i==4),.21,.19,.21,0.,0.,sphere)
 for j in 3:
  box(green,2.04,1.+j*.19,2.19,.32,.18,.45)
  box(cream,2.04,1.+j*.19,2.19,.335,.19,.042)

func cable(a,b):
 lines.append([a,b])
 rod(m.joint,a+Vector3.UP*1.85,b+Vector3.UP*1.85,.052)
 rod(cream,a+Vector3.UP*1.87,b+Vector3.UP*1.87,.024)
 for p in [a,b]:
  for s in [-1,1]:post(p.x+s*.91,p.y,p.z,2.16)
  box(m.beam,p.x,p.y+2.07,p.z,2.17,.21,.23)
  box(gold,p.x,p.y+1.86,p.z,.26,.29,.16,0.,PI*.5,m.drum)
  for s in [-1,1]:box(m.metal,p.x+s*.14,p.y+1.66,p.z,.04,.38,.04)
  box(gold,p.x,p.y+1.49,p.z,.35,.052,.06)

func decks():
 for h in [4,8]:
  floorboards(-14,h,-5,6,5)
  for x in [-16.8,-11.2]:
   fence(x,h,-7.35,0,4.65)
   for z in [-7.22,-2.78]:
    post(x,h,z,3.56);m.lantern(x,h+2.52,z,.8)
    box(m.beam,x,h-2.15,z,.29,4.28,.29)
   box(m.beam,x,h+3.43,-5,.24,.26,5.2)
  box(m.slate,-14,h+3.64,-5,6.74,.18,5.82)
  box(m.planks,-14,h+1.64,-2.53,5.9,3.42,.18)
  for i in 15:box(m.beam,-14+(i-7)*.39,h+1.65,-2.66,.06,3.31,.08)
  box(m.joint,-14,h+1.2,-2.74,1.83,2.4,.13)
  for s in [-1,1]:
   box(green,-14+s*.41,h+1.95,-2.86,.79,.67,.066)
   box(gold,-14+s*.1,h+1,-2.86,.07,.35,.13)
  m.field.g.light(m.position+Vector3(-14,h+2.62,-4.5),6.,5.)
 for s in [-1,1]:
  fence(-16.9 if s<0 else -12.8,4,-7.38,1.7,0)
  m.lantern(-14+2.73*s,9.64,-7.25,.78)
 m.field.g.light(m.position+Vector3(-14,10.1,-6.7),4.85,4.1)
 m.field.g.light(m.position+Vector3(-15,6.3,-6.6),5.26,4.84)
 brake=lever(Vector3(-12.28,4.65,-6.57))
 bridge=group(Vector3(-14,4,-7.5));m.assembly=bridge
 floorboards(0,0,-2.5,2.52,5)
 for s in [-1,1]:fence(s*1.17,0,-4.94,0,4.86)
 bridge.rotation.x=1.52;m.assembly=self
 var y=m.field.height(-8.45,79.)-m.position.y+.09
 ramp_end=Vector3(-14,y,-23)
 for i in 32:
  var t=(i+.5)/32.
  box(m.planks if i%4 else m.timber,-14,lerpf(4.,y,t)-.09,-12.5-10.5*t,2.6,.18,.397,0.,atan((y-4.)/10.5))
 for s in [-1,1]:
  var x=-14+s*1.2
  for j in 7:
   var t=j/6.
   var h=lerpf(4.,y,t)
   box(m.beam,x,h-2.,-12.5-10.5*t,.18,5.9,.18)
   if j%3==0:m.lantern(x,h+1.21,-12.5-10.5*t,.62)
  for h in [.28,.88]:rod(m.timber,Vector3(x,4+h,-12.5),Vector3(x,y+h,-23),.116)
 wheel=group(Vector3(-17.46,2.4,-8.5));m.assembly=wheel
 for i in 20:
  var a=TAU*i/20.
  box(m.planks,0,3.54*cos(a),3.54*sin(a),1.82,.21,.93,0.,a)
  for s in [-1,1]:
   box(m.timber,s*.69,3.24*cos(a),3.24*sin(a),.24,.38,1.07,0.,a)
   if i%2==0:box(m.beam,s*.69,1.61*cos(a),1.61*sin(a),.18,3.2,.17,0.,a)
 box(m.metal,0,0,0,.94,2.63,.94,PI*.5,0.,m.drum)
 m.assembly=self
 for i in 2:
  var end=Vector3(-7 if i==0 else -22,0,-40 if i==0 else -31)
  end.y=m.field.floor_at(end.x+m.position.x,end.z+102.)-m.position.y+.16
  m.commit();root=group(Vector3.ZERO);m.assembly=root
  floorboards(end.x,end.y,end.z,2.52,1.82)
  cable(Vector3(-12.7-i*2.6,8,-6.9),end)


func hall():
 floorboards(0,12.04,32,12.6,15)
 for s in [-1,1]:
  for j in 5:
   var z=24.8+j*3.58
   var h=6.45+1.65*s
   post(5.86*s,12,z,h)
   box(m.timber,5.1*s,11.05+h,z,.21,2.48,.23,-s*.68)
   box(m.beam,5.48*s,11.97+h,z,.99,.12,.14)
   m.lantern(5.36*s,11.49+h,z,1.08)
   if j%2==0:m.lantern(5.48*s,14.02,z,.86)
   box(m.slate,0,18.69,z,15,.27,.26,.27)
   box(m.beam,0,18.28,z,14.74,.27,.25,.27)
  for h in [.31,1.02,3.84]:
   box(m.beam,5.92*s,12+h,32,.25,.17,14.41)
  for j in 4:
   var z=26.59+j*3.58
   box(m.joint,s*5.96,14.45,z,.15,2.81,3.23)
   box(m.pane,s*5.85,14.45,z,.06,2.33,2.94)
   for i in 9:box(m.beam,s*5.79,14.45,z+(i-4)*.347,.09,2.41,.047)
   for h in [13.82,15.12]:box(m.beam,s*5.78,h,z,.085,.08,3.1)
  box(m.beam,s*5.86,18.17+s*1.62,32,.36,.34,16)
  box(m.slate,s*7.18,18.49+s*1.99,32,.29,.42,17.22)
  box(m.beam,s*4.36,13.3,24.8,2.83,2.6,.17)
  for j in 8:box(m.timber,s*(3.06+j*.353),13.33,24.66,.053,2.68,.08)
  post(s*2.9,12,24.8,3.93);m.lantern(s*2.48,15.1,24.8,1.12)
  box(m.beam,4.84*s,14.91,39.16,3.41,5.82,.2)
  box(m.timber,3.2*s,15.18,39,.3,6.36,.34)
  box(aqua,5.16*s,12.061,32,.79,.021,13.8)
  for k in [4.72,5.63]:box(m.stones[2],k*s,12.12,32,.12,.18,13.8)
 for k in [-1,1]:
  for s in [-1,1]:
   box(m.trim,2.04*s,16.87,24.84,.18,4.48,.17,-s*.98)
  for j in 8:
   var a=TAU*j/8
   box(m.beam,-3.35+.52*cos(a),13.36+.52*sin(a),32+k*1.32,.94,.104,.082,a)
  box(gold,-3.35,13.36,32+k*1.42,.42,.23,.42,0.,PI*.5,m.drum)
  box(m.metal,-3.35,13.36,32+k*1.55,.24,.06,.24,0.,PI*.5,m.drum)
 for z in [28,34,37]:
  m.field.g.light(m.position+root.position+Vector3(1.2,15.25,z),6.,4.)
 box(m.slate,0,18.52,32,15,.19,17.3,.27)
 for j in 30:box(m.joint,0,18.66,23.55+.58*j,14.97,.084,.074,.27)
 box(m.beam,0,15.98,24.8,12.23,.38,.37)
 for j in 15:
  var x=(j-7)*.759;var h=2.13+x*.277
  box(m.timber,x,16.12+.5*h,24.79,.097,h,.12)
  box(m.joint,x,16.12+.5*h,39.09,.78,h,.14)
 for s in [-1,1]:
  box(m.beam,2.46*s,15.62,24.8,.085,.89,.09)
  box(m.beam,2.86*s,17.14,24.8,.27,2.26+1.56*s,.24)
  box(m.beam,5.97*s,16.07,32,.29,.22,14.4)
  for i in 14:box(m.planks,s*5.88,12.61,25.44+i,.18,1.08,.97)

 for j in 19:
  box(green,(j-9)*.297,15.56,24.68,.287,.61,.091)
  box(gold,(j-9)*.297,15.31,24.63,.287,.022,.035)
 box(m.beam,0,16.73,39.12,6.48,2.32,.2)
 boards=group(Vector3.ZERO,root);m.assembly=boards
 for j in 22:box(m.planks if j%3 else m.timber,(j-10.5)*.29,13.85,39.08,.277,3.75,.14)
 for y in [12.49,15.19]:box(m.joint,0,y,38.96,6.39,.15,.13)
 for s in [-1,1]:box(m.beam,1.54*s,13.87,38.93,.16,4.01,.13,-s*.86)
 m.assembly=root
 # Winch, wound cable and suspended counterweight.
 for s in [-1,1]:
  box(m.beam,-3.35,12.92,32+s*1.36,.34,1.87,.3)
  box(m.timber,-3.35,13.36,32+s*1.12,2.32,.21,2.32,0.,PI*.5,m.drum)
  box(m.metal,-3.35,13.36,32+s*1.24,2.13,.06,2.13,0.,PI*.5,m.drum)
 for i in 24:box(cream,-3.35,13.36,31+i*.087,1.66,.079,1.66,0.,PI*.5,m.drum)
 for s in [-1,1]:
  box(m.joint,1.47,16.91,32+s*.91,.06,3.8,.06)
  box(m.metal,1.47,15.26,32+s*.91,1.09,.2,1.09,0.,PI*.5,m.drum)
 box(m.timber,1.47,15.26,32,1.01,2.99,1.01,0.,PI*.5,m.drum)
 m.field.g.light(m.position+root.position+Vector3(-2,14.98,30),8.,6.1)
 m.field.g.light(m.position+root.position+Vector3(0,14.8,25.4),6.,3.)

# Reserved for the future chapter event only. No gameplay trigger in this release.
func open_passage():
 if unlocked:return
 unlocked=true;boards.hide()
 annex=group(Vector3.ZERO);root=annex;m.assembly=root
 floorboards(-65,MID.y,38,7,6)
 for j in [-1,1]:
  lamp(-65,MID.y,38+j*2.73)
  fence(-68.34,MID.y,38+2.85*j,6.68,0)
 for i in 18:box(m.field.rockmat,-65,MID.y-6.-i*10.,38,10.+i,13.,9.+i,.16*i,.2,m.field.riverstone)
 cable(GAP,MID+Vector3(2,0,0))
 cable(MID+Vector3(-2,0,-1.36),BAY+Vector3(5,0,0))
 cable(MID+Vector3(-2,0,1.36),UPPER)
 basket=group(Vector3.ZERO,annex);m.assembly=basket
 floorboards(0,0,0,1.83,1.73)
 for s in [-1,1]:
  fence(-.8,0,s*.8,1.6,0)
  box(m.beam,0,1.38,s*.8,.1,2.79,.1)
 box(m.slate,0,2.7,0,2.1,.19,2.02)
 m.assembly=root
 var start=BAY+Vector3(-7,0,-5)
 lines.append([start,GAP]);lines.append([MID+Vector3(2,0,0),GAP])
 rod(m.joint,start+Vector3.UP*2.74,GAP+Vector3.UP*2.74,.066)
 basket.position=start
 m.commit();m.assembly=null;root=self

func basin():
 if built:return
 built=true;root=annex;m.assembly=root
 # Lower deck wraps around the hub. Side stairs rise four metres.
 floorboards(-138,-7,38,18,13)
 floorboards(-144,-3,47,6,5)
 for i in 22:
  var k=float(i)/21.
  box(m.timber,-132.5-8.5*k,-7.15+4*k,46.6,.49,.31,3.)
 for s in [-1,1]:
  rod(m.beam,Vector3(-132.5,-6.1,46.6+s*1.38),Vector3(-141,-2.1,46.6+s*1.38),.17)
  for j in 6:post(-132.5-j*1.7,-7+j*.8,46.6+s*1.38,1.)
 floorboards(-131,-7,46,3.4,4)
 for j in 6:
  lamp(-146+j*3,-7,31.72)
  if j<4:lamp(-146.8,-7,33+j*2.9)
 fence(-146.8,-7,31.7,17.6,0)
 fence(-146.8,-7,31.7,0,12.45)
 fence(-146.8,-3,49.22,5.63,0)
 for j in 24:
  var a=TAU*j/24.
  var x=-139+5.3*cos(a);var y=-2.4+5.3*sin(a)
  box(m.planks,x,y,29.3,.31,1.46,2.64,a)
  for z in [28.22,30.37]:
   box(m.timber,-139+4.94*cos(a),-2.4+4.94*sin(a),.0+z,.38,1.42,.34,a)
   if j%2==0:box(m.beam,-139+2.46*cos(a),-2.4+2.46*sin(a),z,4.96,.26,.25,a)
 box(m.metal,-139,-2.4,29.3,1.87,3.1,1.87,0.,PI*.5,m.drum)
 for j in 28:
  var a=TAU*j/28.
  box(m.field.rockmat,-139+22*cos(a),-8,38+19*sin(a),12.,27.+6*sin(7*a),12.,.15*cos(a),.17,m.field.riverstone)
 for j in 2:
  var x=-146.3+j*14.6
  box(m.stones[1],x,-4,27,4,14,5)
  box(aqua,x,-4.1,29.6,2.2,11,.33)
  for h in [-1.9,1.4]:box(m.beam,x,h,29.83,3.5,.27,.36)
  m.lantern(x,1.93,30.1,1.36)
 for x in [-146.3,-131.7]:
  for k in [-1,1]:post(x+k*1.48,-7.5,30.,10.2)
  box(m.slate,x,2.77,28.8,4.81,.28,4.47,0.,.14)
  box(m.trim,x,2.29,30.29,4.,.17,.22)
  for j in 6:
   box(m.beam,x,-6.7+j*1.28,30.,3.42,.14,.18)
  m.field.g.light(m.position+Vector3(x,-2.,32),8.,5.)
 for j in 7:
  var x=-145.8+j*2.5
  var z=31.49
  for s in [-1,1]:box(m.stones[(j+1)%4],x+s*.6,-7.6,z,1.43,1.32,.57)
  box(m.beam,x,-7.26,31.49,.24,.42,1.53)
 box(aqua,-138,-7.58,38,40,.16,35)
 for x in [-141,-136]:box(aqua,x,-6.98,37.9,1.16,.045,12.65)
 valve=lever(Vector3(-145,-2.35,48.35));lever(Vector3(-138,-6.35,33.54))
 link=group(Vector3(-138,-7,44.5),annex);m.assembly=link
 floorboards(0,0,1.64,2.03,3.28)
 gate_leaf=group(Vector3.ZERO,annex);m.assembly=gate_leaf
 for i in 6:box(m.timber,-146.3,-6.92+i*.33,30.2,2.6,.31,.26)
 stream=group(Vector3(-146.3,-7.34,30.5),annex);m.assembly=stream
 box(aqua,0,0,3,2.2,.21,6)
 m.assembly=annex
 m.field.g.light(m.position+Vector3(-138,-3,36),12.,4.6)
 m.commit();m.assembly=null;root=self


func platform(q):
 return absf(q.x+14)<3.3 and q.z>=-7.55 and q.z<=-2.45 and q.y>3.

func on_ramp(q):
 return absf(q.x+14.)<1.36 and q.z>=-23. and q.z< -7.49

func outside(q):
 return platform(q) or on_ramp(q) or (unlocked and q.x< -47.)

func path_y(z):
 return lerpf(4.,ramp_end.y,clampf((-12.5-z)/10.5,0,1))

func ground(q):
 if platform(q):return 8. if q.y>=7 else 4.
 if on_ramp(q):return path_y(q.z)
 if q.x> -100:return MID.y
 if q.z<=44.5:return -7.
 if absf(q.x+138.)<.75 and q.z<46.3:return -7.+(q.z-44.5)*1.44
 if q.x< -141:return -3.
 if q.x>=-132.5:return -7.
 return -7.+clampf((-q.x-132.5)/8.5,0.,1.)*4.

func move(p,prev):
 var q=p-m.position;var b=prev-m.position
 if ride>=0:return position_on_rail()
 if unlocked and b.x< -47.:
  if b.x> -100:
   q.x=clampf(q.x,-67.8,-62.2);q.z=clampf(q.z,35.56,40.44)
  else:
   var walk=lower>=1. and absf(q.x+138.)<.73 and q.z<46.9
   if (q.z>44.5)!=(b.z>44.5) and q.x< -132.1 and not walk:q.z=b.z
   if q.z<=44.5:
    q.x=clampf(q.x,-146.3,-129.55);q.z=maxf(q.z,32.13)
   else:
    q.x=clampf(q.x,-146.32,-129.92)
    q.z=minf(q.z,48.8 if q.x< -141.4 else 47.51)
    if q.x< -141.4 and b.x>=-141.4:q.z=minf(q.z,47.51)
    if q.x>=-141.4 and b.z>47.51:q.x=b.x
  return q+m.position
 if platform(b):
  q.x=clampf(q.x,-16.42,-11.58);q.z=minf(q.z,-3.95)
  if b.y>=7 or crossed<1. or absf(q.x+14.)>.82:q.z=maxf(q.z,-7.16)
  if q.z< -7.5:q.x=clampf(q.x,-14.82,-13.18)
  return q+m.position
 if on_ramp(b) and (crossed>=1. or b.y>path_y(b.z)-.45):
  q.x=clampf(q.x,-14.82,-13.18)
  if crossed<1.:q.z=minf(q.z,-13.02)
  return q+m.position
 if b.z<=-23. and q.z> -23. and absf(q.x+14.)<.9:
  if crossed<1.:
   if g.clock>last_use:g.say("从升降楼侧门去轮机台放桥");last_use=g.clock+2.
   q.z=-23.02
  return q+m.position
 if b.z< -10. and q.z<=-10.:
  if on_ramp(q) and not on_ramp(b):
   if b.z< -22.99:q.z=-23.04
   else:q.x=-14.+signf(b.x+14.)*1.4
  return q+m.position
 if b.z>24 and absf(b.x)<6.3 and b.y>=m.TOP-1.:
  q.x=clampf(q.x,-4.39,4.39);q.z=minf(38.43,q.z)
  if b.z<26. and q.z<26. and absf(q.x)>2.48:q.x=clampf(q.x,-2.48,2.48)
  if b.z>=26. and q.z<26. and absf(q.x)>2.48:q.z=26.
  if q.x< -1.76 and absf(q.z-32.)<1.91:
   if b.x>=-1.76:q.x=-1.76
   else:q.z=b.z
  return q+m.position
 if b.z>23 and b.z<=24. and q.z>24. and absf(q.x)>2.48:q.z=23.99
 return m.constrain(q+m.position,prev)

func operation(p):
 var q=p-m.position
 if ride>=0 or cooking>0.:return -1
 if q.distance_to(Vector3(1.25,0,1.99))<1.34 and q.z>1.18:return 0
 if absf(q.y)<1.25 and absf(q.z-3.48)<.55 and absf(q.x)>3.05 and absf(q.x)<4.78:return 1 if q.x>0. else 2
 for i in 2:
  if q.distance_to(Vector3(-14,4+i*4,-3.73))<1.19:return 3
  if q.distance_to(lines[i][0])<1.42:return 5+i
 if not state&1 and q.distance_to(Vector3(-12.28,4,-6.57))<1.55:return 4
 if unlocked:
  for j in [2,3,4,5,6]:
   if q.distance_to(lines[j][0])<1.46:return j+5 if j<5 else j+7
  if not state&2 and q.distance_to(Vector3(-145,-3,48.35))<1.56:return 10
  if not state&4 and q.distance_to(Vector3(-138,-7,33.54))<1.65:return 11
 return -1

func relocate(q,angle):
 g.clear_combo();g.flow.cancel();g.hold=false;g.flush_input();g.ui.reset_move()
 g.air=0.;g.vspeed=0.;g.dash=0.;g.knockback=Vector3.ZERO
 g.body.position=m.position+q;g.yaw=angle;g.pitch=.26;g.own.rotation.y=angle+PI
 g.last_motion.clear();g.send_time=0.

func use(op):
 if not g.supplies.initialized or g.clock<last_use or g.air>.02 or g.supplies.jobs[int(g.phone)]>=0:return
 last_use=g.clock+.43
 if op==0:
  var d=g.bamboo.data
  if d.totals[1]<1 or d.totals[2]<1:g.say("蒸团子需要竹笋和竹叶各一份");return
  if d.totals[3]>=6:g.say("团子已满");return
  if d.get("steam_pending",0):g.say("等待上次蒸制结算");return
  cooking=2.2;origin=g.body.position;g.say("竹笋 ×1  竹叶 ×1 · 移动取消")
 elif op in [1,2]:relocate(A if op==1 else B,0.)
 elif op==3:relocate(Vector3(-2.66 if g.body.position.y-m.position.y>=7. else 2.66,0,3.49),PI)
 elif op in [4,10,11]:
  if g.phone:g.send(["p",13.1,-1,1,op,0])
  else:activate(op)
 else:
  var j=op-5 if op<=9 else op-7
  if j>=2 and not unlocked:return
  ride=j;elapsed=0.
  var line=lines[j];var v=line[1]-line[0]
  duration=v.length()/(8. if j<5 else 12.)+.7
  relocate(line[0],atan2(-v.x,-v.z));g.pitch=.33
  if j==5:basket.show()
  else:trolley.show()
 g.bamboo.sound(3)

func activate(op):
 var bit=1 if op==4 else (2 if op==10 else 4)
 if state&bit:return
 if bit==1:
  var cfg=ConfigFile.new();cfg.set_value("cliff","open",true)
  if cfg.save("user://mill_routes.cfg")!=OK:g.say("桥锁未保存");return
 state|=bit;sync_at=0.

func position_on_rail():
 var a=lines[ride][0];var b=lines[ride][1]
 var t=clampf((elapsed-.42)/(duration-.7),0.,1.)
 return m.position+a.lerp(b,t)-Vector3.UP*(.37*sin(PI*t))

func cook():
 var bag=g.bamboo;var d=bag.data
 if d.totals[3]>=6 or d.totals[1]<1 or d.totals[2]<1:return
 if g.phone and (not bag.host or not g.have):g.say("等待房主连接");return
 d.totals[1]-=1;d.totals[2]-=1
 if g.phone:
  d.steam_seq=d.get("steam_seq",0)%9998+1
  d.steam_pending=d.steam_seq;d.steam_host=bag.host
 else:d.totals[3]+=1
 if not bag.save():
  d.totals[1]+=1;d.totals[2]+=1
  if g.phone:d.steam_pending=0
  else:d.totals[3]-=1
  return
 sync_at=0.
 if not g.phone:g.supplies.changed(3,1)

# Negative y distinguishes map submessages from the existing lift protocol.
func receive(msg):
 var op=int(msg[3]);var id=int(msg[4]);var bag=g.bamboo
 if not bag.data or not g.have:return
 if not g.phone and is_equal_approx(msg[1],13.1):
  if op==1 and id in [4,10,11] and operation(g.fpos)==id:activate(id)
  elif op==2 and bag.guest and id>0 and id<=9998:
   var book=g.supplies.stock(1)
   if book.get("steam_seq",0)!=id:
    var old=book.get("steam_seq",0)
    if old and posmod(id-old,9998)>4999:return
    var prior=book.get("steam_ok",false)
    book.steam_seq=id;book.steam_ok=book.totals[3]<6
    if book.steam_ok:book.totals[3]+=1
    if not bag.save():
     if book.steam_ok:book.totals[3]-=1
     book.steam_seq=old;book.steam_ok=prior;return
   g.supplies.balance(3)
   g.send(["p",13.2,-1,2,id,int(book.steam_ok)])
 elif g.phone and is_equal_approx(msg[1],13.2):
  if op==1:
   state=id&7
   if int(msg[5])==1 and not unlocked:open_passage()
  elif op==2 and id>0 and bag.data.get("steam_pending",0)==id and bag.data.steam_host==bag.host:
   if not msg[5]:bag.data.totals[1]+=1;bag.data.totals[2]+=1
   bag.data.steam_pending=0;bag.save()

func step(dt):
 if fresh:
  fresh=false
  if not g.phone:
   var cfg=ConfigFile.new()
   if cfg.load("user://mill_routes.cfg")==OK and cfg.get_value("cliff","open",false):state|=1;crossed=1.
 if g.online and g.have and not g.paused and g.clock>=sync_at:
  if not g.phone:g.send(["p",13.2,-1,1,state,int(unlocked)])
  elif g.bamboo.data and g.bamboo.data.get("steam_pending",0) and g.bamboo.host==g.bamboo.data.steam_host:
   g.send(["p",13.1,-1,2,g.bamboo.data.steam_pending,0])
  sync_at=g.clock+1.
 if g.paused:return
 if cooking>0.:
  if not g.connected or g.menu or g.life<=0 or g.hurt>.02 or g.body.position.distance_to(origin)>.14 or g.move_input().length()>.1:cooking=0.
  else:
   cooking=maxf(0.,cooking-dt)
   if cooking==0.:cook()
  lid.position.y=1.37+.23*sin(PI*cooking/2.2)
 if state&1:
  crossed=minf(1.,crossed+dt/3.4)
  if crossed==1. and bridge.rotation.x>.0001:g.bamboo.sound(3)
 else:crossed=0.
 bridge.rotation.x=1.52*(1.-smoothstep(.21,.97,crossed))
 brake.rotation.z=lerpf(-.56,.69,smoothstep(0.,.24,crossed))
 if g.body.position.z>68.:wheel.rotation.x+=dt*.24
 if built:
  diverted=move_toward(diverted,float(bool(state&2)),dt*.56)
  valve.rotation.z=-.58+1.18*diverted
  lower=move_toward(lower,float(bool(state&4)),dt*.48)
  link.rotation.x=lerpf(-1.52,-.96,lower)
  gate_leaf.position.y=diverted*1.55
  stream.scale.z=.15+.85*diverted
 if ride>=0:
  if g.life<=0 or g.body.position.distance_to(position_on_rail())>3.:
   ride=-1;trolley.hide();return
  elapsed+=dt
  if ride>=2 and not built and elapsed>.6:basin()
  var pt=position_on_rail()-m.position
  trolley.position=pt;trolley.rotation.y=g.yaw+PI
  if ride==5:basket.position=pt
  if elapsed>=duration:
   var dest=lines[ride][1]
   if ride==5:basket.position=lines[5][0]
   ride=-1;trolley.hide();relocate(dest,g.yaw);g.bamboo.sound(3)


func pose(unit,index):
 var pt=unit.global_position-m.position
 var line_id=ride if index==0 else -1
 if index==1 and (pt.x< -43. or (pt.z< -7 and pt.z> -40 and pt.x< -5)):
  for j in lines.size():
   var a=lines[j][0];var b=lines[j][1]
   var t=(pt-a).dot(b-a)/a.distance_squared_to(b)
   if t>.025 and t<.975 and pt.distance_to(a.lerp(b,t))<.63:line_id=j;break
 if line_id<0 or line_id==5:return
 var delta=lines[line_id][1]-lines[line_id][0]
 unit.rotation.y=atan2(delta.x,delta.z)
 unit.chest.rotation=Vector3(-.14,0.,0.)
 unit.chest.position=Vector3(0,.09,0)
 for j in 2:
  var hand=unit.arm if j==1 else unit.offhand
  hand.rotation=Vector3(-2.35,0.,(.31 if j else -.31))
  unit.paws[j].position=Vector3(.118 if j else -.118,.27,.21 if j else .13)
 for prop in g.tools[index]:prop.hide()
 if index==0:
  g.hand_blade.hide()
  for idx in g.near_range:g.near_range[idx].hide()

