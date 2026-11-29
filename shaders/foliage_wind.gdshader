shader_type spatial;
render_mode cull_disabled;
uniform vec3 leaf_color : source_color = vec3(0.25,0.42,0.22);
uniform float wind_strength=0.16; uniform float wind_speed=1.3; uniform float wind_frequency=1.8;
void vertex(){ VERTEX.x+=sin(TIME*wind_speed+VERTEX.x*wind_frequency+VERTEX.z)*wind_strength*UV.y; }
void fragment(){ ALBEDO=leaf_color; ROUGHNESS=0.84; }
