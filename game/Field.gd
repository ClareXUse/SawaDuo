extends Node3D
const AX=5.55
const FORDS=[-18.45,5.55,29.55]
const WATER=-.37
var g
var wood
var black
var red
var roof
var brass
var rockmat
var rng=RandomNumberGenerator.new()
var grouped={}
var catalog={}
var trails=[]
func river(x):return 56.+2.65*sin((x-AX)*PI/24.)
func bank(x,z):return absf(z-river(x))
func height(x,z):
 var hill=exp(-.0045*((x-31.)*(x-31.)+(z-39.)*(z-39.)))*3.7
 var wave=.46*sin(.19*x+.16*z)+.32*cos(.34*x-.11*z)+.14*sin(.54*z-.37*x)
 var r=.04+(wave+smoothstep(59.,81.,z)*3.4+hill)*smoothstep(28.,35.,z)*smoothstep(4.,12.,bank(x,z))
 if z>76.:r=lerpf(r,3.44,smoothstep(76.,81.,z)*(1.-smoothstep(4.,7.,absf(x-AX))))
 if z>70.:r=lerpf(r,2.58,smoothstep(70.,73.,z)*(1.-smoothstep(77.,80.,z))*(1.-smoothstep(4.,7.,absf(x-29.55))))
 if z>=115.7:return 168.44
 if z>92.:return lerpf(r,3.44,smoothstep(92.,96.,z))
 if z<36. or z>78.:return r
 for site in SITES:
  var dx=absf(x-site.x);var dz=absf(z-site.y)
  if dx>7. or dz>6.:continue
  var extent=maxf(dx-(4.8 if site.x>0 else 3.),dz-1.65)
  r=lerpf(r,site.z,1.-smoothstep(0.,1.95,extent))
 return r
func floor_at(x,z):
 if z>92. and mill:return mill.floor_y(z)
 for c in FORDS:
  if absf(x-c)<1.68 and absf(z-56.)<5.:return .04+.59*cos((z-56.)*PI/10.)
 return height(x,z)
func ground(x,z):
 return height(x,z)-.94*(1.-smoothstep(1.63,3.,bank(x,z)))+maxf(0.,maxf(absf(x-6.)-38.,z-146.))*.78
func region(x,z):
 if z>=112.44:return "鸣泉高地"
 if z>92.:return "升降楼"
 for i in SITES.size():
  var c=SITES[i]
  if absf(x-c.x)<5.3 and absf(z-c.y)<3.95:return TITLES[i]
 if z<32.:return "枫庭山门"
 if bank(x,z)<4.8:
  for j in 3:
   if absf(x-FORDS[j])<2.:return ["杉影桥","朱桥","风见桥"][j]
  return "白川溪"
 if z<river(x):return "雾杉林" if x< -5. else ("芒草坡" if x>16. else "山麓古道")
 if x< -6.:return "竹风谷"
 if x>17.:return "望月台"
 return "稻荷社" if z>78. else "千灯参道"
func at(x,z):return Vector3(x,height(x,z),z)
func distance_path(x,z):
 var v=Vector2(x,z);var best=8000.
 for route in trails:
  for j in range(1,route.size()):
   best=minf(best,v.distance_squared_to(Geometry2D.get_closest_point_to_segment(v,route[j-1],route[j])))
 return sqrt(best)
func build(parent):
 g=parent;rng.seed=63819;details_init();load_stone()
 wood=g.surface("Aged chestnut");black=g.material("3c2820","oak.jpg")
 red=g.material("bd4222","oak.jpg");roof=g.material("334251","oak.jpg");brass=g.material("c59d53")
 rockmat=g.surface("rock_moss_set_02")
 for x in FORDS:
  var s=sign(x-AX)
  trails.append([Vector2(AX,28),Vector2(AX,34),Vector2(x-s*4.,40),Vector2(x,46),Vector2(x,65),Vector2(x-s*2.,73),Vector2(AX,81)])
 for z in [46.,66.]:trails.append([Vector2(-24.,z),Vector2(35.,z)])
 for site in SITES:
  trails.append([Vector2(site.x,66. if site.y>60. else 46.),Vector2(site.x,site.y)])
 terrain_mesh()
 for i in 3:bridge(FORDS[i],i)
 fence();scatter();landmarks();decoration();tiles();litter();margin();fox_pair();hamlet();add_mill();finish_detail();flush()
func terrain_mesh():
 var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var cols=133 if g.mobile else 177
 var rows=112 if g.mobile else 149
 for iz in rows:
  var z=28.+iz*74./(rows-1)
  for ix in cols:
   var x=-38.+ix*88./(cols-1)
   st.set_uv(Vector2(float(ix)/(cols-1),float(iz)/(rows-1)));st.add_vertex(Vector3(x,ground(x,z)-.012,z))
   if ix and iz:
    for k in [-cols-1,-cols,-1,-1,-cols,0]:st.add_index(iz*cols+ix+k)
 st.generate_normals();st.generate_tangents()
 var mat=ShaderMaterial.new()
 var code=Shader.new()
 code.code="""shader_type spatial;
 uniform sampler2D loam : source_color, filter_linear_mipmap,repeat_disable;
 uniform sampler2D detail : filter_linear_mipmap,repeat_enable;
 varying vec2 field;
 void vertex(){field=VERTEX.xz;}
 void fragment(){
  vec3 earth=texture(loam,UV).rgb;
  vec3 grit=texture(detail,field*.49).rgb;
  ALBEDO=earth*(.38+.61*grit.b);
  NORMAL_MAP=vec3(grit.rg,1.);NORMAL_MAP_DEPTH=.68;
  ROUGHNESS=.86;
 }"""
 mat.shader=code;mat.set_shader_parameter("loam",g.photo("loam"));mat.set_shader_parameter("detail",mineral_map)
 g.put(st.commit(),Vector3.ZERO,mat,self).layers=2
 var plane=PlaneMesh.new();plane.size=Vector2(85.,12.);plane.subdivide_width=72;plane.subdivide_depth=25
 var mat2=ShaderMaterial.new();mat2.shader=load("res://river.gdshader");mat2.set_shader_parameter("grain",mineral_map)
 var stream=g.put(plane,Vector3(6.,WATER,56.),mat2,self);stream.layers=2;stream.cast_shadow=0
 g.surfaces.append(mat2)
 river_mat=mat2

var river_mat
var reed_cells={}
# Index the original poses once. Only touch streamed-in stems near a footfall.
func index_reeds(node,items):
 for i in items.size():
  var p=items[i].origin
  if p.z<34. or p.z>61.:continue
  var key=Vector2i(floori(p.x/3.),floori(p.z/3.))
  if not reed_cells.has(key):reed_cells[key]=[]
  reed_cells[key].append([node,i,items[i]])

func collect_reeds(point,output):
 var cell=Vector2i(floori(point.x/3.),floori(point.y/3.))
 for x in range(-1,2):
  for z in range(-1,2):
   var key=cell+Vector2i(x,z)
   if not reed_cells.has(key):continue
   for item in reed_cells[key]:
    var p=item[2].origin
    var delta=Vector2(p.x,p.z)-point
    var length=delta.length()
    if length>2.95 or length<.001 or not item[0].multimesh:continue
    var axis=Vector3(delta.y,0.,-delta.x)/length
    output.append([item[0].multimesh,item[1],item[2],axis,length*.046,1.54*(1.-smoothstep(.65,3.,length))])

# Record only the parts emitted inside a wild bamboo grove. Preserve the
# original batch indices, materials and both RNG streams on desktop and mobile.
var bamboo_groves=[]
var servings=[[],[],[],[],[],[]]
var recording_grove
var bamboo_batches={}
func record_part(key,items,colored):
 if not bamboo_batches.has(key):
  bamboo_batches[key]={"items":items,"colored":colored,"node":null}
 var slot=items.size()-1
 var pose=items[slot][0] if colored else items[slot]
 recording_grove.parts.append([bamboo_batches[key],slot,pose])
 if key.begins_with("bamboo"):recording_grove.trunks.append(pose)

func batch(label,mesh,mat,pos,scale3,angles=Vector3.ZERO,range_end=0.):
 var cell=10. if g.mobile and label in ["fern","reed"] else (14. if label=="fern" else 20.)
 var key=label+str(Vector2i(floori(pos.x/cell),floori(pos.z/cell)))
 if not grouped.has(key):grouped[key]=[mesh,mat,range_end,[]]
 grouped[key][3].append(Transform3D(Basis.from_euler(angles)*Basis.from_scale(scale3),pos))
 if recording_grove!=null:record_part(key,grouped[key][3],false)
