shader_type spatial;
render_mode cull_disabled,unshaded;
void vertex(){
 VERTEX.x+=UV.y*.012*sin(UV.y*15.-TIME*10.+UV.x*21.);
 VERTEX.z+=.006*sin(UV.y*11.-TIME*8.+UV.x*17.);
}
void fragment(){
 float u=UV.x;float v=UV.y;
 float ripple=sin(27.*v-14.*TIME+u*17.);
 float thread=.5+.5*sin(90.*u+ripple*1.7+sin(8.*v-TIME*9.+u*14.));
 float fleck=pow(.5+.5*cos(u*168.+sin(v*37.-TIME*19.)*2.3),7.)*(.5+.5*ripple);
 float edge=pow(abs(u*2.-1.),7.);
 ALBEDO=mix(vec3(.23,.36,.42),vec3(.64,.78,.84),thread)+vec3(.39*fleck+.19*edge);
 ALPHA=.35+.24*thread+.27*fleck+.13*edge;
}
