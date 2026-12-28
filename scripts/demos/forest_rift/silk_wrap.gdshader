shader_type canvas_item;
uniform vec4 ties[10]; // UV contact, inward direction, length wound across the body
uniform int count = 0;
void fragment(){
	float body = texture(TEXTURE, UV).a;
	float threads = 0.0;
	for (int i=0;i<10;i++){
		if(i>=count)break;
		vec4 tie=ties[i];
		float travel=(UV.x-tie.x)*tie.z;
		float arc=sin(clamp(travel,0.,1.)*3.14159);
		float y=tie.y + arc*(.055+.012*sin(float(i))) - travel*(.07+.09*sin(float(i)*2.1));
		float dist=abs(UV.y-y);
		float aa=max(fwidth(UV.y)*.68,.002);
		float reach=smoothstep(-.02,.01,travel)*(1.-smoothstep(tie.w-.025,tie.w,travel));
		float strand=1.-smoothstep(.003,.003+aa,dist);
		float fine=1.-smoothstep(.001,.001+aa,abs(UV.y-y-.012*arc));
		threads=max(threads,reach*(strand*.72+fine*.24));
	}
	COLOR=vec4(vec3(.63),body*min(threads,.86));
}