func flush():
 for key in grouped:
  var rec=grouped[key]
  var n=MultiMeshInstance3D.new();n.material_override=rec[1]
  n.visibility_range_end=rec[2];n.visibility_range_end_margin=3.
  if rec[2]>0.:n.cast_shadow=0;n.layers=2
  if g.mobile and key.begins_with("reed"):n.visibility_range_end=19.
  if g.mobile and key.begins_with("fern"):n.visibility_range_end=13.
  if key.begins_with("rock"):
   n.cast_shadow=0;n.visibility_range_end=51.
   if absf(rec[3][0].origin.z-56.)>18.:n.layers=2
  elif key.begins_with("canopy"):
   n.visibility_range_end=224. if rec[3][0].origin.y<65. else 74.
  elif key.begins_with("bark") or key.begins_with("bamboo"):
   n.visibility_range_end=54.
   n.cast_shadow=0

  if g.mobile:
   if key.begins_with("rock"):economical.append([n,n.visibility_range_end,30.])
   if key.begins_with("fern"):economical.append([n,n.visibility_range_end,10.])
   if key.begins_with("reed"):economical.append([n,n.visibility_range_end,12.])
   if key.begins_with("bamboo") or key.begins_with("bark"):economical.append([n,n.visibility_range_end,41.])
  if bamboo_batches.has(key):bamboo_batches[key].node=n
  if key.begins_with("reed"):index_reeds(n,rec[3])
  submit(n,rec[0],rec[3],false)
 grouped.clear()
func barrier(x,z,w,d):g.obstacle(Vector3(x,3.,z),Vector3(w,13.,d))
func rand(a,b):return rng.randf_range(a,b)
func stone(x,z,w,h):
 # Keep the three shallow channels open. Consume the same random value as a rock.
 if bank(x,z)<3.2 and (minf(absf(x+24.),minf(absf(x),absf(x-22.)))<3.3 or (bank(x,z)<1.9 and x>-27. and x<25.)):
  rand(.74,1.29);return
 var lod=w>1.92 or g.mobile or w<.71
 batch("rockLite" if lod else "rock",riverstone if lod else g.boulder,rockmat,Vector3(x,ground(x,z)+.04,z),Vector3(w,h,w*rand(.74,1.29)),Vector3(0,rand(0.,TAU),.12))
func fence():
 barrier(-33.,60.,1.,68.);barrier(45.,60.,1.,68.)
 barrier(-18.8,27.95,29.4,.28);barrier(29.45,27.95,29.9,.28)
 # The stream blocks walking, while arrows can reach the exposed back.
 var stream_wall=StaticBody3D.new();stream_wall.collision_layer=8;add_child(stream_wall)
 for n in 152:
  var x=-31.75+.5*n
  if absf(fposmod(x-AX+12.,24.)-12.)>1.57:
   var c=CollisionShape3D.new();c.shape=BoxShape3D.new();c.shape.size=Vector3(.504,13.,5.04)
   c.position=Vector3(x,3.,river(x));stream_wall.add_child(c)
 for i in 161:
  var x=-33.+i*.49;var z=river(x)
  if absf(fposmod(x-AX+12.,24.)-12.)<1.64:continue
  for s in [-1,1]:stone(x,z+s*rand(2.25,2.78),rand(.53,1.04),rand(.42,.96))
 for i in 255:
  var x=rand(-36.,48.);var z=rand(27.,96.)
  if i<130:x=(-33.7 if i%2 else 45.7)+rand(-.48,.48)
  elif i<194:z=(147. if absf(x-AX)<10. else 125. if absf(x-AX)<22. else 93.7)+rand(-.4,1.1)
  else:
   if x> -4.5 and x<15.:continue
   z=26.45
  stone(x,z,rand(2.15,4.3),rand(1.4,4.8));tree(x,z,rand(7.,15.),0,false)
func bridge(x,i):
 bridge_trim(x)
 var rail=red if i==1 else wood
 var plank=g.material("b57c58","oak.jpg");plank.metallic_specular=.12;plank.roughness=.82
 for j in 40:
  var z=51.125+j*.25
  var tilt=.183*sin((z-56.)*PI/10.)
  var y=floor_at(x,z)
  g.beam(x,y-.08,z,3.25,.145,.244,plank,tilt)
  for s in [-1,1]:
   for off in [.19,.86]:g.beam(x+s*1.51,y+off,z,.11,.115,.268,rail,tilt)
   g.beam(x+s*1.38,y-.24,z,.24,.31,.268,black,tilt)
 for s in [-1,1]:
  barrier(x+s*1.51,56.,.11,10.)
  for j in 9:
   var z=51.+1.25*j;var y=floor_at(x,z)
   g.beam(x+s*1.51,y+.35,z,.155,1.49,.155,rail)
   g.beam(x+s*1.51,y+1.11,z,.195,.079,.195,brass)
   if j in [0,8]:lamp(x+s*1.51,z,1.46)


func tree(x,z,h,t,solid=true):
 if solid:x=clear_route(x,z)
 if solid and z>58. and z<93. and absf(x-AX)<(z-52.)*.36+2.2:
  h=minf(h,3.5+(z-58.)*.114)
  if x>AX and x-AX<(z-52.)*.245+1.3:h*=.82
 var key="canopy"+str(t)
 if not catalog.has(key):
  var m=g.material(["507363","9c502f","a96932","66814f"][t],"tree.png")
  m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR;m.alpha_scissor_threshold=.46
  m.roughness=1.;m.metallic_specular=.0
  var q=crown()
  catalog[key]=[q,m]
  var c=CylinderMesh.new();c.height=1.;c.top_radius=.24;c.bottom_radius=.5;c.radial_segments=7 if g.mobile else 9;c.cap_bottom=false
  catalog["bark"]=c
 var p=at(x,z);var angle=rand(0.,3.)
 for j in 2:
  batch(key,catalog[key][0],catalog[key][1],p+Vector3.UP*h*.399,Vector3(h*1.05,h,dice(.52,1.25)*h),Vector3(0,angle+PI*.5*j,0))
 batch("bark",catalog["bark"],bark,p+Vector3.UP*h*.245,Vector3(.054*h,h*.55,.054*h))
 if solid:
  branches(p,h,angle,key)
  barrier(x,z,.044*h,.044*h)
  if z<94 and h>4.2 and bank(x,z)>2.2:
   # Buttress roots have their own deterministic angles, not the ecology RNG.
   for k in (2 if g.mobile else 4):
    var a=angle+2.4*k
    var r=Vector3(cos(a),0,sin(a))
    var tip=p+r*minf(.74,h*(.069+.015*cos(7.*a)))
    tip.y=height(tip.x,tip.z)-.039
    var d=tip-(p+Vector3.UP*.39)
    var b=Basis(Quaternion(Vector3.UP,d.normalized()))*Basis.from_scale(Vector3(.021*h,d.length(),.019*h))
    instance("limb",catalog.bark,tip-d*.5,b,Color("39281c"),31.)
func clear_route(x,z):
 if z<59. or z>92. or x>2. or x< -22.:return x
 for r in [[-7.15,95.1,-1.45,62.],[-9.75,95.1,-16.45,71.],[-8.45,94.,-8.45,79.]]:
  if z<r[3]-1.8:continue
  var center=lerpf(r[0],r[2],clampf((r[1]-z)/(r[1]-r[3]),0.,1.))
  if absf(x-center)<2.25:x=center+(2.32 if x>=center else -2.32)
 return x
func grove(x,z):
 if x< -7 and z>60:x=minf(-7.02,clear_route(x,z))
 var h=rand(4.8,9.4)
 if x< -7 and z>60:
  recording_grove={"p":at(x,z),"parts":[],"trunks":[]}
  var c=catalog.reed_pole
  var green=jade
  for j in 5:
   var px=x+rand(-.43,.43);var pz=z+rand(-.43,.43)
   var p=at(px,pz)
   batch("bamboo",c,green,p+Vector3.UP*h*.485,Vector3(.105,h,.105),Vector3(.021*j,0.,.044*(j-2)))
   var lean=Basis.from_euler(Vector3(.021*j,0.,.044*(j-2)))
   if j%2==0:
    for extent in [dice(1.55,3.45),h*.738]:
     bamboo_fan(p+Vector3.UP*h*.485+lean*Vector3.UP*(extent-h*.485),dice(0.,TAU))
  var pair=catalog["canopy0"]
  var az=rand(0.,PI)
  for j in 2:batch("canopy0",pair[0],pair[1],at(x,z)+Vector3.UP*h*.773,Vector3(h*.89,h*.55,h*.72),Vector3(0,az+j*PI*.5,0))
  bamboo_groves.append(recording_grove)
  recording_grove=null
 else:tree(x,z,h,0 if x< -7 else rng.randi_range(1,3))
