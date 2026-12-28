shader_type canvas_item;
render_mode unshaded;
uniform vec2 centre;
uniform vec2 span;

uniform vec2 lamps[5];
uniform vec4 openings[10];
float beam(vec2 d,float spread,float reach,float angle){
 float axial=d.y/reach;
 float radius=18.+max(0.,d.y)*spread;
 float rim=abs(d.x-angle*d.y)/radius;
 return smoothstep(-.015,.047,axial)*(1.-smoothstep(.18,1.,axial))*(1.-smoothstep(.26,1.3,rim));
}
uniform float car_y;
uniform vec2 walker;
uniform vec2 weight_pos;
uniform vec2 blade_pos;
// Same incidence as the aperture rays. Only attenuate scattered light.
float occlusion(vec2 p,vec2 source,float radius,float reach){
 vec2 d=p-source;
 float across=abs(d.x+.68*d.y);
 float spread=radius*1.2+.36*max(d.y,0.);
 return smoothstep(0.,radius,d.y)*(1.-smoothstep(.15*reach,reach,d.y))
       *(1.-smoothstep(.35*radius,spread,across));
}
uniform float clock;
uniform vec2 ramp_center;
uniform float hatch;
uniform float wind_travel;
uniform vec3 strikes[3];
uniform vec2 rotor_phase;
uniform float seam;

