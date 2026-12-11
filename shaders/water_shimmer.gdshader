shader_type canvas_item;
// Subtle water sparkle for the water TileMapLayer: a slow brightness pulse
// plus fine screen-space glint bands (reads like moving caustics without a
// backbuffer). Kept cheap for mobile - two sin() calls per fragment.
uniform float shimmer_strength : hint_range(0.0, 0.35) = 0.14;
uniform float shimmer_speed : hint_range(0.2, 4.0) = 0.9;
void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float pulse = 0.5 + 0.5 * sin(TIME * shimmer_speed);
	float bands = sin(FRAGCOORD.x * 0.12 + TIME * 0.8) * sin(FRAGCOORD.y * 0.10 - TIME * 0.6);
	float glint = clamp(pulse * 0.6 + bands * 0.4, -1.0, 1.0);
	vec3 col = tex.rgb + tex.rgb * glint * shimmer_strength;
	COLOR = vec4(col, tex.a);
}