func scatter():
 var clump=SurfaceTool.new();clump.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 7:
  var d=Vector3(cos(i*2.4),0,sin(i*2.4))
  var r=Vector3.UP.cross(d)*.012
  var p=d*rand(.05,.27)
  var length=rand(.34,.86)
  plume(clump,p,d,length,r)
  if i%2 and not g.mobile:plume(clump,p+d*.054,d.rotated(Vector3.UP,.5),length*.82,r*.85)
 var grass=clump.commit()
 var m=StandardMaterial3D.new();m.vertex_color_use_as_albedo=true;m.cull_mode=BaseMaterial3D.CULL_DISABLED
 for i in 8200:
  var x=rand(-32.,44.);var z=rand(28.4,92.)
  if (absf(x+8.)<4.1 and absf(z-50.)<2.45) or (absf(x-19.)<5.1 and absf(z-42.)<2.1) or (absf(x+11.)<3.55 and absf(z-72.)<3.1):continue
  var d=distance_path(x,z)
  if d<1.61 or bank(x,z)<2.86 or (x>0 and x<11 and z>79.) or (x>23 and z>71 and z<78.):continue
  if i<570 and not (x>14. and z<51. and x<39.):
   if z>37. and z<56. and minf(absf(x+24.),minf(absf(x),absf(x-22.)))<8.45:continue
   if i%5==0:
    var r=rand(.73,1.75)
    stone(x,z,r,r*rand(.68,1.27));barrier(x,z,r*.65,r*.65)
   else:grove(x,z)
  elif i<1600 and x<18.:
   var w=rand(.52,1.14)
   batch("fern",g.frond,g.material("99a862","fern.jpg"),at(x,z)+Vector3.UP*.21*w,Vector3(w,w*.53,w),Vector3(0,rand(0.,TAU),0),17.)
  else:
   var w=rand(.52,1.28)
   var h=rand(.59,1.3) if x>14. and z<52. else rand(.22,.79)
   batch("reed",grass,m,at(x,z)-Vector3.UP*.06,Vector3(w,h,w),Vector3(0,rand(0.,TAU),0),28.)
func lamp(x,z,h):
 var y=height(x,z)+h
 lantern(x,y,z,h)
 deco(ashlar,x,y-h+.033,z,.468,.096,.468)
 staff(copper,x,y-h+.39,z,.171,.056)
 g.beam(x,height(x,z)+h*.5,z,.105,h,.105,black)
 g.beam(x,y,z,.32,.44,.32,g.material("ffa242","",.88))
 for s in [-1,1]:
  g.beam(x,y+s*.24,z,.47,.067,.47,roof)
  for t in [-1,1]:g.beam(x+s*.167,y,z+t*.167,.026,.45,.026,black)
 g.halo(Vector3(x,y,z),2.18)
 g.light(Vector3(x,y,z),3.95,1.72)
 g.get_child(-1).distance_fade_enabled=true
 g.get_child(-1).distance_fade_begin=14.
 g.get_child(-1).distance_fade_length=6.
func gate(x,z,h):
 var y=height(x,z)
 lintel(x,z,y,h)
 for s in [-1,1]:
  var px=x+s*1.94
  barrier(px,z,.32,.34)
  batch("vermilion",cylinder,red,Vector3(px,y+h*.5,z),Vector3(.347,h+.74,.347))
  batch("plinth",cylinder,black,Vector3(px,y+.29,z),Vector3(.394,.91,.394))
  staff(copper,px,y+.78,z,.41,.065)
  for t in [-1,1]:
   deco(black,px,y+h-.398,z+t*.166,.272,.197,.039)
   deco(copper,px,y+h-.398,z+t*.19,.061,.061,.016,0,PI*.25)
   deco(ashlar,px+t*.125,y+.124,z,.244,.198,.49)
  staff(ashlar,px,y+.239,z,.57,.081)
  staff(black,px,y+.315,z,.46,.061)
  g.beam(x+s*1.53,y+h+.42,z,3.19,.18,.53,roof,0.,s*.055)
 g.beam(x,y+h+.21,z,5.85,.23,.355,red)
 g.beam(x,y+h-.41,z,4.97,.175,.21,red)
 g.beam(x,y+h-.09,z,.57,.81,.29,black)
func landmarks():
 gate(AX,28.38,3.05)
 for s in [-1,1]:
  lamp(AX+s*1.54,30.,1.43)
  for z in [38.,45.,67.,74.,80.]:lamp(AX+s*1.68,z,1.36)
 for z in [68.,71.,74.,77.,80.]:gate(AX,z,3.32)
 hall(AX,85.7,true)
 hall(29.55,75.,false)
func hall(x,z,shrine):
 temple(x,z,shrine)
 var y=height(x,z)
 var paint=red if shrine else wood
 for s in [-1,1]:
  for t in [-1,1]:
   var px=x+s*3.5;var pz=z+t*2.2
   barrier(px,pz,.31,.31)
   g.beam(px,y+1.4,pz,.29,4.,.29,paint)
   g.beam(px,y+2.84,pz,.64,.21,.64,black)
  g.beam(x,y+3.16,z+s*2.2,8.3,.26,.26,paint)
  g.beam(x,y+3.78,z+s*1.61,9.,.21,3.51,roof,s*.39)
  g.beam(x,y+3.07,z+s*3.21,9.2,.18,.24,black)
  for k in 40:g.beam(x-4.35+k*.222,y+3.928,z+s*1.62,.085,.092,3.56,roof,s*.39)
  lamp(x+s*3.05,z-2.23,2.29)
  if shrine:
   g.beam(x+s*3.48,y+1.44,z,.23,3.46,4.5,black)
   barrier(x+s*3.48,z,.23,4.5)
 g.beam(x,y+4.54,z,9.3,.25,.29,roof)
 if shrine:
  g.beam(x,y+1.,z+.85,7.,4.,2.76,black)
  barrier(x,z+.85,7.,2.76)
  g.beam(x,y+1.59,z-.59,6.85,2.23,.04,g.surface("Shoji"))
  for j in 39:g.beam(x-3.36+j*.177,y+1.59,z-.65,.049,2.34,.09,paint)
  for j in 7:g.beam(x,y+.49+j*.366,z-.73,6.92,.056,.094,paint)
  g.beam(x,y+1.48,z-.84,1.89,3.09,.14,black)
  g.beam(x,y+.42,z-1.45,2.12,.83,.84,wood)
  barrier(x,z-1.4,2.15,.93)


func decoration():
 for c in FORDS:
  for s in [-1,1]:
   for t in [-1,1]:
    var x=c+s*1.51;var z=56.+t*5.
    for j in 4:g.beam(x,1.351+j*.075,z,.334,.014,.334,black)
    for j in 5:
     var xx=x+s*(.76+j*.42)
     var zz=river(xx)+t*3.35
     batch("fern",g.frond,g.material("99a862","fern.jpg"),at(xx,zz)+Vector3.UP*.14,Vector3(.96,.55,.96),Vector3(0,rand(0.,TAU),0),24.)
 for i in 43:
  var x=rand(-31.,42.)
  if absf(fposmod(x-AX+12.,24.)-12.)<2.:continue
  stone(x,river(x)+rand(-1.8,1.8),rand(.32,1.3),rand(1.,1.85))
 for s in [-1,1]:
  for j in 3:
   var x=AX+s*(2.48+j*.5)
   g.beam(x,4.68,83.29,.36,1.23,.046,red)
   g.beam(x,4.68,83.25,.105,.55,.015,brass)
  var x=AX+s*.57
  g.beam(x,5.22,83.63,.053,1.89,.053,brass)
  g.beam(x,5.95,83.63,.154,.14,.154,brass)
  g.beam(AX+s*3.46,4.49,85.64,.34,.16,4.51,red)
  g.beam(29.55+s*3.49,3.33,75.,.12,.11,4.45,wood)
  for j in 14:g.beam(29.55+s*3.49,2.99,72.94+j*.315,.057,.77,.057,black)
  for j in 5:
   var z=68.+j*3.
   var x0=AX+s*2.58
   var y=height(x0,z)
   g.beam(x0,y+.94,z,.082,2.17,.081,black)
   g.beam(x0,y+1.51,z,.091,1.05,.436,red)
   for k in [1,2]:g.beam(x0,y+1.91-k*.11,z,.095,.037,.446,brass)
 for a in [Vector2(29.55,75.),Vector2(AX,85.7)]:
  for i in 18:
   g.beam(a.x-3.23+i*.38,height(a.x,a.y)+.005,a.y,.363,.042,4.51,wood)
  for side in [-1,1]:
   var q=a.x+3.5*side;var y=height(a.x,a.y)
   for j in [-1,1]:
    g.beam(q,y+2.72,a.y+j*2.2,.43,.14,.47,brass)
    g.beam(q,y+.22,a.y+j*2.2,.49,.53,.48,black)
 g.light(Vector3(AX,5.85,82.32),6.2,4.1)
 g.light(Vector3(29.55,4.95,74.15),5.3,3.2)

