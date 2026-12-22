shader_type canvas_item;
render_mode unshaded;

uniform vec2 attack_origin;
uniform vec2 axis;
uniform float reach;
uniform float half_angle;
uniform float lane_radius;
uniform float urgency;
uniform bool red_only = false;
uniform float wave;
uniform bool sweep_triggers;
uniform bool bow_trigger;
uniform bool spin_trigger;
uniform bool spin_wait;
uniform float edge_tolerance;
uniform vec4 rear_zone;
varying vec2 floor_point;

void vertex() {
	floor_point = VERTEX;
}

void fragment() {
	vec2 offset = (floor_point - attack_origin) * vec2(1.0, 2.0);
	vec2 p = vec2(dot(offset, axis), dot(offset, vec2(-axis.y, axis.x)));
	float r = length(p);
	bool danger = r <= reach;
	if (lane_radius > 0.0) {
		danger = p.x >= 0.0 && p.x <= reach && abs(p.y) <= lane_radius;
	} else if (half_angle < PI - 0.001) {
		danger = danger && abs(p.y) * cos(half_angle) <= p.x * sin(half_angle);
	}
	// Match the owl's local rear rectangle and both finite sweep edges.
	bool follow_up = (bow_trigger && danger) || (spin_trigger && r <= reach);
	if (spin_wait && !red_only) {
		danger = false;
	}
	if (sweep_triggers) {
		bool rear = all(greaterThanEqual(p, rear_zone.xy)) && all(lessThan(p, rear_zone.zw));
		vec2 mirrored = vec2(p.x, abs(p.y));
		vec2 ray = vec2(cos(half_angle), sin(half_angle));
		vec2 nearest = ray * clamp(dot(mirrored, ray), 0.0, reach);
		bool rim = mirrored.y * ray.x <= mirrored.x * ray.y && abs(r - reach) <= edge_tolerance;
		bool edge = r >= edge_tolerance && (rim || distance(mirrored, nearest) <= edge_tolerance);
		follow_up = rear || edge;
	}
	float front = wave * (reach + 18.0);
	float pulse = 1.0 - smoothstep(0.0, 22.0, abs(r - front));
	float beat = 0.5 + 0.5 * sin(TIME * 9.0);
	float opacity = 0.40 + 0.12 * urgency + 0.22 * pulse + 0.22 * beat;
	COLOR = danger ? vec4(1.0, 0.035, 0.065, opacity) : vec4(0.12, 0.96, 0.38, 0.13 + 0.14 * beat);
	// Keep the red pulse visible between yellow stripes in overlapping zones.
	if (follow_up && (!danger || mod(floor_point.x + floor_point.y, 10.0) < 6.0)) {
		COLOR = vec4(1.0, 0.87, 0.04, 0.78);
	}
	if (red_only) {
		float glow = 0.10 + 0.54 * urgency + 0.14 * beat + 0.12 * pulse;
		COLOR = vec4(1.0, 0.035, 0.065, danger ? glow : 0.0);
	}
}
