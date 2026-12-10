shader_type canvas_item;
uniform float sway_strength : hint_range(0.0, 4.0) = 1.2;
uniform float sway_speed : hint_range(0.2, 4.0) = 1.6;
void vertex() {
	float phase = (MODEL_MATRIX[3].x + MODEL_MATRIX[3].y) * 0.07;
	float f = (1.0 - UV.y);
	VERTEX.x += sin(TIME * sway_speed + phase) * sway_strength * f;
}
void fragment() {
	COLOR = texture(TEXTURE, UV);
}
