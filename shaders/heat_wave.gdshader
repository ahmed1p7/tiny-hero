shader_type canvas_item;
// Desert heat haze: very subtle warm bands drifting over the ground layer.
// Screen-space only - no backbuffer, mobile-safe.
uniform float heat_strength : hint_range(0.0, 0.30) = 0.08;
void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float wave = sin(FRAGCOORD.x * 0.045 + FRAGCOORD.y * 0.012 + TIME * 1.1);
	float wave2 = sin(FRAGCOORD.y * 0.06 - TIME * 0.7);
	float h = clamp(wave * 0.6 + wave2 * 0.4, -1.0, 1.0);
	vec3 col = tex.rgb + vec3(h * 0.045, h * 0.02, -h * 0.01) * (heat_strength * 8.0);
	COLOR = vec4(col, tex.a);
}
