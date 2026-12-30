shader_type spatial;
render_mode cull_disabled,unshaded;
uniform sampler2D reflected : filter_linear, repeat_disable;
uniform bool outdoor=false;
uniform bool mirror_ready=false;
varying vec3 wp;
float wave(vec2 p,float t){
 float r=length(p-vec2(-2.42,2.14));
 return sin(4.1*p.x+2.6*p.y+1.7*t)*.008+sin(8.6*p.y-2.6*t)*.006+sin(13.7*p.x+4.5*p.y+3.2*t)*.004+.021*sin(26.*r-8.*t)*exp(-r*1.4);
}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;VERTEX.y+=wave(wp.xz,TIME);}
void fragment(){
 vec2 p=wp.xz;float t=TIME;float h=wave(p,t);
 vec2 n=vec2(h-wave(p+vec2(.025,0.),t),h-wave(p+vec2(0.,.025),t))*32.;
 n+=.02*sin(vec2(37.*p.x+22.*p.y+t*3.,42.*p.y-16.*p.x-t*2.));
 vec3 eye=normalize(CAMERA_POSITION_WORLD-wp);
 float f=pow(1.-clamp(dot(eye,normalize(vec3(n.x,1.,n.y))),0.,1.),3.);
 vec2 st=vec2(SCREEN_UV.x,1.-SCREEN_UV.y)+n*vec2(.062,.129);
 vec3 reflection=mirror_ready?texture(reflected,clamp(st,vec2(.002),vec2(.998))).rgb:vec3(.26,.32,.41);
 vec2 edge=outdoor?vec2(3.,2.)-abs(p-vec2(1.,17.)):vec2(5.,8.4)-abs(p);
 vec3 water=mix(vec3(.038,.127,.141),vec3(.051,.216,.22),smoothstep(0.,2.5,min(edge.x,edge.y)));
 vec3 col=mix(water,reflection,.29+.47*f)+max(reflection-.52,vec3(0.))*.27;
 col+=vec3(.5,.75,.75)*(1.-smoothstep(.04,.38,length(p-vec2(-2.42,2.14))))*(.6+sin(220.*h)*.27);
 ALBEDO=col;
}

