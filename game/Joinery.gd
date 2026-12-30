extends RefCounted
# Baked, indexed meshes in the local space of the owning assembly.
# The base world is immutable. Only omit old triangles for a matching surface.
var replacements={}
var meshes={}
func read(mobile):
 var f=FileAccess.open("res://dusk_assets/joinery.bin",FileAccess.READ)
 if not f or f.get_32()!=109:return
 for i in f.get_32():
  var label=f.get_buffer(f.get_32()).get_string_from_utf8()
  var count=f.get_32()
  replacements[label]=[count,f.get_buffer(f.get_32()*4).to_int32_array()]
 for i in f.get_32():
  var label=f.get_buffer(f.get_32()).get_string_from_utf8()
  var n=f.get_32();var size=f.get_32();var lite=f.get_32()
  # + and ~ mark the desktop and mobile versions of the same room.
  # Skip the unused vertex and index streams before allocating any arrays.
  var reduced=label.begins_with("~")
  var full=label.begins_with("+")
  if (reduced and not mobile) or (full and mobile):
   f.seek(f.get_position()+48*n+4*size)
   continue
  var a=[];a.resize(Mesh.ARRAY_MAX)
  a[Mesh.ARRAY_VERTEX]=f.get_buffer(n*12).to_vector3_array()
  a[Mesh.ARRAY_NORMAL]=f.get_buffer(n*12).to_vector3_array()
  a[Mesh.ARRAY_TEX_UV]=f.get_buffer(n*8).to_vector2_array()
  a[Mesh.ARRAY_COLOR]=f.get_buffer(n*16).to_color_array()
  a[Mesh.ARRAY_INDEX]=f.get_buffer(size*4).to_int32_array()
  meshes[label.substr(1) if full or reduced else label]=[a,lite]
 f.close()
func omit(label,count,arrays):
 if not replacements.has(label):return false
 var rec=replacements[label]
 if count!=rec[0]:return false
 if rec[1].is_empty():return true
 arrays[Mesh.ARRAY_INDEX]=rec[1]
 return false
func attach(g):
 var m=g.wild.mill
 var shader=Shader.new()
 shader.code="""shader_type spatial;
 render_mode cull_disabled;
 uniform sampler2D oak : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
 varying vec4 pigment;
 void vertex(){pigment=COLOR;}
 void fragment(){
  float kind=round(pigment.a*8.0);
  vec3 c=pigment.rgb;
  vec3 grain=texture(oak,UV*vec2(0.73,0.34)).rgb;
  float lum=dot(grain,vec3(0.33));
  float rough=.72;
  float metal=0.;
  if (kind<.5){
   c*=.36+grain*1.18;
   rough=.52+lum*.18;
  } else if(kind<1.5){
   metal=.44;rough=.33+lum*.21;c*=.86+lum*.53;
  } else if(kind<2.5){
   rough=.29;
  } else if(kind<4.5){
   vec2 f=UV*(kind>3.5?vec2(167.,249.):vec2(1710.,1900.));
   float damp=1.-smoothstep(1.,3.1,length(fwidth(f)));
   c*=.8+.38*lum+damp*(.085*sin(f.x)+.1*cos(f.y+1.8*sin(f.x*.5)));
   if(kind>3.5){
    vec2 lattice=UV*vec2(37.,58.);
    float band=cos(lattice.x*PI)*cos(lattice.y*PI);
    c*=.91+.28*band*(1.-smoothstep(.38,1.65,length(fwidth(lattice))));
    c*=.91+.15*cos(82.*UV.x+1.3*sin(UV.y*41.));
   }
  } else if(kind<5.5){
   vec3 v=reflect(-VIEW,NORMAL);
   float key=smoothstep(-.35,.33,v.y);
   c=mix(vec3(.30,.25,.235),vec3(.87,.79,.69),key)*(.9+.06*sin(v.x*8.));
   rough=.21;metal=.21;
  } else {
   c*=.74+.57*lum;
   rough=.26+lum*.27;
   metal=.11;
  }
  if(!OUTPUT_IS_SRGB)c=pow(max(c,vec3(0.)),vec3(2.2));
  ALBEDO=c;ROUGHNESS=rough;METALLIC=metal;
  EMISSION=c*(kind==5.? .46:.041);
 }"""
 var mat=ShaderMaterial.new();mat.shader=shader
 mat.set_shader_parameter("oak",load("res://oak.jpg"))
 for key in meshes:
  # The previous full-height car, gallery and tall doors were replaced together.
  if key in ["car","hall","door2","door3","door4","door5"]:continue
  var a=meshes[key][0];var lite=meshes[key][1]
  var inst=MeshInstance3D.new()
  var parent=g
  match key:
   "bench","outer","promenade":parent=m
   "rotor":parent=m.rotor
   "wheel":parent=g.wild.wheel
   _:
    if key.begins_with("door"):parent=m.leaves[int(key.substr(4))][0]
  var geo=ArrayMesh.new()
  var lods={}
  if lite>0 and lite<a[Mesh.ARRAY_INDEX].size():
   var low=a[Mesh.ARRAY_INDEX].slice(0,lite)
   if g.mobile:a[Mesh.ARRAY_INDEX]=low
   else:lods[.028]=low
  geo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],lods)
  inst.mesh=geo;inst.material_override=mat
  inst.name="Joinery_"+key
  inst.visibility_range_end=35. if g.mobile else 51.
  inst.visibility_range_end_margin=3.
  if key=="bridge":
   for x in g.wild.FORDS:
    var copy=inst.duplicate()
    copy.position.x=x;copy.cast_shadow=0
    g.add_child(copy)
   inst.free()
   continue
  if key in ["bench","tea","wash","dress"] or key.begins_with("door"):
   inst.visibility_range_end=23. if g.mobile else 30.
  if key in ["tea","wash","dress"]:
   inst.visibility_range_end=13. if g.mobile else 21.
  inst.cast_shadow=0
  parent.add_child(inst)
 contact_shadows(g,m)
 meshes.clear();replacements.clear()

# One transparent batch per room. Soft occlusion remains in battery mode.
func contact_shadows(g,m):
 var sets={"tea":[],"wash":[],"dress":[],"work":[]}
 for j in 5:
  var z=4.18+j*1.22
  sets.wash.append([12.62,.265,z,.85,.77])
  sets.wash.append([13.43,.265,z,.76,.76])
  sets.tea.append([11.93,.722,-8.36+j*.89,.29,.29])
 sets.tea.append([11.47,.722,-6.55,.87,.86])
 sets.tea.append([11.7,.314,-6.6,1.82,6.3])
 for z in [-1.1,.91]:sets.dress.append([11.73,.224,z,1.39,2.75])
 for j in 9:sets.dress.append([13.86,.224,-2.87+j*.721,1.69,1.78])
 for s in [-1,1]:
  sets.work.append([s*3.94,.005,4.26,2.52,4.17])
  sets.work.append([s*4.08,.913,5.16,.59,.55])
  sets.work.append([s*4.22,.913,4.55,.59,.52])
 for key in sets:
  var q=PlaneMesh.new();q.size=Vector2.ONE
  var poses=[]
  for item in sets[key]:
   poses.append(Transform3D(Basis.from_scale(Vector3(item[3],1.,item[4])),Vector3(item[0],item[1],item[2])))
  var n=MultiMeshInstance3D.new();n.cast_shadow=0;n.material_override=g.soft(false)
  n.visibility_range_end=19.;n.visibility_range_end_margin=2.;n.layers=2
  var parent=m if key=="work" else g
  parent.add_child(n);g.wild.upload([n,q,poses,false])