# Local ornament batches are kept out of the river reflection and shadow pass.
var bark
var jade
var mineral_map
var detail_rng=RandomNumberGenerator.new()
var cylinder
var accents
var rust
var ashlar
var straw
var ivory
var copper
var coal
var cap
func details_init():
 detail_rng.seed=6083;mineral_map=g.photo("schist")
 # Three rows per internode, displaced to the ridge and its shoulders in the shader.
 var pole=CylinderMesh.new();pole.height=1.;pole.top_radius=.24;pole.bottom_radius=.5
 pole.cap_bottom=false;pole.radial_segments=7 if g.mobile else 9
 pole.rings=17 if g.mobile else 26
 # Keep both end shoulders and the cap. From a distance, shade the joints
 # on a single tapered span instead of drawing every intermediate ring.
 var a=pole.get_mesh_arrays()
 var facets=pole.radial_segments
 var step=facets+1
 var far_idx=PackedInt32Array()
 for pair in [[0,1],[1,pole.rings],[pole.rings,pole.rings+1]]:
  for i in facets:
   var v=pair[0]*step+i;var w=pair[1]*step+i
   far_idx.append_array(PackedInt32Array([v,v+1,w,v+1,w+1,w]))
 far_idx.append_array(a[Mesh.ARRAY_INDEX].slice((pole.rings+1)*facets*6))
 var pole_mesh=ArrayMesh.new()
 pole_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{.011:far_idx})
 catalog.reed_pole=pole_mesh
 bark=bark_material(false);jade=bark_material(true)
 jade.set_shader_parameter("segments",6. if g.mobile else 9.)
 cylinder=CylinderMesh.new();cylinder.height=1.;cylinder.top_radius=.5;cylinder.bottom_radius=.5;cylinder.radial_segments=10
 cap=CylinderMesh.new();cap.height=1.;cap.top_radius=.15;cap.bottom_radius=.5;cap.radial_segments=4
 accents=BoxMesh.new()
 rust=g.material("982c18","oak.jpg")
 ashlar=g.material("776f5e","oak.jpg")
 straw=g.material("dda75f","oak.jpg")
 ivory=g.material("fff2cd","",.22)
 copper=g.material("d4a65e","",.06);copper.metallic=.47;copper.roughness=.36
 coal=g.material("262127")
func deco(m,x,y,z,a,b,c,rx=0.,rz=0.):
 instance("trim",accents,Vector3(x,y,z),Basis.from_euler(Vector3(rx,0,rz))*Basis.from_scale(Vector3(a,b,c)),m.albedo_color,32.)
func staff(m,x,y,z,r,h):
 instance("posts",cylinder,Vector3(x,y,z),Basis.from_scale(Vector3(r,h,r)),m.albedo_color,32.)
func lantern(x,y,z,h):
 var foot=y-h
 for a in [[.11,.22,.39],[.24,.062,.45],[.318,.116,.275]]:
  staff(ashlar,x,foot+a[0],z,a[2]*1.12,a[1])
 for side in [-1,1]:
  for j in [-1,1]:
   deco(black,x+.165*side,y+.112*j,z,.014,.018,.32)
   deco(black,x,y+.112*j,z+.165*side,.32,.018,.014)
  deco(black,x,y,z+.166*side,.018,.44,.016)
  deco(black,x+.166*side,y,z,.016,.44,.018)
 for j in [-1,1]:
  deco(copper,x,y+.209*j,z,.355,.022,.355)
 batch("stonecap",cap,roof,Vector3(x,y+.341,z),Vector3(.765,.18,.765),Vector3(0,PI/4,0),34.)
 staff(copper,x,y+.452,z,.089,.097)
 staff(black,x,y-.35,z,.186,.128)
func festoon(x,y,z,width,sag):
 for i in 22:
  var a=i/22.;var b=(i+1)/22.
  var start=y-4.*sag*a*(1.-a);var end=y-4.*sag*b*(1.-b)
  var run=width/22.
  var px=x+width*((a+b)*.5-.5)
  deco(straw,px,(start+end)*.5,z,run*1.085,.058,.059,0,atan2(end-start,run))
  for k in 3:
   if g.mobile and k==1:continue
   var offset=run*(k-1)/3.
   deco(wood,px+offset,(start+end)*.5+offset*(end-start)/run,z-.033,.012,.063,.009,0,.39+atan2(end-start,run))
 for i in range(1,8):
  var t=i/8.
  var px=x+(t-.5)*width;var py=y-4.*sag*t*(1.-t)
  if i%2:
   for j in 3:
    deco(ivory,px+.036*(j%2),py-.062-j*.088,z,.071,.133,.014,0,.41 if j%2 else -.41)
  else:
   staff(straw,px,py-.103,z,.064,.22)
   staff(rust,px,py-.072,z,.075,.036)
func lintel(x,z,y,h):
 for s in [-1,1]:
  var px=x+s*1.94
  staff(ashlar,px,y+.083,z,.621,.185)
  staff(black,px,y+.22,z,.518,.129)
  staff(copper,px,y+.85,z,.381,.034)
  staff(black,px,y+h-.023,z,.52,.114)
  staff(copper,px,y+h-.104,z,.404,.048)
  for t in [-1,1]:
   for yy in [h+.21,h-.41]:
    deco(copper,px,y+yy,z+t*.199,.112,.112,.019,0,PI*.25)
   deco(black,x+s*1.54,y+h+.539,z+.19*t,3.16,.076,.148,0,s*.055)
   deco(copper,x+s*.256,y+h-.09,z+.156*t,.029,.799,.027)
   for q in [-1,1]:deco(copper,x,y+h-.09+.383*q,z+.156*t,.526,.032,.024)
 if z>30:
  festoon(x,y+h-.52,z-.1,3.76,.24)
 for sign_z in [-1,1]:crest(x,y+h-.09,z+.163*sign_z)
