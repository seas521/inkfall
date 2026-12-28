shader_type canvas_item;
render_mode unshaded;
uniform vec2 feet;
// Low resolution optical plane. Sample coverage only, never the playfield.
void fragment(){
 vec2 d=TEXTURE_PIXEL_SIZE*1.22;
 float a=0.;
 for(int x=-2;x<=2;x++){
  for(int y=-2;y<=2;y++){
   vec2 t=vec2(float(x),float(y));
   a+=texture(TEXTURE,UV+d*t).a*exp(-.44*dot(t,t));
  }
 }
 vec2 gap=(UV*vec2(7800.,4200.)-vec2(4200.,600.)-feet+vec2(0.,34.))/vec2(153.,130.);
 COLOR=vec4(vec3(0.),min(1.,a*.144)*mix(.065,.98,smoothstep(.36,1.7,length(gap))));
}
