shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform vec4 timing; // age, power, compression or distance, scene time
uniform vec4 curl;
uniform mat3 frame;
uniform vec4 source[5];
uniform vec3 axis;
uniform vec3 offset;
uniform vec2 level;
uniform int layers=15;
varying vec2 surface_style;

vec3 normal_of(vec3 v){
 return v*inversesqrt(max(dot(v,v),.0000000001));
}
vec3 crown(float u,float j,float t){
 float k=j<1.5?0.:(mod(j,3.)<.5?-.85:j*.36);
 float v=u*(.22+.78*smoothstep(.24,.97,t));
 if(j==1. || j==3. || j==5.){
  float a=-2.+v*5.98+.34*sin(t*2.+.7*k)+.4*k;
  float r=.117+.049*sin(v*PI)-.075*v+.005*k;
  return vec3(r*cos(a),-.133+.166*v+.038*sin(a*1.34+1.24*t+k*.4),r*sin(a)*.78);
 }
 float a=-1.79+4.98*v+.13*sin(3.1*t+v*4.)+k*.058;
 vec3 p=vec3((.120-.016*sin(v*9.+t*2.))*cos(a)-.002+.009*sin(v*6.+t*4.)+.047*smoothstep(.77,1.,v),.063+.114*sin(a)+.014*sin(3.*v+t*3.),.057*sin(a*1.5+.26)+.016*sin(11.*v+t*2.));
 return p+vec3(.015*k*sin(v*6.4-t*5.+k),.015*k+.009*cos(v*14.+t*4.),.015*k+.013*sin(6.*v-t*3.));
}
vec3 inlet(float u,float j,float t,vec3 start){
 return start*(1.-u)+frame*vec3(.071*cos(4.*u+j*1.8+1.75*t),.063+.037*cos(10.*u+t*3.+j),.127*sin(5.*u+2.*j+t))*sin(PI*u);
}
float inward(float t,float j){
 return smoothstep(.17+.063*j,.38+.063*j,t)*(1.-smoothstep(.76,1.48,t))*(1.-timing.z);
}
vec3 wing(float u,float j,float t,vec4 n,vec3 side){
 float v=mix(.87*smoothstep(.05,.32,t),1.,u);
 float sign_x=mod(j,2.)<.5?-1.:1.;
 float dx=(.34+n.z*.74)*sign_x*(v+.12*sin(5.*v));
 float dy=(.55+n.y*.64+.16*sign_x)*(v*v+.145*sin(v*5.+j))-.34*v*v*v-4.7*t*t;
 return side*dx+vec3(0.,dy,0.)+axis*(n.w-.67)*v*1.45;
}

