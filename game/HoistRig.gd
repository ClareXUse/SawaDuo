extends Node3D
# Blender exports one surface in the local coordinate system of each moving part.
var parts={}
var pivots={}
var age=0.
var travel=0.
var force=0.
func read_words(f,n):
 return f.get_data(n)[1]
func build(m):
 name="Hoist";m.add_child(self)
 var raw=FileAccess.get_file_as_bytes("res://dusk_assets/hoist.bin")
 var f=StreamPeerBuffer.new()
 f.data_array=raw.slice(4).decompress(raw.decode_u32(0),FileAccess.COMPRESSION_ZSTD)
 # Release builds discard assertions, including reads inside them.
 var version=f.get_u32()
 assert(version==303)
 var mat=ShaderMaterial.new();var shader=Shader.new()
 shader.code="""shader_type spatial;
 uniform float work_light = 0.;
 uniform sampler2D grain:source_color,repeat_enable,filter_linear_mipmap;
 varying vec4 pigment;
 varying vec3 face_dir;
 void vertex(){pigment=COLOR;face_dir=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
 void fragment(){
  float k=round(pigment.a*8.);
  vec3 c=pigment.rgb;
  vec3 tex=texture(grain,UV*vec2(.69,.43)).rgb;
  if(k==0.)c*=.625+tex*.887;
  if(k==3.)c*=.87+.33*tex.b;
  if(!OUTPUT_IS_SRGB)c=pow(max(c,vec3(0.)),vec3(2.2));
  ALBEDO=c;
  METALLIC=k==1.? .49:0.;
  ROUGHNESS=k==1.? .39:.8;
  float edge=clamp(dot(face_dir,normalize(vec3(.47,.83,.37))),0.,1.);
  EMISSION=c*(k==4.? .93:(k==2.? .093:.047))+work_light*c*vec3(1.,.81,.59)*(.18+.71*edge);
 }"""
 mat.shader=shader;mat.set_shader_parameter("grain",load("res://oak.jpg"))
 for j in f.get_u32():
  var id=read_words(f,f.get_u32()).get_string_from_utf8()
  var p=Vector3(f.get_float(),f.get_float(),f.get_float())
  var yaw=f.get_float()
  var v=f.get_u32();var n=f.get_u32()
  var a=[];a.resize(Mesh.ARRAY_MAX)
  a[Mesh.ARRAY_VERTEX]=read_words(f,v*12).to_vector3_array()
  a[Mesh.ARRAY_NORMAL]=read_words(f,v*12).to_vector3_array()
  a[Mesh.ARRAY_TEX_UV]=read_words(f,v*8).to_vector2_array()
  a[Mesh.ARRAY_COLOR]=read_words(f,v*16).to_color_array()
  a[Mesh.ARRAY_INDEX]=read_words(f,n*4).to_int32_array()
  # The old gallery, its decor and the fixed four-floor truss were baked together.
  if id in ["gantry","store","gearhall","drive","idler"]:continue
  if id=="key":p=Vector3(-1.69,1.556,2.312)
  elif id in ["exitGate","bolt","turnkey"] or id.begins_with("mast"):p.y+=m.SHIFT
  elif id.begins_with("sheave_"):p.y=2.96
  elif id.begins_with("ties"):
   # Stop the old hand line at the lower reduction wheel.
   var indices=PackedInt32Array()
   var tri=a[Mesh.ARRAY_INDEX]
   for k in range(0,tri.size(),3):
    if a[Mesh.ARRAY_VERTEX][tri[k]].y<1.9:indices.append_array(tri.slice(k,k+3))
   a[Mesh.ARRAY_INDEX]=indices
  var node=MeshInstance3D.new();node.mesh=ArrayMesh.new()
  node.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
  node.name=id;node.material_override=mat
  node.position=p;node.rotation.y=yaw
  node.cast_shadow=0;node.visibility_range_end=19. if m.field.g.mobile else 28.
  node.visibility_range_end_margin=2.
  if id.begins_with("suspension") or id.begins_with("return") or id.begins_with("counter"):node.visibility_range_end=220.
  if id=="carTrim":m.car.add_child(node)
  else:add_child(node)
  pivots[id]=p;parts[id]=node
 for signum in [-1,1]:
  var blob=MeshInstance3D.new();blob.mesh=PlaneMesh.new()
  blob.mesh.size=Vector2(1.23,1.14);blob.position=Vector3(signum*2.80,.108,4.82)
  blob.cast_shadow=0;blob.material_override=m.field.g.soft(false);add_child(blob)
 animate(m,0.)

