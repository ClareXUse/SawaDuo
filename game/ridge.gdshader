shader_type sky;
uniform sampler2D mountains : source_color,filter_linear_mipmap,repeat_enable;
void sky(){
 vec2 p=SKY_COORDS;
 // Below the old horizon, fade the final tree line into distant valley haze.
 float haze=smoothstep(.478,.546,p.y);
 p.y=min(.491,p.y);
 vec3 a=textureLod(mountains,p,0.).rgb;
 vec3 b=textureLod(mountains,p+vec2(.5,0.),0.).rgb;
 float w=smoothstep(.173,.24,p.x)*(1.-smoothstep(.677,.743,p.x));
 COLOR=mix(mix(b,a,w)*vec3(.78,.88,1.),vec3(.34,.425,.51),haze);
}
