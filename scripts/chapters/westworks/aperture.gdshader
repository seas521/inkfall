shader_type canvas_item;
render_mode unshaded;
uniform sampler2D frame : hint_screen_texture, filter_linear, repeat_disable;
uniform vec2 focus;
uniform float amount;
void fragment(){
 vec2 d=(SCREEN_UV-focus)*vec2(1.56,1.47);
 float iris=dot(d,d)+.035*sin(11.*SCREEN_UV.x+3.*SCREEN_UV.y)*d.y;
 float edge=smoothstep(.21,1.30,iris);
 float roof=1.-smoothstep(-.12,.23,SCREEN_UV.y+.026*sin(SCREEN_UV.x*7.));
 float coverage=max(edge*.80,roof*.39);
 // Soften the silhouette in optical space without lifting its black core.
 vec2 uv=SCREEN_UV;
 // A close core keeps small gestures readable. The outer taps broaden
 // towards the sides without ever sampling a second, displaced outline.
 float defocus=smoothstep(.065,.77,iris);
 vec2 r=SCREEN_PIXEL_SIZE*clamp(.00148/SCREEN_PIXEL_SIZE.y,.85,2.5)*(.92+.94*defocus);
 vec3 src=texture(frame,uv).rgb;
 vec3 c=src*.20;
 c+=.11*(texture(frame,uv+vec2(r.x,0.)).rgb+texture(frame,uv-vec2(r.x,0.)).rgb
        +texture(frame,uv+vec2(0.,r.y)).rgb+texture(frame,uv-vec2(0.,r.y)).rgb);
 c+=.065*(texture(frame,uv+r).rgb+texture(frame,uv-r).rgb
        +texture(frame,uv+vec2(r.x,-r.y)).rgb+texture(frame,uv-vec2(r.x,-r.y)).rgb);
 vec2 a=r*vec2(1.84,.47), b=r*vec2(-.47,1.84);
 c+=.025*(texture(frame,uv+a).rgb+texture(frame,uv-a).rgb+texture(frame,uv+b).rgb+texture(frame,uv-b).rgb);
 COLOR=vec4(mix(src,c,amount)*(1.-coverage*amount),1.);
}
