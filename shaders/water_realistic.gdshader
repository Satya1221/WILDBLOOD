shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;
uniform vec3 shallow_color : source_color = vec3(0.18,0.39,0.43);
uniform vec3 deep_color : source_color = vec3(0.04,0.15,0.22);
uniform float wave_scale=4.0; uniform float wave_speed=0.35;
void fragment(){ float w=sin(UV.x*wave_scale+TIME*wave_speed)*cos(UV.y*wave_scale*0.8+TIME*wave_speed*0.7); ALBEDO=mix(deep_color,shallow_color,0.5+w*0.12); ROUGHNESS=0.18; METALLIC=0.05; }