func bone(id,a,b):
 var v=b-a
 parts[id].transform=Transform3D(Basis(Quaternion(Vector3.UP,v.normalized())).scaled_local(Vector3(1,v.length(),1)),a)
# The two hand wheels turn at the same rate. The lift drum and its
# counterweight stay tied to the car, even while a worker is reaching up.
const PITCH=.22
const DRUM=.599
const INPUT_RATIO=5./8.
const CYCLE=9.
const FEED=3.2*PITCH*INPUT_RATIO/DRUM
const GRIP=.404
const LEAD=.057
const LINE=2.245
const SOCKET=.966
const SPACING=.088

# Integrate a rounded velocity ramp, with a short plateau in the middle.
# Both velocity and acceleration match the rope at either end of the reach.
func recovery(t):
 const R=.32
 if t<R:
  var u=t/R
  return R*u*u*u*(1.-.5*u)/(1.-R)
 if t>1.-R:
  var u=(1.-t)/R
  return 1.-R*u*u*u*(1.-.5*u)/(1.-R)
 return (t-.5*R)/(1.-R)

func grip_pos(s,j,phase):
 # The upper hand leaves first going up. Reversing the travel naturally
 # reverses the order. Both paws follow the same moving rope while loaded.
 # Keep the nearer forearm below the face when seen from the entrance.
 var rank=-j*s
 var lead=rank*LEAD
 var u=fposmod(phase+lead,1.)
 var reach=maxf(0.,(u-GRIP)/(1.-GRIP))
 var arc=sin(PI*reach)
 var out=arc*arc*force
 var height=FEED*(GRIP*.5+lead-u+recovery(reach))
 return Vector3((LINE-.024*out)*s,SOCKET+rank*SPACING+height*force,4.73+.112*out*rank)

func actor(otter,dir):
 var s=1 if otter else -1
 var n="Otter" if otter else "Badger"
 var phase=fposmod(travel+(0. if otter else .5),1.)
 # Knees lead the pull. Keep the head quiet instead of copying the wrists.
 var angle=TAU*(phase-.45)
 var load=force*(.5+.5*cos(angle))
 var brake=force if dir<0 else 0.
 var breathe=.008*sin(age*2.7+s)*(1.-.7*force)
 var body=parts[n+"Body"]
 var sit=.096*load+.018*brake
 var behind=.061*load+.02*brake-.028*force
 body.position=pivots[n+"Body"]+Vector3(s*behind,breathe+.048*force-sit,.013*force*sin(angle))
 body.rotation=Vector3(.072*force-.198*load-.039*brake,s*(1.402+.037*force*sin(angle)),.027*s*load)
 var head=parts[n+"Head"]
 var follow=force*(.5+.5*cos(angle-dir*.34))
 head.position=body.transform*Vector3(.014*s,.592+.028*(load-follow),-.023)
 head.rotation=Vector3(-.053+.104*force-.197*follow,s*(1.205+.149*force+.066*(1.-force)*sin(age*1.42+s)),.032*s*follow)
 var tail=parts[n+"Tail"]
 tail.position=body.transform*Vector3(-.082*s,.019,.062)
 tail.rotation=Vector3(-.07-.198*follow,.684*s+.076*sin(age*2.15+s)+s*.092*force*sin(angle-dir*.67),0.)
 var feet=parts[n+"Feet"]
 for j in [-1,1]:
  var id=n+str(j)
  var hip=body.transform*Vector3(.131*j,.046,0.)
  var boot=feet.transform*Vector3(.137*j,.12,.137*j-.043)
  var joint_dir=(hip-boot).normalized()
  var knee_dir=(feet.basis*Vector3(.54*j,0,-1.)).slide(joint_dir).normalized()
  var knee=(hip+boot)*.5+knee_dir*sqrt(maxf(.002,.154*.154-.25*hip.distance_squared_to(boot)))
  bone(id+"Thigh",hip,knee)
  bone(id+"Calf",knee,boot)
  var shoulder=body.transform*Vector3(.209*j,.306,-.068)
  var hand=grip_pos(s,j,phase)
  var axis=(hand-shoulder).normalized()
  var bend=Vector3(.11*s,-.95,-.74*j*s).slide(axis).normalized()
  # A soft reach limit keeps a little flex as the forearm approaches full
  # extension. A hard sqrt cutoff here used to snap the elbow back and forth.
  var slack=.396*.396-.25*shoulder.distance_squared_to(hand)
  var fold=sqrt(.004+.5*(slack-.004+sqrt((slack-.004)*(slack-.004)+.00032)))
  var elbow=(shoulder+hand)*.5+bend*fold
  bone(id+"Arm",shoulder,elbow)
  bone(id+"Wrist",elbow,hand)
  parts[id+"Paw"].position=hand
  parts[id+"Paw"].rotation.z=s*(.084+.30*(hand.y-elbow.y))