func temple(x,z,shrine):
 var y=height(x,z)
 for side in [-1,1]:
  for t in [-1,1]:
   var px=x+3.5*side;var pz=z+2.2*t
   for k in 3:
    deco(wood,px,y+2.59+k*.136,pz,.44+.17*k,.094,.68+.22*k)
    deco(black,px,y+2.648+k*.136,pz,.66+.16*k,.062,.46+.18*k)
   deco(copper,px,y+.56,pz,.345,.052,.345)
   deco(black,px,y+2.56,pz,.38,.11,.38)
   deco(ashlar,px,y+.142,pz,.55,.317,.55)
   deco(black,px,y+.319,pz,.459,.068,.459)
   for a in [-1,1]:
    deco(copper,px+.18*a,y+.425,pz,.031,.15,.23)
    deco(copper,px,y+.425,pz+.18*a,.23,.15,.031)
   deco(wood,px-side*.402,y+2.389,pz,1.11,.147,.166,0,-.674*side)
   deco(wood,px,y+2.357,pz-t*.391,.145,.155,1.08,.718*t)
   deco(roof,x+side*4.46,y+3.9,z+t*1.62,.195,.26,3.61,t*.39)
   deco(copper,x+side*4.46,y+3.065,z+t*3.24,.19,.129,.082)
  for i in 26:
   var tx=x-4.15+i*.332
   batch("tileEdge",cylinder,roof,Vector3(tx,y+3.189,z+side*3.346),Vector3(.113,.102,.113),Vector3(PI*.5,0,0),28.)
   var px=x-4.15+i*.332
   deco(wood,px,y+3.279,z+side*2.39,.088,.105,1.97,side*.39)
   deco(straw,px,y+2.91,z+side*3.27,.093,.102,.05)
  deco(wood,x,y+2.969,z+side*3.12,9.,.081,.16)
  deco(copper,x,y+3.122,z+side*3.352,9.1,.033,.024)
  deco(roof,x+side*4.38,y+4.732,z,.42,.183,.31,0,side*.33)
  staff(copper,x+side*4.51,y+4.886,z,.127,.268)
  for j in 6:
   deco(black,x+side*3.505,y+3.23+.19*j,z,.187,.2,4.49-j*.721)
 if not shrine:
  for side in [-1,1]:
   for j in range(4):
    deco(ashlar,x+side*3.51,y+.042,z-1.65+j*1.1,.47,.15,1.08)
   for t in [-1,1]:
    deco(copper,x+side*3.5,y+2.37,z+2.2*t,.319,.081,.317)
  return
 for side in [-1,1]:
  deco(copper,x+.675*side,y+2.65,z-2.322,.03,.515,.014)
  deco(copper,x,y+2.65+.233*side,z-2.322,1.37,.029,.014)
  for k in 4:
   deco(wood,x+side*.413,y+1.037+k*.406,z-.935,.759,.042,.042)
  deco(coal,x+side*.043,y+1.48,z-.931,.041,2.47,.04)
  for k in 3:
   var xx=x+side*(2.48+k*.5)
   deco(straw,xx,y+1.64,z-2.46,.35,.047,.064)
   for t in [-1,1]:deco(black,xx+.139*t,y+1.24,z-2.447,.019,1.17,.019)
   crest(xx,y+1.053,z-2.49)
 festoon(x,y+2.31,z-2.175,6.83,.29)
 for k in [-1,1]:
  var px=x+k*.74
  for i in 4:
   deco(wood,px,y+.89+i*.39,z-.938,.082,.371,.074)
  for i in 3:
   deco(copper,px,y+.94+i*.56,z-.985,.17,.082,.02)
  deco(red,x+k*1.006,y+1.49,z-.93,.133,2.99,.13)
  for yy in [.1,.8]:deco(black,x,y+yy,z-1.49,2.2,.071,.93)
  deco(copper,x+k*.939,y+.437,z-1.89,.076,.664,.03)
  deco(wood,x+k*.615,y+1.751,z-1.11,.04,1.61,.045)
  staff(straw,x+k*.615,y+1.22,z-1.11,.12,.356)
  staff(copper,x+k*.615,y+2.401,z-1.11,.212,.231)
  staff(black,x+k*.615,y+2.31,z-1.11,.271,.062)
 for i in 21:deco(wood,x-.93+i*.093,y+.887,z-1.49,.044,.06,.781)
 for j in 3:
  deco(copper if j!=1 else coal,x,y+.41,z-1.898,.29-j*.063,.29-j*.063,.04+j*.02,0,PI*.25)
func bridge_trim(x):
 for side in [-1,1]:
  var px=x+side*1.51
  for j in 9:
   var z=51.+j*1.25;var y=floor_at(x,z)
   for off in [.07,.74,1.01]:deco(black,px,y+off,z,.189,.05,.189)
  for j in 40:
   var z=51.125+.25*j;var y=floor_at(x,z)
   var tilt=.183*sin((z-56.)*PI/10.)
   deco(black,px,y+.941,z,.153,.055,.271,tilt)
   if j%5!=0:deco(rust if x==AX else wood,px,y+.52,z,.052,.593,.051)
   deco(copper,x+side*1.24,y-.001,z,.034,.012,.034)


var detail_groups={}
var detail_mat
func instance(label,mesh,pos,basis,color,reach):
 var cell=11. if g.mobile and label in ["pebble","leaves","sprig","limb"] else 22.
 var key=label+str(Vector2i(floori((pos.x+6.)/cell),floori((pos.z-25.)/cell)))
 if not detail_groups.has(key):detail_groups[key]=[mesh,reach,[]]
 detail_groups[key][2].append([Transform3D(basis,pos),color])
 if recording_grove!=null:record_part(key,detail_groups[key][2],true)
func finish_detail():
 detail_mat=StandardMaterial3D.new()
 detail_mat.vertex_color_use_as_albedo=true
 detail_mat.vertex_color_is_srgb=true
 detail_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 detail_mat.roughness=.77
 for key in detail_groups:
  var rec=detail_groups[key]
  var n=MultiMeshInstance3D.new();n.material_override=catalog["slate"] if key.begins_with("slab") else detail_mat
  n.layers=2;n.cast_shadow=0;n.visibility_range_end=rec[1];n.visibility_range_end_margin=3.
  if g.mobile:
   if key.begins_with("pebble") or key.begins_with("leaves"):n.visibility_range_end=12.
   if key.begins_with("limb") or key.begins_with("sprig"):n.visibility_range_end=21.
  if key.begins_with("step") or key.begins_with("limb") or key.begins_with("stonefox") or key.begins_with("trim") or key.begins_with("posts"):n.material_override=catalog["slate"]
  if g.mobile:
   var end=n.visibility_range_end
   var close=0. if key.begins_with("pebble") or key.begins_with("leaves") else minf(end,22.)
   if key.begins_with("limb") or key.begins_with("sprig"):close=11.
   economical.append([n,end,close])
  if bamboo_batches.has(key):bamboo_batches[key].node=n
  submit(n,rec[0],rec[2],true)
 detail_groups.clear()
func dice(a,b):return detail_rng.randf_range(a,b)
func limb(a,b,r,tint):
 var d=b-a
 var tr=Basis(Quaternion(Vector3.UP,d.normalized()))*Basis.from_scale(Vector3(r,d.length(),r))
 instance("limb",catalog["bark"],(a+b)*.5,tr,tint,31.)
func branches(p,h,angle,current_crown):
 if h>10.2 or p.z>91. or p.x< -31. or p.x>43.:return
 for j in 4:
  var yaw=angle+j*2.4
  var v=Vector3(cos(yaw),0,sin(yaw))
  var root=p+v*(h*.101)
  root.y=height(root.x,root.z)-.09
  limb(p+Vector3.UP*h*.036,root,h*.033,Color("493328"))
  var start=p+Vector3.UP*h*(.301+j*.046)
  var knee=start+(v*.073+Vector3.UP*dice(.091,.133))*h
  limb(start,knee,h*.019,Color("301f1a"))
  var end=knee+(v*.077+Vector3.UP*.125)*h
  limb(knee,end,h*.009,Color("301f1a"))
  if j%2==0:
   var pair=catalog[current_crown]
   batch(current_crown,pair[0],pair[1],end-Vector3.UP*h*.066,Vector3(h*.51,h*.405,h*.42),Vector3(.19,yaw+.96,0.))
  limb(knee,knee+(v.rotated(Vector3.UP,1.21)*.068+Vector3.UP*.078)*h,h*.006,Color("32251e"))
func bamboo_fan(p,angle):
 if not catalog.has("sprig"):
  var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
  for i in 15:
   var a=i*.44
   var v=Vector3(cos(a),dice(-.85,.06),sin(a))
   var b=v*dice(.07,.31)
   var mid=b+v*.29+Vector3.UP*.12
   var r=v.cross(Vector3.UP)*.044
   for pt in [b,mid-r,mid+r,mid+r,mid-r,b+v*.59]:
    st.set_normal(Vector3.UP);st.add_vertex(pt)
  catalog["sprig"]=st.commit()
 var v=Vector3(cos(angle),.26,sin(angle))
 limb(p,p+v*.73,.031,Color("77834d"))
 instance("sprig",catalog["sprig"],p+v*.62,Basis(Vector3.UP,angle),Color("7f9547").darkened(dice(0.,.35)),27.)
