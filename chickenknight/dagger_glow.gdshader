shader_type canvas_item;
render_mode unshaded, blend_add;

uniform vec3 rim_color = vec3(1.0, 0.65, 0.19);

void fragment() {
	vec2 edge = min(UV, 1.0 - UV) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	vec2 light = exp(-edge * 16.0);
	float rim = light.x + light.y - light.x * light.y;
	COLOR = vec4(rim_color, COLOR.a * rim);
}