float hash(vec2 p){
 vec3 q=fract(p.xyx*vec3(.1031,.103,.0973));q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
float noise(vec2 p){
 vec2 a=floor(p),f=fract(p);f=f*f*(3.-2.*f);
 return mix(mix(hash(a),hash(a+vec2(1,0)),f.x),mix(hash(a+vec2(0,1)),hash(a+1.),f.x),f.y);
}
float pool(vec2 p, vec2 c,vec2 spread){vec2 d=(p-c)/spread;return exp(-dot(d,d));}
void fragment(){
 vec2 p=centre+(UV-.5)*span;
 // Slow suspended haze and thinner air shearing across the gallery.
 // World coordinates keep the eddies moving independently of camera travel.
 float updraft=pool(p,vec2(-2192.,2490.),vec2(210.,540.))*rotor_phase.y;
 float eddy=noise(p/vec2(226.,141.)+clock*vec2(.038,.065))-.5;
 vec2 q=p+vec2(-clock*9.,clock*2.6)+vec2(70.,52.)*eddy;
 float bank=noise(q/vec2(364.,169.));
 vec2 drift=p+vec2(clock*24.,clock*4.8+eddy*78.+bank*57.+updraft*34.);
 float wisp=noise((drift+vec2(-.31*drift.y,.31*drift.x))/vec2(186.,96.));
 float filaments=noise((drift+vec2(clock*12.,24.*wisp))/vec2(98.,54.));
 float haze=.55*bank+.29*wisp+.16*filaments;
 float streak=noise(vec2((p.x+p.y*.29)/91.,p.y/770.));
 float light=pool(p,vec2(298,317),vec2(340,370))*.66+pool(p,vec2(1110,575),vec2(437,290))*.30;

 light+=pool(p,vec2(1580,1540),vec2(667,470))*.49+pool(p,vec2(320,1460),vec2(510,270))*.49;
 light+=pool(p,vec2(-585,1650),vec2(422,324))*.45+pool(p,vec2(-1510,1340),vec2(467,584))*.59;
 light+=pool(p,vec2(-2600,1090),vec2(491,289))*.46+pool(p,vec2(-2770,1790),vec2(470,393))*.42;
 light+=pool(p,vec2(-2080,2470),vec2(522,452))*.82+pool(p,vec2(-3110,2430),vec2(362,300))*.36;
 light+=.42*pool(p,vec2(1740,1100),vec2(177,381))+.27*pool(p,vec2(819,580),vec2(341,188));
 light+=.24*pool(p,vec2(-2090,2480),vec2(300,281));
 float slot=noise(vec2((p.x+p.y*.34)/234.,p.y/990.));
 float ray=pow(streak,3.)*pool(p,vec2(2110,372),vec2(540,650));
 float scatter=0.;
 float air=(.085+light)*(.42+.62*haze+.30*streak)+ray*.155;
 air+=.26*pool(p,vec2(33,163),vec2(115,205));
 air+=.38*pool(p,vec2(-1280,1645),vec2(204,141));
 air*=.76+.30*smoothstep(.23,.8,slot);
 air+=.12*pool(p,vec2(1430,1590),vec2(412,174));
 air*=smoothstep(-120.,240.,p.y+100.*haze);
 float fade=mix(1.,smoothstep(-34.,158.,p.y+28.*haze),seam);
 float plume=smoothstep(.21,.68,haze+.16*streak);
 float falloff=pool(p,vec2(2080.,483.),vec2(345.,600.))+.62*pool(p,vec2(-1580.,1430.),vec2(430.,340.));
 float veil=.13+.32*plume+.06*falloff;
 // The bay is LDR. Direct scene preview uses the HDR root.
 float shaft=0.;
 float strength=0.;
 float slant=0.;
 for(int i=0;i<10;i++){
  vec4 l=openings[i];
  vec2 d=p-l.xy;
  if(abs(d.x)<760. && d.y> -12. && d.y<710.){
   float b=beam(d,.295,710.,l.z);
   if(b>shaft){shaft=b;strength=l.w;slant=l.z;}
  }
 }
 float penumbra=noise(vec2((p.x-p.y*slant)*.024,p.y*.001+clock*.013));
 float lamp_scatter=(.38+.44*haze+.18*penumbra);
 float pendant=0.;
 for(int i=0;i<5;i++){
  vec2 d=p-lamps[i];
  if(abs(d.x)<360. && d.y> -8. && d.y<390.)pendant+=beam(d,.65,390.,-.055);
 }
 float lit=strength*shaft*(.28+.72*penumbra)+.37*pendant;
 air=air*.76+lamp_scatter*lit*.91;

 air+=.12*pool(p,vec2(819,593),vec2(297,216));
 air+=.15*pool(p,vec2(-1350,1600),vec2(419,240));
 air+=.12*pool(p,vec2(148,1577),vec2(507,230));
 air+=.12*pool(p,vec2(-1207,1060),vec2(181,161));
 // Oblique spill behind the upper landing separates the broken rail from the roof.
 vec2 landing=p-vec2(-1770.,1070.);
 landing.x+=.46*landing.y;
 air+=.43*pool(landing,vec2(0.),vec2(216.,144.))*(.5+.65*haze);
 // Raking light through the cut between the ore chute and the ladder.
 vec2 cut_air=p-vec2(-3015.,1810.);
 cut_air.x+=.37*cut_air.y;
 air+=(.54*pool(cut_air,vec2(0.),vec2(160.,318.))
     +.42*pool(p,vec2(-3125.,2160.),vec2(210.,108.)))*(.50+.63*haze+.28*streak);
 // Openings in the back wall at the two ends of the rail bed.
 // Keep their light off the playable steel and let the wall ribs occlude it.
 float oblique=p.x+.57*(p.y-1600.);
 float gap=pool(p,vec2(573,1610),vec2(352,326))+
           pool(p,vec2(1249,1580),vec2(297,357))+
           pool(p,vec2(-1540,1490),vec2(206,458))+
           pool(p,vec2(1150,621),vec2(231,265));
 float shadow=smoothstep(32.,132.,abs(mod(oblique+86.,438.)-219.));
 air+=gap*(.09+.42*shadow)*(.32+.9*haze);
 // Backlight belongs to the distant bay, behind the moving slides.
 air+=.105*pool(p,vec2(466.,1642.),vec2(316.,122.))*(.5+.5*haze);
 // Diffuse spill through the intake and the broken gallery above the bus.
 air+=.44*pool(p,vec2(-2180.,2814.),vec2(183.,161.))*(.71+.39*haze);
 air+=.42*pool(p,vec2(-2830.,2490.),vec2(430.,210.))*(.47+.56*haze+.21*streak);
 air+=.24*pool(p,vec2(-2190.,1950.),vec2(155.,314.))*(.52+.67*haze);
 air+=.33*pool(p,vec2(-2860.,2808.),vec2(530.,144.))*(.75+.34*haze);
 air+=.48*pool(p,vec2(-2960.,2360.),vec2(283.,148.));
 vec2 well=p-vec2(-2650.,2620.);
 float slit=well.x+.55*well.y;
 float rake=exp(-pow(abs(slit+186.)/126.,2.))+.58*exp(-pow(abs(slit-57.)/68.,2.));
 air+=rake*pool(p,vec2(-2750.,2600.),vec2(642.,341.))*(.29+.42*haze+.14*streak);
 air+=.69*pool(p,vec2(-3010.,2820.),vec2(168.,90.));
 air+=.52*pool(p,vec2(-2530.,2820.),vec2(111.,77.));
 air+=.79*pool(p,vec2(-2980.,2368.),vec2(156.,127.));
 air+=.33*pool(p,vec2(-2220.,2696.),vec2(127.,78.));
 air+=.36*pool(p,vec2(-2970.,2065.),vec2(430.,188.));
 if(p.y>2100. && p.x< -1830.){
  // Spill fades under the inlet shoulder before reaching the reservoir.
  float bay=smoothstep(2170.,2340.,p.y)*(1.-smoothstep(-2090.,-1840.,p.x));
  vec2 back_wall=p-centre*vec2(.074,.039);
  float clearance=smoothstep(-2900.,-2510.,back_wall.x+.51*(back_wall.y-2460.));
  float beam_x=p.x+.68*(p.y-2630.);
  float opening=1.-smoothstep(28.,109.,abs(beam_x+2650.));
  opening+=.72*(1.-smoothstep(14.,88.,abs(beam_x+2835.)));
  opening+=.51*(1.-smoothstep(22.,108.,abs(beam_x+2320.)));
  float depth_fog=pool(p,vec2(-2690.,2615.),vec2(704.,442.));
  float rail_y=2618.+162.*clamp((p.x+3500.)/440.,0.,1.);
  float under=smoothstep(rail_y,rail_y+34.,p.y)*(1.-smoothstep(-2650.,-2590.,p.x));
  float cast=occlusion(p,ramp_center-vec2(0.,19.),56.,172.);
  float transmission=(1.-.63*under)*(1.-.58*cast);
  float shade_body=occlusion(p,walker-vec2(0.,41.),19.,170.);
  float shade_iron=max(occlusion(p,weight_pos,34.,205.),occlusion(p,blade_pos,14.,140.));
  transmission*=1.-.68*max(shade_body,shade_iron);
  air+=.17*pool(p,vec2(-2780.,2834.),vec2(162.,72.))*(.5+.65*haze);
  scatter=clearance*opening*bay*depth_fog*transmission*(.50+.55*haze+.15*streak);
  air*=mix(1.,(.58+.28*clearance)*(.65+.35*transmission),bay);
  air+=scatter*.60;
  air*=1.-.18*bay;
  // Light enters the bell mouth from the right, behind the rotor.
  vec2 throat=p-vec2(-2192.,2944.);
  float vent=pool(throat,vec2(22.,-8.),vec2(111.,67.));
  float vane=cos(.031*(throat.x+.36*throat.y)+3.*rotor_phase.x);
  air+=vent*(.49+.18*haze-.09*vane*rotor_phase.y);
  air*=1.-.51*(1.-smoothstep(144.,218.,abs(throat.x)))*smoothstep(89.,144.,abs(throat.x))*smoothstep(-90.,-34.,throat.y);
  for(int i=0;i<3;i++){
   vec3 spark=strikes[i];
   float bounce=.91*spark.z*pool(p,spark.xy,vec2(138.,114.))*(.54+.51*haze);
   air+=bounce;
   scatter+=bounce;
  }
 }
 // The loft traps dust under the suspended floor. A narrow light path
 // opens with the hinged lid, then fans out towards the bottom of the ladder.
 float mill=smoothstep(820.,1190.,p.x)*(1.-smoothstep(2150.,2480.,p.x))
            *smoothstep(675.,842.,p.y)*(1.-smoothstep(1740.,1990.,p.y));
 if(mill>0.){
  vec2 well=p-vec2(1790.,710.);
  float settle=noise((p-vec2(clock*3.,clock*13.)+vec2(19.*eddy,37.*bank))/vec2(75.,192.));
  float leak=beam(well,.157,1090.,-.095)*hatch;
  float floor_gap=pool(well,vec2(-57.,850.),vec2(145.,193.));
  vec2 lamp=p-lamps[1];
  float cone=beam(lamp,.51,328.,-.035);
  float soffit=smoothstep(1275.,1410.,p.y);
  float low=pool(p,vec2(1430.,1654.),vec2(560.,88.));
  float dust=.34+.66*settle;
  float room=.044+air*(.26+.18*soffit);
  room+=dust*(.58*leak+.30*hatch*floor_gap)+(.43+.47*settle)*cone;
  room+=.23*low*(.45+.73*wisp)+.31*pool(p,vec2(1210.,1526.),vec2(242.,175.))*dust;
  air=mix(air,room,mill);
  veil=mix(veil,.12+.22*low*wisp+.27*leak*settle+.19*cone,mill);
 }
 // Backlit louvres high on the far side of the exhaust chamber.
 vec2 bay_pos=p-vec2(-2192.,2440.);
 float chamber=(1.-smoothstep(315.,680.,abs(bay_pos.x)))*smoothstep(1640.,1920.,p.y)*(1.-smoothstep(2900.,3070.,p.y));
 if(chamber>0.){
  vec2 wall=bay_pos-(centre-vec2(-2192.,2440.))*vec2(.32,.19);
  float side=wall.x+.035*wall.y;
  float sill=wall.y+.12*wall.x;
  float jamb=smoothstep(-276.,-218.,side)*(1.-smoothstep(135.,185.,side));
  float vent=jamb*smoothstep(-365.,-319.,sill)*(1.-smoothstep(-125.,-84.,sill));
  float vanes=smoothstep(5.,26.,abs(mod(sill+15.,68.)-34.));
  float post=smoothstep(2.,32.,abs(side+155.));
  float sun=pool(wall,vec2(70.,-205.),vec2(235.,155.));
  float rake=bay_pos.x+.49*(bay_pos.y-136.);
  float beam_air=pool(vec2(rake,bay_pos.y),vec2(18.,108.),vec2(175.,403.));
  float glow=.065+.085*bank+.25*pendant+.25*sun;
  glow+=vent*post*(.14+.37*vanes)*(.54+.64*sun);
  glow+=beam_air*(.19+.40*haze+.11*streak);
  glow+=.21*pool(bay_pos,vec2(-90.,-505.),vec2(240.,205.));
  float pier=1.-smoothstep(40.,86.,abs(side+293.));
  glow*=1.-.55*pier;
  air=mix(air,glow+air*.67*smoothstep(100.,390.,bay_pos.y),chamber);
  veil=mix(veil,.10+.18*haze+.19*beam_air,chamber);
 }
 // Cold air drawn through the outlet. Integrating rotor speed keeps the
 // stream continuous through coast-down, even while the camera is rising.
 vec2 jet=vec2(p.x+2192.,2870.-p.y);
 float reach=smoothstep(-10.,85.,jet.y)*(1.-smoothstep(1030.,1260.,jet.y));
 float turn=smoothstep(935.,1230.,jet.y);
 jet.x-=turn*140.;
 float wind=rotor_phase.y;
 float duct=reach*(1.-smoothstep(100.,362.,abs(jet.x)));
 if(duct>0.){
  vec2 flow=vec2(jet.x,wind_travel-jet.y);
  float curl=noise(flow/vec2(110.,213.)+vec2(clock*.055,0.))-.5;
  float core=jet.x+curl*95.+eddy*39.;
  float wash=noise(vec2(core/46.,flow.y/136.));
  float lift=wind*duct*(1.-smoothstep(32.,143.,abs(core)));
  float flank=pool(jet,vec2(80.,521.),vec2(140.,520.));
  air*=1.-duct*.18;
  air+=.095*flank*duct*(.51+.49*bank)+lift*(.039+.18*wash);
  veil=mix(veil,.13+.18*bank,duct)+lift*(.04+.27*wash);
 }
 vec2 lip=p-vec2(-2068.,1664.);
 lip.x+=.48*lip.y;
 float exit_light=pool(lip,vec2(0.),vec2(158.,236.));
 air+=exit_light*(.49+.46*haze);
 veil+=exit_light*(.19+.17*wisp);
 // The cage has a narrow roof vent and a second, deeper inspection cut.
 // Keep the lower well in shadow, even as the ladder enters the frame.
 float pit=smoothstep(1300.,1710.,p.x)*(1.-smoothstep(850.,1130.,p.y));
 if(pit>0.){
  vec2 back=p-centre*vec2(.135,.063);
  float flank=noise(back/vec2(53.,118.))-.5;
  float slit=back.x+.41*(back.y-490.)-1986.+16.*flank;
  float vent=(1.-smoothstep(9.,79.,abs(slit)))*smoothstep(148.,430.,back.y)*(1.-smoothstep(511.,724.,back.y));
  float cut=pool(back,vec2(1654.,554.),vec2(94.,173.));
  float throat=pool(p,vec2(1777.,694.),vec2(107.,171.));
  float floor_light=pool(p,vec2(2210.,657.),vec2(224.,79.));
  float bounce=pool(p,vec2(1920.,663.),vec2(290.,83.));
  float local=.037+(.039+.035*flank)*plume;
  local+=(.33*vent+.23*cut+.22*throat+.18*floor_light+.12*bounce)*(.59+.46*haze);
  local+=.08*shaft*penumbra;
  local+=.13*pool(back,vec2(1850.,584.),vec2(55.,126.))*(.48+.62*haze);
  local*=1.-.67*smoothstep(707.,817.,p.y+flank*50.)*smoothstep(1780.,1930.,p.x);
  vec2 car=p-vec2(2280.,car_y);
  float skylight=pool(car,vec2(8.,-54.),vec2(108.,83.));
  float lintel=smoothstep(-150.,-76.,car.y+.28*car.x);
  local+=.19*skylight*lintel*(.55+.53*haze);
  local*=1.-.45*pool(car,vec2(33.,32.),vec2(147.,28.));
  air=mix(air,local,pit);
  veil=mix(veil,.13+.11*plume,pit);
 }
 // Keep dark recesses still. In the spill, thin veils pass in front of
 // distant steel, leaving the interactive silhouettes untouched.
 float drift_light=smoothstep(.12,.69,air)*smoothstep(15.,230.,p.y);
 float curl=smoothstep(.30,.79,.65*wisp+.35*filaments);
 float breeze=drift_light*(curl-.47);
 veil=clamp(veil+breeze*.35,.06,.81);
 air*=1.+breeze*.115;
 air=air/(1.+.24*air);
 veil+=.13*shaft+.15*pendant;
 air=pow(max(air-.038,0.),mix(1.95,.96,seam));
 COLOR=vec4(air,veil,fade+clamp(scatter*.45,0.,.82),1.);
}