func tiles():
 # Build shallow chamfers and chipped corners once per slab pattern.
 for i in 3:
  var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
  var rim=[]
  for pt in [Vector2(-.49,-.39),Vector2(-.38,-.49),Vector2(.37,-.49),Vector2(.49,-.36),Vector2(.49,.39),Vector2(.37,.49),Vector2(-.42,.49),Vector2(-.49,.41)]:
   rim.append(Vector3(pt.x+dice(-.012,.012),0,pt.y+dice(-.012,.012)))
  for j in 8:
   var a=rim[j];var b=rim[(j+1)%8]
   var c=a*.96+Vector3.UP*.14;var d=b*.96+Vector3.UP*.14
   var e=a-Vector3.UP;var f=b-Vector3.UP
   for pt in [c,b,d,c,a,b,c,d,Vector3.UP*.14,a,f,b,a,e,f]:
    st.set_uv(Vector2(pt.x,pt.z))
    st.add_vertex(pt)
  st.generate_normals()
  catalog["slab"+str(i)]=st.commit()
 catalog["slate"]=timber_shader()
 for j in 38:
  var z=66.7+j*.446
  var a=height(AX,z);var b=height(AX,z+.2)-height(AX,z-.2)
  var slope=-atan(b/.4)
  var split=.34*sin(j*13.7)
  for t in [-1,1]:
   var w=1.376-split*t
   var key="slab"+str((j+t+1)%3)
   instance(key,catalog[key],Vector3(AX+split+t*w*.5,a+.008,z),Basis(Vector3.RIGHT,slope)*Basis.from_scale(Vector3(w-.004,.146,.45)),Color("a69b89").darkened(absf(split)*.36),43.)
 for c in FORDS:
  for direction in [-1,1]:
   for j in range(9 if direction<0 else 7):
    var z=56.+direction*(5.24+j*.49)
    var joint=dice(-.32,.33)
    for side in [-1,1]:
     var w=1.11-joint*side
     slab(c+joint+side*w*.5,z,w-.019,.478)
 for j in 32:
  var z=28.26+j*.54
  if j in [10,11,12,13,14,15,16,17,18,19,20,21,22,23]:continue
  var split=dice(-.41,.41)
  for side in [-1,1]:
   var w=1.08-side*split
   slab(AX+split+side*w*.5,z,w-.02,.528)
func slab(x,z,w,d):
 var key="slab"+str(detail_rng.randi_range(0,2))
 var rise=height(x,z+.25)-height(x,z-.25)
 var bank_slope=height(x+.5,z)-height(x-.5,z)
 var mat=Basis.from_euler(Vector3(-atan(2.*rise),dice(-.009,.009),atan(bank_slope)))*Basis.from_scale(Vector3(w,.134,d))
 instance(key,catalog[key],at(x,z)+Vector3.UP*.016,mat,Color("d3caba").darkened(dice(.015,.175)),30.)
func litter():
 var leaf=SurfaceTool.new();leaf.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in 5:
  var dir=Vector3.FORWARD.rotated(Vector3.UP,(j-2)*.64)
  var r=dir.cross(Vector3.UP)*.018
  var b=dir*(.077-.011*abs(j-2))
  for v in [Vector3.ZERO,b*.57+r,b+Vector3.UP*.012,Vector3.ZERO,b+Vector3.UP*.012,b*.57-r]:
   leaf.set_normal(Vector3.UP);leaf.add_vertex(v)
 var mesh=leaf.commit()
 var palette=[Color("be4b22"),Color("dd8024"),Color("872c16"),Color("cf992b"),Color("984124")]
 for j in 225:
  var x=AX+dice(-3.4,3.4);var z=dice(29.,83.)
  if j%3==1:x=29.55+dice(-2.19,2.19)
  if j%3==2:x=dice(-21.,32.);z=(46. if j%2 else 66.)+dice(-1.5,1.5)
  for i in 7:
   var px=x+dice(-.44,.44);var pz=z+dice(-.61,.61)
   if bank(px,pz)<2.89:continue
   var py=height(px,pz)+.007
   if absf(px-AX)<1.37 and pz>=66.49 and pz<82.96:py+=.027
   elif absf(px-AX)<1.1 and (pz<33.4 or (pz>40.99 and pz<45.3)):py+=.039
   elif absf(fposmod(px-AX+12.,24.)-12.)<1.11 and absf(pz-56.)>=5. and absf(pz-56.)<9.4:py+=.038
   elif bank(px,pz)<3.15:continue
   var tr=Basis(Vector3.UP,dice(0.,TAU)).scaled(Vector3.ONE*dice(.62,1.5))
   instance("leaves",mesh,Vector3(px,py,pz),tr,palette[detail_rng.randi_range(0,4)],19.)


func crown():
 # UV hull excludes the old flat trunk. The live timber meets the fork at v=.57.
 var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var hull=[Vector2(.21,.43),Vector2(.26,.1),Vector2(.68,.1),Vector2(.77,.24),Vector2(.74,.53),Vector2(.51,.56),Vector2(.43,.647),Vector2(.3,.645)]
 for j in hull.size():
  for p in [Vector2(.474,.349),hull[j],hull[(j+1)%hull.size()]]:
   st.set_uv(p);st.set_normal(Vector3.UP.lerp(Vector3(0,0,1),p.y).normalized())
   st.add_vertex(Vector3(p.x-.46,.57-p.y,.14 if p.y==.349 else 0.))
 return st.commit()
func plume(st,p,d,h,r):
 var a=p+d*.057+Vector3.UP*h*.61
 var b=p+d*.24+Vector3.UP*h
 var shade=Color("314429")
 var crown_color=Color("b9b575").lerp(Color("efe0ad"),h*.52)
 for v in [p-r,p+r,a-r*.68,a-r*.68,p+r,a+r*.68,a-r*.68,a+r*.68,b]:
  st.set_color(shade.lerp(crown_color,clampf(v.y/h,0.,1.)))
  st.set_normal(Vector3.UP.lerp(d,.31).normalized());st.add_vertex(v)
func timber_shader():
 var mat=ShaderMaterial.new();var sh=Shader.new()
 sh.code="""shader_type spatial;
 render_mode cull_disabled,specular_disabled;
 uniform sampler2D packed_grit : filter_linear_mipmap, repeat_enable;
 varying vec3 pt;
 void vertex(){pt=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
 void fragment(){
  vec3 rock=texture(packed_grit,(pt.xz+pt.y*vec2(.35,.74))*.52).rgb;
  ALBEDO=COLOR.rgb*(.34+.66*rock.b);
  ROUGHNESS=.74+.19*rock.b;
 }"""
 mat.shader=sh;mat.set_shader_parameter("packed_grit",mineral_map)
 return mat


func bark_material(bamboo):
 var m=ShaderMaterial.new()
 var sh=Shader.new()
 sh.code="""shader_type spatial;
 render_mode specular_disabled;
 uniform sampler2D grain : filter_linear_mipmap,repeat_enable;
 uniform bool green;
 varying vec3 base;
 varying float axial;
 uniform float segments=9.;
 void vertex(){
  axial=0.;
  if(green){
   float u=(VERTEX.y+.5)*segments;
   float delta=u-round(u);
   axial=u-delta*.84;
   VERTEX.y=axial/segments-.5;
   float radius=mix(.5,.24,axial/segments);
   radius*=1.+.107*(1.-smoothstep(.01,.21,abs(delta)))+.13*(1.-smoothstep(.0,.37,axial));
   VERTEX.xz*=radius/max(.24,mix(.5,.24,u/segments));
  }
  base=VERTEX;
 }
 void fragment(){
  vec2 q=vec2(UV.x,(base.y+.5)*.66);
  vec3 fibers=texture(grain,q*vec2(2.,.65)).rgb;
  float r=texture(grain,q*vec2(.7,.52)).b;
  float value=.52+fibers.b*.65+.19*r;
  vec3 timber=mix(vec3(.16,.097,.064),vec3(.38,.28,.184),r);
  if(green){
   float knot=abs(fract(axial+.5)-.5);
   timber=vec3(.247,.359,.166)*(.8+.25*r);
   timber*=.72+.28*smoothstep(.011,.049,knot)+.43*(1.-smoothstep(.0,.012,knot));
  }
  float moss=(1.-smoothstep(.0,.2,base.y+.49))*(.55+.33*r);
  ALBEDO=mix(timber,vec3(.16,.22,.107),moss)*value;
  ROUGHNESS=.96;
  NORMAL_MAP=vec3(fibers.rg,1.);NORMAL_MAP_DEPTH=.34;
 }"""
 m.shader=sh;m.set_shader_parameter("grain",mineral_map);m.set_shader_parameter("green",bamboo)
 return m
func bank_edges():
 # Small broken shelves between soil and water, leaving all crossings clear.
 var rng_bank=RandomNumberGenerator.new();rng_bank.seed=413
 for side in [-1,1]:
  for k in 74:
   var x=-31.+k+rng_bank.randf_range(-.24,.24)
   if absf(x-AX)<2.64 or absf(x-FORDS[0])<2.64 or absf(x-FORDS[2])<2.64:continue
   var z=river(x)+side*rng_bank.randf_range(1.92,2.28)
   var scale3=Vector3(rng_bank.randf_range(.43,1.04),rng_bank.randf_range(.22,.49),rng_bank.randf_range(.5,1.11))
   batch("rockBank",g.boulder,rockmat,Vector3(x,WATER-.047,z),scale3,Vector3(.12*k,1.78*k,.25),25.)