void vertex(){
 int kind=int(VERTEX.x+.5);
 float j=floor(VERTEX.y+.5);
 float u=UV.x;
 float t=timing.x;
 float q=timing.y;
 float k=timing.z;
 float power=.49+.51*q;
 vec3 up=vec3(0.,1.,0.);
 vec3 p=vec3(0.);
 vec3 tangent=up;
 vec3 side=normal_of(cross(axis,up));
 vec4 n=COLOR;
 float radius=0.;
 float alpha=1.;
 float style=0.;
 bool flat_drop=false;
 float flash=1.-smoothstep(.0,.154,t);
 bool main_layer=(layers & 1)!=0;
 bool detail=(layers & 2)!=0;
 bool water=(layers & 4)!=0;
 if(kind==0){
  bool thin=j>1.5;
  alpha=(thin? .83:.84)*curl.y;
  if((thin?detail:main_layer) && alpha>.005){
   vec3 c=crown(u,j,t);
   p=frame*c*curl.x;
   tangent=frame*(crown(u+.006,j,t)-c);
   float v=u*(.22+.78*smoothstep(.24,.97,t));
   if(thin){
    float drift=mod(j,3.)<.5?-.85:j*.36;
    radius=.0014+.0012*cos(u*13.+drift+3.*t)+(j==2.?.0012:0.);
    style=1.;
   }else if(j==1.){
    radius=.0012+.009*(.73+.26*sin(v*14.-3.*t));
   }else{
    radius=.0017+.024*smoothstep(.03,.59,v)*(1.+.21*sin(13.*v-3.*t)+.15*sin(33.*v-7.*t));
   }
   radius*=curl.x*pow(max(0.,sin(PI*u)),.81);
  }
 }else if(kind==1){
  flat_drop=true;
  if(detail && curl.y>.005){
   float a=n.x*TAU+t*(n.z+1.3)+.29*sin(t*3.);
   float r=curl.x*(.107+.068*n.y);
   p=frame*vec3(r*cos(a),curl.x*((n.w-.45)*.228+.079*sin(a)),r*sin(a)*.84);
   float wave=.5+.5*sin(n.y*40.+t*4.5);
   alpha=curl.y*(.2+.8*wave*wave);
   if(mod(j,2.)<.5){
    radius=curl.x*(.003+.008*n.z*n.z);
    style=5.;
   }else{
    radius=curl.x*(.003+.012*n.z);style=2.;alpha*=1.54;
   }
  }
 }else if(kind==2){
  flat_drop=true;
  float z=(t-.065)/.071;
  float glint=exp(-z*z);
  p=frame*vec3(-.024,.038,curl.w);
  if(j==0.){
   radius=.032+.065*curl.z;alpha=.86*glint+curl.z+k;style=2.;
  }else if(j==1.){
   radius=.12+.15*q;alpha=.15+.12*glint+.18*curl.y+.31*curl.z;style=3.;
  }else{
   p=frame*crown(.98,0.,t)*curl.x;
   radius=(q>=.9999?.034+.052*curl.z:.009)*curl.x;alpha=curl.y;style=q>=.9999?2.:5.;
  }
 }else if(kind==3 || kind==4){
  flat_drop=kind==4;
  float id=flat_drop?floor(j/3.):j;
  vec4 start=source[int(id)];
  float feed=inward(t,id);
  if(start.w>=0. && feed>.008){
   if(flat_drop){
    float v=fract(mod(j,3.)/3.+t*(.87+id*.031)+id*.26);
    p=inlet(v,id,t,start.xyz);
    radius=(.014+.005*cos(v*8.+id))*sqrt(feed);
    style=5.;alpha=feed;
   }else{
    p=inlet(u,id,t,start.xyz);
    tangent=inlet(u+.01,id,t,start.xyz)-p;
    float wave=.5+.5*cos(u*16.-t*7.+id);
    radius=(.002+.004*wave*wave*wave*wave)*(1.-u*.65)*feed;
    alpha=feed*.67;
   }
  }
 }else if(kind==5){
  vec3 base=vec3(0.,level.x,0.);
  float edge=level.y;
  float r=0.;
  float width=0.;
  if(j<5.){
   vec4 src=source[int(j)];base=src.xyz;edge=src.w;
   r=.058+.091*fract(t+j*.2);width=.009;alpha=inward(t,j)*.81;
  }else if(j==6.){
   r=.16*power;width=.016;alpha=abs(level.x)<.50?.65:0.;
  }else{
   float age=t-.054*(j-7.);
   r=(.17+2.2*age)*power;width=.032/(j-6.);
   alpha=(age>=0. && level.x>-.95)?(1.-smoothstep(.11,.49,age))*(1.-.21*(j-7.)):0.;
  }
  if(water && edge>0. && alpha>.01){
   float a=u*TAU+t*.41;
   float dx=cos(a);float dz=sin(a);
   p=base+vec3(dx,0.,dz)*(min(edge,r)+.012*cos(4.*a+t*7.));
   p.y+=.007*sin(a*3.+t*8.);
   tangent=vec3(-dz,0.,dx);
   radius=width*(1.+.48*cos(u*46.-t*6.))*abs(sin(TAU*u));
   style=1.;
  }
 }else if(kind==6){
  float r=.124*power;
  p=axis*r*(3.55*u-2.36);
  tangent=axis;radius=r*sin(PI*u)*(.32+1.26*u);
 }else if(kind==7 && detail){
  float age=max(0.,t-u*(j==0.?.095:.058)*power);
  float a=j*2.17+u*7.+t*10.;
  float d=age*(12.+8.*q);
  p=axis*(d-k)+offset*(smoothstep(.0,2.6,k)-smoothstep(.0,2.6,d));
  p+=(side*cos(a)+cross(side,axis)*sin(a))*.124*power*(.56+.58*u);
  tangent=axis;
  radius=(j==0.?.042:.014)*power*(1.-u);
  alpha=.89;style=j==0.?0.:1.;
 }else if(kind==8){
  flat_drop=true;
  style=mod(j,2.)<.5?3.:2.;
  if(j==0.){radius=.42*power;alpha=.67;}
  if(j==1.){radius=.155*power;p=axis*.124*power;alpha=1.27;}
  if(j==2.){radius=.37*power;alpha=flash*.58;}
  if(j==3.){radius=.18*power;alpha=flash*1.38;}
  if(j==4.){radius=.92*power;alpha=.83*flash;}
  if(j==5.){radius=.34*power;alpha=1.39*(1.-smoothstep(.012,.07,t));}
 }else if(kind==9 && main_layer && t<.35){
  float delay=1.-min(1.,t/.19);
  float spread=(1.-delay*delay*delay)*power;
  vec3 c=wing(u,j,t,n,side);
  tangent=wing(u+.008,j,t,n,side)-c;
  p=c*spread;
  radius=(j<3.?.095:.039)*power*pow(max(0.,sin(PI*u)),.76)*(.95+.39*sin(17.*u+j+t*9.));
  alpha=1.-smoothstep(.092,.35,t);style=j<3.?0.:1.;
 }else if(kind>=10 && detail){
  flat_drop=true;
  float age=kind==10?t-.065*n.w:t;
  alpha=kind==10?1.-smoothstep(.11,.31+.53*n.y,age):flash;
  if(age>=0. && alpha>.01){
   float a=n.x*TAU;
   float strength=kind==10?power*(1.3+3.2*n.z):1.81;
   vec3 velocity=(side*cos(a)+axis*sin(a)*.71)*strength+up*(1.+n.y*4.16)*power;
   p=velocity*age-up*(7.5*age*age);
   if(p.y>=level.x){
    radius=(.009+.038*n.w*n.w)*power*sqrt(alpha);style=5.;
   }else if(water && level.y==0. && age<.51){
    p.y=level.x+.03;radius=.022*power;style=4.;alpha*=.59;
   }
  }
 }
 vec3 normal=up;
 if(flat_drop){
  p+=(INV_VIEW_MATRIX[0].xyz*UV.x+INV_VIEW_MATRIX[1].xyz*UV.y)*radius;
 }else if(radius>0.){
  vec3 direction=normal_of(tangent);
  vec3 x=normal_of(cross(direction,abs(direction.y)<.92?up:vec3(1.,0.,0.)));
  normal=x*UV2.x+cross(direction,x)*UV2.y;
  p+=normal*radius;
 }
 VERTEX=flat_drop && alpha<.002?vec3(0.):p;
 NORMAL=normal;
 surface_style=vec2(alpha,style);
}
void fragment(){
 float phase=timing.w;
 float style=surface_style.y;
 float fade=clamp(surface_style.x,0.,1.);
 vec3 ink;
 if(style<0.5){
  // Surface coordinates follow each curling strand. The dark trough separates
  // the two travelling highlights even against pale pool reflections.
  vec2 p=UV*vec2(18.,6.283185);
  float run=p.x-phase*6.;
  float r=sin(p.y*4.+1.1*sin(run)+.6*sin(2.3*run+p.y)+.27*cos(3.4*run-2.*p.y));
  float froth=sin(run*2.+p.y*3.+1.6*r)*sin(run*.59+p.y);
  vec3 n=normalize(NORMAL+.13*vec3(froth,r,sin(run+p.y)));
  float rim=pow(1.-abs(dot(n,VIEW)),2.1);
  float sun=pow(max(0.,dot(n,normalize(vec3(-.44,.62,.67)))),19.);
  float ridge=smoothstep(.78,.998,r+.22*froth);
  float depth=smoothstep(-.88,.8,r+.55*n.y+.6*froth);
  ink=mix(vec3(.004,.078,.133),vec3(.03,.76,.73),depth);
  ink=mix(ink,vec3(.54,1.,.97),.68*ridge);
  ink+=vec3(.78,1.,1.)*(rim*.83+sun*1.4+smoothstep(.88,1.,froth));
  fade*=clamp(.31+rim*.56+ridge*.52+sun,.0,1.)*(FRONT_FACING?.91:.51);
 }else if(style<1.5){
  float fleck=.5+.5*sin(UV.x*28.-phase*8.+sin(17.*UV.x+phase*3.)*2.);
  ink=mix(vec3(.12,.77,.86),vec3(1.35,1.64,1.61),fleck);
  fade*=.36+.64*fleck;
 }else if(style<3.5){
  float d=clamp(length(UV),0.,1.);
  float star=pow(max(0.,1.-abs(UV.x*UV.y)*34.),4.);
  ink=mix(vec3(.95,1.36,1.3),vec3(.025,.91,.94),smoothstep(0.,.63,d));
  fade*=style<2.5?(star*.82+pow(1.-d,6.)*3.)*(1.-d):pow(1.-d,2.3);
 }else{
  float r2=dot(UV,UV);
  float shape=1.-smoothstep(.68,1.,r2);
  float sparkle=1.-smoothstep(.0,.135,dot(UV+vec2(.36,.36),UV+vec2(.36,.36)));
  ink=style<4.5?vec3(.89,.74,.48):mix(vec3(.035,.38,.48),vec3(.47,1.17,1.14),r2)+vec3(1.,1.2,1.18)*sparkle;
  fade*=shape*min(1.,.53+r2+sparkle);
 }
 ALBEDO=ink;
 ALPHA=clamp(fade,0.,1.);
}
