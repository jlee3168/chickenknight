shader_type canvas_item;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 pixel = texture(TEXTURE, UV);
	ivec3 key = ivec3(round(pixel.rgb * 255.0));
	if (key == ivec3(126, 167, 242)) {
		pixel.rgb = vec3(255, 237, 145) / 255.0;
	} else if (key == ivec3(108, 143, 207)) {
		pixel.rgb = vec3(255, 203, 88) / 255.0;
	} else if (key == ivec3(27, 32, 66)) {
		pixel.rgb = vec3(204, 135, 47) / 255.0;
	} else if (key == ivec3(50, 59, 123)) {
		pixel.rgb = vec3(226, 116, 37) / 255.0;
	} else if (key == ivec3(105, 106, 106)) {
		// Gold visor trim and rivets.
		pixel.rgb = vec3(255, 211, 111) / 255.0;
	} else if (key == ivec3(89, 86, 82)) {
		// Catch light along the upper edge of the silver helm.
		float above = texture(TEXTURE, UV - vec2(0.0, TEXTURE_PIXEL_SIZE.y)).a;
		pixel.rgb = mix(vec3(219, 231, 245), vec3(86, 97, 121), above) / 255.0;
	}
	COLOR = pixel * tint;
}