func margin():
 bank_edges()
 # Gravel and loose moss form a broken transition instead of a ruler-straight edge.
 var pebble=SphereMesh.new();pebble.radial_segments=5;pebble.rings=2
 for j in 310:
  var x=AX+dice(-.2,.2)
  var z=dice(29.,82.)
  var s=-1. if j%2 else 1.
  var offset=s*dice(1.16,1.69)
  if j%4==0:
   x=dice(-22.,34.);z=(46. if j%8 else 66.)+offset
  elif j%3==1:
   x=FORDS[2 if j%2 else 0]+offset;z=dice(43.,68.)
  else:x+=offset
  if bank(x,z)<4.93:continue
  if absf(x-AX)<1.41 and z>66.2:continue
  for k in 5:
   var px=x+dice(-.19,.19);var pz=z+dice(-.26,.26)
   var w=dice(.055,.214)
   var tr=Basis(Vector3.UP,dice(0.,PI))*Basis.from_scale(Vector3(w,w*.45,w*.71))
   if g.mobile and k>1:continue
   instance("pebble",pebble,at(px,pz)-Vector3.UP*.008,tr,Color("999183").darkened(dice(.0,.58)),15.)
func crest(x,y,z):
 for j in 6:
  var a=j*PI/3.
  deco(copper,x+cos(a)*.083,y+sin(a)*.083,z,.117,.053,.017,0,a)
 deco(straw,x,y,z,.065,.065,.028,0,PI*.25)


var economical=[]
var riverstone
func load_stone():
 var buf=FileAccess.open("res://dusk_assets/riverstone.bin",FileAccess.READ)
 var count=buf.get_32()
 var a=[];a.resize(Mesh.ARRAY_MAX)
 a[Mesh.ARRAY_VERTEX]=buf.get_buffer(count*12).to_vector3_array()
 a[Mesh.ARRAY_NORMAL]=buf.get_buffer(count*12).to_vector3_array()
 a[Mesh.ARRAY_TEX_UV]=buf.get_buffer(count*8).to_vector2_array()
 riverstone=ArrayMesh.new();riverstone.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
func adjust_budget(low):
 last_eye=Vector3.INF
 for pair in economical:
  var node=pair[0]
  node.visibility_range_end=pair[2] if low else pair[1]
  node.visible=not low or pair[2]>0.
func carve(st,rings):
 var last=[]
 for ring in rings:
  var current=[]
  for k in 10:
   var a=k*TAU/10.
   current.append(Vector3(ring[0]+cos(a)*ring[3],ring[1],ring[2]+sin(a)*ring[4]))
  if last.size():
   for j in 10:
    var k=(j+1)%10
    for v in [last[j],last[k],current[j],current[j],last[k],current[k]]:
     st.add_vertex(v)
  last=current
func fox_pair():
 var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 carve(st,[[0,0,.06,.28,.32],[0,.22,.065,.263,.33],[0,.39,.063,.189,.241],[0,.64,-.06,.21,.191],[0,.79,-.145,.146,.146],[0,.94,-.145,.1,.09]])
 carve(st,[[0,.76,-.173,.095,.11],[0,.866,-.214,.195,.174],[0,1.,-.166,.179,.163],[0,1.079,-.155,.109,.115],[0,1.11,-.149,0,0]])
 carve(st,[[0,.792,-.31,.006,.02],[0,.865,-.354,.087,.165],[0,.957,-.292,.094,.06],[0,.977,-.252,0,0]])
 for side in [-1,1]:
  carve(st,[[.113*side,1.,-.146,.082,.094],[.135*side,1.08,-.136,.061,.066],[.169*side,1.264,-.1,0.,0.]])
  carve(st,[[.104*side,0,-.26,.074,.13],[.104*side,.09,-.22,.077,.104],[.105*side,.168,-.19,.056,.052],[.113*side,.568,-.147,.082,.084],[.098*side,.682,-.086,.057,.085]])
 carve(st,[[0,.04,.249,.121,.11],[.045,.22,.415,.128,.159],[.116,.54,.438,.127,.152],[.209,.76,.368,.077,.089],[.226,.927,.322,0,0]])
 st.generate_normals()
 var statue=st.commit()
 for side in [-1,1]:
  var px=AX+side*2.58;var pz=81.6;var y=height(px,pz)
  barrier(px,pz,.78,.83)
  for a in [[.084,.247,.887],[.229,.097,.969],[.383,.285,.731],[.562,.113,.916]]:
   deco(ashlar,px,y+a[0],pz,a[2],a[1],a[2]+.13)
  for sign_x in [-1,1]:
   deco(black,px+.329*sign_x,y+.374,pz-.447,.043,.206,.071)
   deco(ashlar,px+.471*sign_x,y+.093,pz,.126,.217,.922)
  deco(ashlar,px,y+.075,pz-.556,.93,.154,.146)
  var origin=Vector3(px,y+.61,pz)
  var rot=Basis(Vector3.UP,side*.46)
  instance("stonefox",statue,origin,rot,Color("b9b4a6"),29.)
  instance("trim",accents,origin+rot*Vector3(0,.717,-.13),rot*Basis.from_scale(Vector3(.377,.089,.332)),Color("d33215"),32.)
  instance("trim",accents,origin+rot*Vector3(0,.628,-.299),rot*Basis(Vector3.BACK,.785)*Basis.from_scale(Vector3(.253,.253,.027)),Color("b72713"),32.)
  instance("trim",accents,origin+rot*Vector3(0,.693,-.32),rot*Basis(Vector3.BACK,.785)*Basis.from_scale(Vector3(.058,.058,.028)),Color("f5ae47"),32.)
  for a in [-1,1]:
   instance("trim",accents,origin+rot*Vector3(.111*a,.954,-.293),rot*Basis(Vector3.BACK,.32*a)*Basis.from_scale(Vector3(.067,.021,.033)),Color("211a1a"),32.)


# Retain transforms, stream only the render buffers. Collision is always resident.
var chunks=[]
var pending=[]
var last_eye=Vector3.INF
func submit(node,mesh,items,colored):
 add_child(node)
 var entry=[node,mesh,items,colored]
 if not g.mobile or node.visibility_range_end==0.:
  upload(entry)
  return
 var bounds=AABB(items[0][0].origin if colored else items[0].origin,Vector3.ZERO)
 for item in items:
  bounds=bounds.expand(item[0].origin if colored else item.origin)
 entry.append(bounds.get_center())
 chunks.append(entry)

func upload(entry):
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.use_colors=entry[3];mm.mesh=entry[1]
 var items=entry[2]
 mm.instance_count=items.size()
 for i in items.size():
  if entry[3]:
   mm.set_instance_transform(i,items[i][0]);mm.set_instance_color(i,items[i][1])
  else:mm.set_instance_transform(i,items[i])
 entry[0].multimesh=mm

func stream(pos):
 if last_eye.distance_squared_to(pos)>2.25:
  var relocated=last_eye.distance_squared_to(pos)>144.
  last_eye=pos
  pending.clear()
  for entry in chunks:
   var n=entry[0]
   var dist=pos.distance_to(entry[4])
   var reach=n.visibility_range_end
   if n.multimesh:
    if not n.visible or dist>reach+17.:n.multimesh=null
   elif n.visible and dist<reach+9.:
    if relocated and dist<14. and reach>21.:
     upload(entry)
    else:pending.append([dist,entry])
  pending.sort_custom(func(a,b):return a[0]>b[0])
 var until=Time.get_ticks_usec()+1100
 for i in 10:
  if pending.is_empty():break
  upload(pending.pop_back()[1])
  if Time.get_ticks_usec()>=until:break

func _process(dt):
 var eye=get_viewport().get_camera_3d()
 if not eye:return
 var p=eye.global_position
 if g.mobile:stream(p)
 if not g.suspend_fx and p.distance_squared_to(wheel.position)<1024.:
  wheel.rotate_z(-dt*.32)

const SITES=[Vector3(-8,50,.04),Vector3(19,42,.52),Vector3(-11,72,2.21)]
const TITLES=["水车坊","萤灯市","竹鸣钟楼"]
var wheel=MultiMeshInstance3D.new()

