shader_type canvas_item;
render_mode unshaded;
uniform float left_feather=.12;
uniform vec2 lamp=vec2(1065.0,-3250.0);
uniform float lamp_angle=0.0;
uniform vec2 origin=vec2(780.0,-3490.0);
uniform vec2 extent=vec2(2200.0,733.333);
void fragment(){
 vec2 d=TEXTURE_PIXEL_SIZE*.85;
 vec4 c=texture(TEXTURE,UV)*.4;
 c+=texture(TEXTURE,UV+vec2(d.x,d.y))*.15;
 c+=texture(TEXTURE,UV+vec2(-d.x,d.y))*.15;
 c+=texture(TEXTURE,UV+vec2(d.x,-d.y))*.15;
 c+=texture(TEXTURE,UV-d)*.15;
 vec2 world=origin+UV*extent;
 vec2 q=world-lamp;
 float shift=sin(lamp_angle)*max(q.y,0.0);
 float pool=exp(-pow((q.x-shift)/210.0,2.0))*smoothstep(-20.0,80.0,q.y)*(1.0-smoothstep(330.0,680.0,q.y));
 float dim=1.0-.12*exp(-pow((q.x+shift*1.8)/260.0,2.0))+.2*pool;
 float mouth_top=mix(1.0,smoothstep(0.0,.14,UV.y),smoothstep(1250.0,1700.0,world.x));
 float mouth_bottom=mix(1.0,1.0-smoothstep(.80,1.0,UV.y),smoothstep(1400.,1740.,world.x));
 // The source's right third belongs to the retired forest. End the cave
 // behind its last support, revealing the already registered bay distance.
 // This matte is fixed in the world, independent of camera/cart milestones.
 COLOR=vec4(c.rgb*dim,c.a*mouth_top*mouth_bottom*smoothstep(0.0,left_feather,UV.x)*(1.0-smoothstep(1620.0,1980.0,world.x)));
}
