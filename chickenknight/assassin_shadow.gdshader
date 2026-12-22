shader_type canvas_item;
uniform bool phantom = false;
uniform float shade = 0.0;
uniform float scatter = 0.0;
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,0.0,1.0)).xy;
}

void fragment() {
	vec2 cell = floor(world / vec2(4.,5.));
	float noise = fract(sin(dot(cell,vec2(13.71,78.23))) * 4347.83);
	bool eye = COLOR.g > COLOR.r * 1.25 && COLOR.g > COLOR.b && COLOR.g > 0.64;
	if (!eye && scatter > noise) discard;
	if (phantom && !eye && length(COLOR.rgb)>0.001) {
		float light = smoothstep(0.05,0.88,dot(COLOR.rgb,vec3(0.25,0.6,0.15)));
		COLOR.rgb = mix(vec3(0.008,0.095,0.092),vec3(0.29,1.0,0.67),pow(light,0.68));
		COLOR.rgb *= 1.0 - 0.44*shade;
		COLOR.a *= 0.87;
	} else if (!eye) {
		vec3 ink = vec3(0.038,0.025,0.09) + COLOR.rgb * vec3(0.04,0.12,0.16);
		COLOR.rgb = mix(COLOR.rgb,ink,shade);
	} else {
		COLOR.a *= 1.0 - smoothstep(0.68,1.0,scatter);
	}
}
