// Procedural wet character shading adapted from the shader supplied by the user.
// Shared by the articulated rig and VAT; no transparent extra pass.
float cw_hash(vec2 p) {
	p=fract(p*vec2(127.1,311.7));
	p+=dot(p,p+34.23);
	return fract(p.x*p.y);
}

vec2 cw_ripple(vec2 uv,float t) {
	vec2 local=fract(uv)-vec2(0.5);
	float h=cw_hash(floor(uv));
	float phase=fract(t+h);
	float d=length(local);
	float ring=(1.0-smoothstep(0.0,0.05,abs(d-phase*0.42)))*(1.0-phase);
	return local/max(d,0.0001)*ring*step(0.35,h);
}

vec2 cw_streak(vec2 uv,float t) {
	vec2 grid=vec2(uv.x*2.2,uv.y*0.45);
	vec2 local=fract(grid);
	float h=cw_hash(floor(grid));
	float drop=fract(t*(0.6+h*0.8)+h*7.0);
	float wobble=0.5+0.18*sin(uv.y*6.0+h*6.283185);
	float dx=local.x-wobble;
	float dy=local.y-drop;
	float tail=(1.0-smoothstep(0.0,0.28,dy))*step(0.0,dy);
	float bead=exp(-dx*dx*95.0)*tail*step(0.3,h);
	return vec2(-dx*8.0*bead,-0.35*bead);
}

// part IDs: 0 shirt, 1 skin, 2 hair, 3 eyes, 4 trousers, 5 boots,
// 6 wood, 7 metal. Work in world axes so drips always follow gravity.
void cw_surface(int part,vec3 relative_pos,vec3 view_normal,vec3 view_dir,
	mat4 inv_view,mat4 view_matrix,float wet,float exposure,float rain,
	float t,float detail,float daylight,inout vec3 color,inout float rough,
	inout float spec,inout vec3 normal_out,inout vec3 emission) {
	if (wet>0.002) {
		vec3 nw=normalize((inv_view*vec4(view_normal,0.0)).xyz);
		float top=smoothstep(0.10,0.85,nw.y);
		float side=1.0-abs(nw.y);
		float soaked=clamp(wet*mix(0.60,1.12,top),0.0,1.0);
		float darken=0.38;
		float target_rough=0.28;
		float target_spec=0.58;
		if (part==1) {darken=0.12;target_rough=0.21;target_spec=0.65;}
		else if (part==2) {darken=0.27;target_rough=0.16;target_spec=0.70;}
		else if (part==3) {darken=0.03;target_rough=0.23;target_spec=0.45;}
		else if (part==5) {darken=0.23;target_rough=0.20;target_spec=0.65;}
		else if (part==6) {darken=0.24;target_rough=0.35;target_spec=0.46;}
		else if (part==7) {darken=0.08;target_rough=0.13;target_spec=0.78;}
		color*=1.0-darken*soaked;
		rough=mix(rough,target_rough,soaked);
		spec=mix(spec,target_spec,soaked);
		if (detail>0.01 && part!=3) {
			// Wavelength-aware fade avoids noisy subpixel droplets.
			vec2 streak=cw_streak(vec2((relative_pos.x+relative_pos.z)*0.7071068,-relative_pos.y)*12.0,t);
			vec2 ring=vec2(0.0);
			if (exposure*rain>0.01 && top>0.05) {
				ring=cw_ripple(relative_pos.xz*15.0,t*2.4)*top*rain*exposure;
			}
			vec3 tangent=vec3(nw.z,0.0,-nw.x);
			tangent/=max(length(tangent),0.001);
			vec3 down=vec3(0.0,-1.0,0.0)+nw*nw.y;
			vec3 perturb=(tangent*streak.x+down*streak.y)*side+vec3(ring.x,0.0,ring.y);
			perturb-=nw*dot(perturb,nw);
			nw=normalize(nw+perturb*0.35*soaked*detail);
			normal_out=normalize((view_matrix*vec4(nw,0.0)).xyz);
			emission+=vec3(0.65,0.78,0.91)*length(ring)*0.045*soaked*detail;
		}
		float rim=pow(1.0-clamp(dot(normalize(normal_out),normalize(view_dir)),0.0,1.0),3.2);
		emission+=vec3(0.30,0.40,0.56)*rim*0.22*soaked*mix(0.20,1.0,daylight);
	}
}
