shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D reflected : filter_linear,repeat_disable;
uniform sampler2D grain : filter_linear_mipmap,repeat_enable;
uniform bool mirror_ready=false;
uniform vec3 impact=vec3(0.);
varying vec3 wp;
void vertex(){
 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 VERTEX.y+=sin(wp.x*3.2+TIME*1.8+wp.z)*.012;
}
void fragment(){
 float across=wp.z-56.-2.65*sin((wp.x-5.55)*.13089969);
 float edge=abs(across);
 if(edge>2.9)discard;
 vec2 uv=vec2(wp.x,across);
 vec3 a=texture(grain,uv*vec2(.097,.25)+vec2(TIME*.061,0.)).rgb;
 vec3 b=texture(grain,uv.yx*vec2(.16,.043)+vec2(-TIME*.023,TIME*.035)).rgb;
 vec2 n=(a.rg+b.gr-1.)*1.35;
 float ripple=sin(across*15.+wp.x*2.+TIME*2.4+a.b*3.);
 n.y+=ripple*.17;
 // A short travelling disturbance in reflected light, restricted to this bank.
 if(impact.z>0.){
  vec2 diff=wp.xz-impact.xy;
  float dist=length(diff);
  float phase=dist-impact.z*12.0;
  float envelope=(1.0-smoothstep(0.0,1.1,abs(phase)))*(1.0-smoothstep(.29,.55,impact.z));
  n+=diff/max(.1,dist)*sin(phase*8.4)*envelope*.85;
 }
 float shallow=smoothstep(1.21,2.49,edge+.26*(a.b-.5));
 vec3 bed=mix(vec3(.025,.165,.173),vec3(.20,.27,.205),shallow)*(.72+.49*b.b);
 vec2 coord=vec2(SCREEN_UV.x,1.-SCREEN_UV.y)+n*vec2(.024,.039);
 vec3 reflection=mirror_ready?texture(reflected,clamp(coord,.002,.998)).rgb:vec3(.23,.32,.405);
 float f=1.-clamp(dot(normalize(CAMERA_POSITION_WORLD-wp),vec3(0.,1.,0.)),0.,1.);
 float glint=smoothstep(.74,.99,n.y+.23*n.x);
 float foam=smoothstep(1.96,2.39,edge+.27*n.y)*smoothstep(.55,.92,a.b+.32*n.y);
 float shade=.26*(1.-smoothstep(.92,1.86,abs(mod(wp.x-5.55+12.,24.)-12.)));
 ALBEDO=mix(bed,reflection,.28+.49*f*f)*(1.-shade)+vec3(.62,.78,.81)*(.44*foam+.28*glint);
}
