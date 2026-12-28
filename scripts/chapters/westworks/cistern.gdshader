shader_type canvas_item;
render_mode unshaded;
// A single concrete back wall below the service floor. Shadows soften away from the slot.
uniform float fill;
uniform float clock;
float bell(float x){return exp(-x*x);}
void fragment(){
 vec2 p=UV*vec2(710.,680.);
 float x=p.x, y=p.y;
 float u=x+.49*y;
 float haze=.55+.45*bell((y-360.)/310.);
 float key=bell((u-712.)/(114.+.14*y))*(1.-.38*bell((u-779.)/(12.+.03*y)));
 float bay=bell((u-230.)/(133.+.22*y));
 float clerestory=bell((u-238.)/(84.+.12*y))*(1.-.49*bell((u-202.)/(11.+.05*y)));
 float spill=bell((x-155.)/197.)*bell((y-149.)/311.);
 float bounce=bell((x-375.)/199.)*bell((y-622.)/130.);
 float light=.024+.092*haze+.207*key+.13*bay+.116*bounce;
 float shadow=bell((x-603.)/28.)+.81*bell((x-76.)/46.)+.52*bell((x-296.)/47.);
 light*=1.-.58*shadow;
 light*=.51+.49*smoothstep(22.,128.,y);
 light+=spill*(.13+.14*clerestory);
 // Raking light crosses the pipe and its wall brackets behind the glassy surface.
 float slit=bell((x+.31*y-196.)/(72.+.16*y));
 light+=slit*bell((y-222.)/214.)*.25;
 light*=.4+.6*smoothstep(0.,86.,min(x,710.-x));
 // Reflected spill stays close to each free surface as the levels equalise.
 float level=x<320.?mix(80.,440.,fill):mix(680.,440.,fill);
 float drift=x*.021-clock*.48;
 float breath=sin(drift+sin(x*.013+clock*.37))*9.+sin(.032*x+clock*.71)*4.;
 float mist=bell((y-level+32.+breath)/53.)*smoothstep(0.,46.,level-y);
 float wet=x<320.?1.:smoothstep(.0,.24,fill);
 float spill_mask=bell((x-154.)/121.)+.85*bell((x-488.)/143.);
 light+=wet*spill_mask*(.082*mist+.052*bell((y-level+69.+breath)/127.));
 COLOR=vec4(vec3(light),1.);
}
