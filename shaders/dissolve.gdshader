shader_type canvas_item;
uniform float dissolve_amount : hint_range(0.0, 1.0) = 0.0;
float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float n = hash(floor(UV * 96.0));
	float edge = smoothstep(dissolve_amount - 0.08, dissolve_amount, n);
	COLOR = vec4(mix(tex.rgb, vec3(0.95, 0.85, 0.4), (1.0 - edge) * 0.7), tex.a * edge);
}
