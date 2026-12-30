shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
varying float ph;
void vertex(){ph=MODEL_MATRIX[3].x*4.;MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);VERTEX.x+=.48*sin(ph+TIME*.48);VERTEX.y+=.08*cos(TIME*.8+ph);}
void fragment(){vec2 p=UV*2.-1.;p.y+=.15*sin(p.x*4.+TIME+ph);float w=max(0.,1.-dot(p,p));ALBEDO=vec3(.72,.83,.91);ALPHA=.135*w*w*(.7+.3*cos(p.x*6.-TIME+ph))*smoothstep(.45,2.,-VERTEX.z);}
