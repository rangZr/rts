shader_type canvas_item;
render_mode unshaded;
uniform sampler2D lanes : filter_linear, repeat_disable;
varying vec2 ground;
float dice(vec2 v) {
	vec3 a=fract(vec3(v.xyx)*vec3(.1031,.11369,.13787));
	a+=dot(a,a.yzx+19.19);
	return fract((a.x+a.y)*a.z);
}
void vertex(){
	ground=VERTEX;
}
void fragment(){
	vec2 p=floor(ground/3.)*3.;
	float grain=dice(p);
	float light=sin(p.x*.0026+p.y*.008)+sin(p.x*.007-p.y*.004)+.65*sin(p.y*.024+sin(p.x*.021));
	float shade=floor((light+grain*.87)*1.64)/1.64;
	vec3 grass=COLOR.rgb * (vec3(.986,1.,.99)+shade*vec3(.041,.016,-.008));
	vec2 bend=vec2(sin(p.y*.065+p.x*.05),cos(p.x*.09+p.y*.043))*6.;
	float road=texture(lanes,.5+(p+bend)/8192.).r;
	float wear=road+0.32*(grain-.5)+.05*sin(dot(p,vec2(.014,.058)));
	vec3 mud=mix(vec3(.744,.605,.316),vec3(.908,.803,.485),.42+grain*.19);
	if(grain>.953){mud+=vec3(.07,.074,.085);}
	if(grain<.045){mud-=vec3(.076,.066,.038);}
	grass=mix(grass,mud,step(.29,wear)*.19+step(.52,wear)*.44+step(.78,wear)*.23);
	COLOR=vec4(grass,COLOR.a);
}
