shader_type canvas_item;
uniform vec4 tint_color : source_color = vec4(0.06, 0.03, 0.12, 0.55);
void fragment() {
	float d = distance(SCREEN_UV, vec2(0.5, 0.55));
	float v = smoothstep(0.38, 0.78, d);
	vec4 c = vec4(tint_color.rgb, tint_color.a * v);
	COLOR = c;
}
