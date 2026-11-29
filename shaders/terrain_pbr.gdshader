shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec3 grass_tint : source_color = vec3(0.25,0.38,0.23);
uniform vec3 rock_tint : source_color = vec3(0.38,0.37,0.34);
uniform float detail_scale = 8.0;
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7))) * 43758.5453); }
float noise(vec2 p) {
 vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
 return mix(mix(hash(i),hash(i+vec2(1.0,0.0)),f.x),mix(hash(i+vec2(0.0,1.0)),hash(i+vec2(1.0,1.0)),f.x),f.y);
}
void fragment() { float n=noise(UV*detail_scale)*0.12+noise(UV*detail_scale*3.0)*0.05; float r=smoothstep(0.45,0.72,n+0.42); ALBEDO=mix(grass_tint,rock_tint,r)+n; ROUGHNESS=0.92; }