func hamlet():
 var glow=g.material("ff943a","",.76)
 var paper=g.material("ffce84","",.36)
 for i in SITES.size():
  var c=SITES[i]
  var side=1 if i==1 else -1
  for k in (7 if i==2 else 4):
   slab(c.x,c.y+side*(1.95+k*.56),1.41,.526)
  g.light(Vector3(c.x,c.z+1.87,c.y+side*1.25),5.4,2.35)
  if i==1:continue
  var y=c.z;var z=c.y;var x=c.x+(1.4 if i==0 else 0.)
  var h=2.78 if i==0 else 3.84
  var w=1.22 if i==0 else 1.75
  for s in [-1,1]:
   for t in [-1,1]:
    var px=x+s*w;var pz=z+t*1.04
    barrier(px,pz,.33,.33)
    staff(ashlar,px,y+.13,pz,.49,.36)
    g.beam(px,y+h*.5,pz,.215,h,.215,red if i else wood)
    for a in [.32,h-.55,h-.19]:deco(black,px,y+a,pz,.29,.105,.29)
    deco(straw,px,y+h-.11,pz,.54,.19,.39)
    deco(wood,px-s*.28,y+h-.44,pz,.97,.128,.14,0,s*.77)
   g.beam(x,y+h-.23,z+s*1.04,2*w+.95,.21,.205,black)
   g.beam(x+s*w,y+h-.21,z,.19,.18,3.37,wood)
   for k in 7:
    var u=(k+.5)*.273
    var rise=.91-.74*u+.149*u*u
    var tilt=s*atan(.74-.298*u)
    g.beam(x,y+h+rise,z+s*u,2*w+1.57,.142,.36,roof,tilt)
    for j in 15:
     deco(ashlar,x+(j-7)*(2*w+1.42)/14.,y+h+rise+.082,z+s*u,.057,.054,.357,tilt)
   g.beam(x,y+h+.083,z+s*1.9,w*2+1.69,.144,.12,black)
   deco(copper,x+s*(w+.71),y+h+1.08,z,.116,.295,.23)
  g.beam(x,y+h+.99,z,2*w+1.69,.2,.25,black)
  festoon(x,y+h-.65,z-1.17,w*2,.27)
  if i==0:
   barrier(x,z,2.47,2.09)
   g.beam(x,y+1.21,z,2.37,2.42,1.87,wood)
   g.beam(x,y+1.38,z-.955,1.86,1.08,.05,paper)
   for j in 10:deco(black,x-.92+j*.205,y+1.38,z-.997,.039,1.17,.05)
   for j in 4:deco(black,x,y+.835+j*.36,z-.998,1.96,.051,.05)
   for j in 4:deco(black,x,y+.15+j*.17,z-.976,2.35,.151,.067)
  else:
   var bronze=g.material("52746a","oak.jpg")
   barrier(x,z,1.38,1.38)
   staff(black,x,y+3.23,z,.125,1.27)
   for ring in [[1.11,1.52,.14],[1.26,1.41,.18],[1.86,1.29,1.09],[2.5,1.16,.24],[2.68,.9,.16],[2.81,.46,.16]]:
    batch("bell",cylinder,bronze,Vector3(x,y+ring[0],z),Vector3(ring[1],ring[2],ring[1]))
   for a in [1.15,1.44,1.51,2.14,2.35,2.58]:
    staff(copper,x,y+a,z,1.32 if a>1.2 else 1.55,.031)
   for k in 20:
    var ang=k*TAU/20.
    for j in 3:staff(copper,x+.65*cos(ang),y+1.83+j*.104,z+.65*sin(ang),.072,.068)
   for a in [-.53,.53]:staff(straw,x+a,y+2.42,z-.91,.036,1.75)
   batch("mallet",cylinder,wood,Vector3(x,y+1.62,z-.91),Vector3(.212,1.63,.212),Vector3(0,0,PI*.5))
   barrier(x,z-.92,1.63,.22)
   for s in [-1,1]:
    var px=x+s*w
    batch("bellLamp",cylinder,glow,Vector3(px,y+2.35,z-1.27),Vector3(.285,.5,.285),Vector3.ZERO,32.)
    for a in [-1,1]:
     staff(black,px,y+2.35+a*.256,z-1.27,.246,.057)
     staff(copper,px,y+2.35+a*.135,z-1.27,.29,.019)
    deco(black,px,y+2.66,z-1.18,.064,.077,.42)
 # Two rims, paddles and paired spokes share a single rotating mesh.
 wheel.position=Vector3(-9.52,1.44,50.65);wheel.material_override=g.moving_timber(wood)
 wheel.cast_shadow=0
 var pieces=[]
 for j in 24:
  var rot=Basis(Vector3.BACK,TAU*j/24.)
  for t in [-1,1]:
   pieces.append(Transform3D(rot.scaled_local(Vector3(.36,.117,.09)),rot*Vector3(0,1.22,t*.27)))
   if j%3==0:pieces.append(Transform3D(rot.scaled_local(Vector3(.094,1.26,.085)),rot*Vector3(0,.61,t*.24)))
  pieces.append(Transform3D(rot.scaled_local(Vector3(.061,.28,.73)),rot*Vector3(0,1.227,0)))
 submit(wheel,accents,pieces,false)
 barrier(-9.52,50.51,2.83,1.18)
 batch("axle",cylinder,black,Vector3(-9.52,1.44,50.62),Vector3(.37,1.76,.37),Vector3(PI*.5,0,0))
 for s in [-1,1]:
  deco(wood,-9.52+s*.352,.73,49.88,.17,1.69,.18,0,s*.47)
  g.beam(-9.52+s*.48,.12,51.53,.11,.35,2.98,wood)
 g.beam(-9.52,.151,51.56,.87,.045,2.94,g.material("638993"))
 var sweet=SphereMesh.new();sweet.radial_segments=8;sweet.rings=4
 var jade_glaze=g.material("93bca2")
 var blush=g.material("ef9e94")
 # Indigo, madder and ochre stalls with scalloped curtains and stacked wares.
 for j in 3:
  var x=15.8+3.2*j;var z=42.;var y=.52
  var dye=g.material(["305776","ac3828","c48837"][j])
  barrier(x,z,2.74,1.58)
  g.beam(x,y+.435,z,2.69,.88,1.49,wood)
  g.beam(x,y+.91,z,2.85,.098,1.64,black)
  for s in [-1,1]:
   for t in [-1,1]:
    deco(black,x+s*1.29,y+1.24,z+t*.69,.091,2.52,.091)
   g.beam(x,y+2.57,z+s*.51,3.13,.106,1.17,dye,.425*s)
   batch("marketlamp",cylinder,glow,Vector3(x+s*1.23,y+1.84,z+.88),Vector3(.31,.49,.31),Vector3.ZERO,32.)
   for k in [-1,1]:staff(black,x+s*1.23,y+1.84+k*.244,z+.88,.222,.056)
  for k in 9:
   var px=x+(k-4)*.338
   g.beam(px,y+2.179,z+1.018,.32,.421,.037,dye)
   deco(ivory,px,y+2.154,z+1.044,.116,.116,.013,0,PI/4)
   deco(black,px,y+.424,z+.755,.038,.808,.038)
  for side in [-1,1]:
   for level in [-.13,0.,.13]:
    staff(rust,x+side*1.23,y+1.84+level,z+.88,.32,.016)
  for k in 6:
   var px=x+(k-2.5)*.334
   if j==2:
    staff(straw,px,y+1.94,z+.53,.013,.66)
    staff(copper,px,y+1.66,z+.53,.156,.155)
    deco(rust if k%2 else ivory,px,y+1.42,z+.54,.079,.281,.012,0,.19)
   else:
    for t in 3:
     var pz=z+.47-t*.34
     staff(black,px,y+.987,pz,.287,.053)
     if t==0:recording_grove={"parts":servings[(1-j)*3+k/2]}
     if j:
      staff(straw,px,y+1.23,pz,.015,.466)
      for a in 3:
       batch("sweet"+str(a),sweet,[jade_glaze,ivory,blush][a],Vector3(px,y+1.07+.119*a,pz),Vector3.ONE*.136,Vector3.ZERO,19.)
     else:
      staff(jade_glaze,px,y+1.091,pz,.193,.176)
      staff(black,px,y+1.182,pz,.155,.009)
      staff(ivory,px,y+1.162,pz,.199,.018)

     recording_grove=null

var mill
func add_mill():
 mill=preload("Mill.gd").new()
 add_child(mill)
 mill.build(self)

