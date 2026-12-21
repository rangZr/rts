shader_type canvas_item;
render_mode unshaded;
uniform float seconds;
uniform bool meadow=false;
uniform vec2 size_px=vec2(6400.0,4800.0);
uniform float danger;
float hash(vec2 p){
	vec3 a=fract(vec3(p.xyx)*vec3(.1031,.11369,.13787));
	a+=dot(a,a.yzx+19.19);
	return fract((a.x+a.y)*a.z);
}
float n2(vec2 p){
	vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void fragment(){
	vec2 p=floor((UV-.5)*size_px/3.)*3.;
	float t=seconds;
	vec2 q=abs(p)-vec2(864.,512.);
	vec2 d=abs(q)-vec2(452.,286.);
	float shore=length(max(d,0.))+min(max(d.x,d.y),0.)-104.;
	float depth=length(p*vec2(1.,1.28));
	if(meadow){ shore = depth<565.?max(0.,526.-depth):abs(sin(p.x*.006+p.y*.007))*100.+10.; }
	float swell=n2(p*vec2(.004,.012)+vec2(t*.07,t*.02));
	shore+=floor(swell*8.)*5.+8.*sin(floor(t*6.)/6.+p.x*.02);
	vec3 dark=vec3(.065,.287,.440);
	vec3 deep=vec3(.09,.370,.520);
	vec3 shelf=vec3(.100,.504,.626);
	vec3 aqua=vec3(.16,.62,.682);
	vec3 light=vec3(.24,.724,.732);
	vec3 sea=mix(dark,deep,step(.24,swell));
	sea=mix(sea,shelf,step(shore,310.));
	sea=mix(sea,aqua,step(shore,188.));
	sea=mix(sea,light,step(shore,126.));
	sea=mix(sea,vec3(.33,.777,.74),step(shore,80.));
	float rip=n2(p*vec2(.010,.040)+vec2(-t*.08,t*.025));
	if (rip>.64)sea+=vec3(.014,.040,.041);
	if (rip<.30)sea-=vec3(.015,.028,.042);
	float ang=atan(p.y*1.28+0.01,p.x+0.01);
	float spin=depth+9.*sin(ang*5.+1.6*t)+6.*sin(ang*3.-2.2*t)+20.*swell;
	if(spin<290.)sea=mix(sea,vec3(.048,.232,.398),.5);
	if(spin<201.)sea=mix(sea,vec3(.036,.171,.307),.62);
	if(spin<305. && mod(spin+ang*27.+t*23.,46.)<4. && rip>.47) sea+=vec3(.047,.166,.200);
	sea=mix(sea,vec3(.147,.090,.292)+sea*.35,danger*clamp(1.-depth/445.,0.,1.));
	vec2 row=floor(p/vec2(99.,42.));
	vec2 cell=mod(p,vec2(99.,42.));
	float u=hash(row);
	float x=cell.x-(u*62.+18.)-sin(floor(t*6.)*.166+u*30.)*6.;
	float y=cell.y-floor(hash(row+.81)*10.)*3.;
	float glint=sin(t*2.2+u*39.+row.y);
	if(abs(x)<11. && y==0. && glint>-.4)sea+=vec3(.042,.106,.105);
	if(abs(x)<6. && y==-3. && glint>.15)sea+=vec3(.054,.151,.151);
	if(abs(x)<2. && abs(y)<6. && glint>.93)sea+=vec3(.35,.41,.35);
	COLOR=vec4(sea,1.);
}
