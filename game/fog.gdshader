shader_type canvas_item;
render_mode unshaded;
uniform sampler2D sight : filter_linear, repeat_disable;
uniform float night;
uniform float overview=0.;
void fragment(){
	vec2 p=floor(UV*1365.)/1365.;
	float light=texture(sight,p).r;
	float fade=1.-smoothstep(.48,.92,light);
	float unexplored=1.-smoothstep(.08,.43,light);
	float opacity=fade*(.49+.07*night)+unexplored*(.445-.05*night);
	vec3 deep=mix(vec3(.035,.10,.195),vec3(.034,.105,.157),unexplored);
	COLOR=vec4(deep,opacity*(1.-overview*.29));
}