# Only the hands, hand ropes and input wheels use this clock. A late room
# snapshot must not reverse a reach that is already in progress. Always
# use the authoritative lift height for the platform and its suspension.
var pull_sign=0
var hand_time=0.
var last_run=0.
func hand_travel(m,dt):
 if m.direction==0:
  last_run=0.
  return m.lift_y/CYCLE
 var fresh=pull_sign!=m.direction or last_run!=m.duration
 pull_sign=m.direction
 last_run=m.duration
 if not m.field.g.mobile or fresh or dt<=0. or absf(hand_time+dt-m.elapsed)>.38:
  hand_time=m.elapsed
  return m.lift_y/CYCLE
 var error=m.elapsed-(hand_time+dt)
 hand_time=clampf(hand_time+dt*(1.+clampf(error*4.,-.16,.16)),0.,m.duration)
 return m.car_at(hand_time)/CYCLE

func animate(m,dt):
 age+=dt
 # Blend in and out while the landing gates are moving.
 var active=m.direction!=0
 travel=hand_travel(m,dt)
 var pose=smoothstep(.04,.95,minf(hand_time,m.duration-hand_time)) if active else 0.
 force=move_toward(force,pose,dt*2.1)
 for s in [-1,1]:
  var k=str(s)
  var rotation_z=-s*m.lift_y/DRUM
  parts["mast"+k].rotation.z=rotation_z
  var hand_angle=-s*travel*FEED/PITCH
  parts["guide"+k].rotation.z=hand_angle
  parts["sheave_"+k].rotation.z=hand_angle
  parts["thread"+k].position.y=pivots["thread"+k].y-fposmod(travel*FEED,.084)
  parts["ties"+k].position.y=pivots["ties"+k].y-fposmod(travel*FEED,.504)
  parts["counter"+k].position.y=m.TOP+.685-m.lift_y
  parts["suspension"+k].position.y=3.157+m.lift_y
  parts["suspension"+k].scale.y=m.TOP+1.055-m.lift_y
  parts["return"+k].position.y=m.TOP+1.405-m.lift_y
  parts["return"+k].scale.y=2.807+m.lift_y
 actor(true,pull_sign);actor(false,pull_sign)

 parts.key.visible=m.key_state==0
 parts.key.position.y=pivots.key.y+.157*smoothstep(0.,.28,m.job_time if m.job==m.TAKE else 0.)
 var opening=m.open_amount
 parts.exitGate.position.x=opening*3.
 parts.bolt.position.x=opening*3.+.42*smoothstep(.46,.66,m.job_time if m.job==m.UNLOCK else 0.)
 parts.bolt.visible=m.key_state!=2 and opening<.01
 parts.turnkey.visible=m.job==m.UNLOCK and m.job_time<.66
 parts.turnkey.rotation.z=1.57*smoothstep(.18,.46,m.job_time)
 parts.turnkey.position.z=pivots.turnkey.z-.135*(1.-smoothstep(0.,.18,m.job_time))

