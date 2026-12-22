shader_type canvas_item;
uniform float fury : hint_range(0.0, 1.0) = 0.0;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 pixel = texture(TEXTURE, UV);
	ivec3 key = ivec3(round(pixel.rgb * 255.0));
	vec3 metal = pixel.rgb;
	// Retain the silver edge lights and the gold beak at maximum fury.
	if (key == ivec3(32,32,46)) metal = vec3(7,6,12)/255.0;
	else if (key == ivec3(52,53,69)) metal = vec3(13,13,22)/255.0;
	else if (key == ivec3(81,85,103)) metal = vec3(24,24,36)/255.0;
	else if (key == ivec3(121,127,144)) metal = vec3(59,59,75)/255.0;
	else if (key == ivec3(196,202,213)) metal = vec3(162,166,190)/255.0;
	else if (key == ivec3(99,31,53)) metal = vec3(148,3,26)/255.0;
	else if (key == ivec3(175,49,70)) metal = vec3(246,8,28)/255.0;
	else if (key == ivec3(239,98,98)) metal = vec3(255,59,43)/255.0;
	COLOR = vec4(mix(pixel.rgb, metal, fury), pixel.a) * tint;
}
