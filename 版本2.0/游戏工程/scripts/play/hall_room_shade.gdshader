shader_type canvas_item;
render_mode unshaded;

uniform vec2 room_min;
uniform vec2 room_max;
uniform vec2 doorway;
uniform bool faces_east;
uniform float projection_depth;
uniform sampler2D stone : filter_nearest, repeat_disable;
varying vec2 scene_position;

void vertex() {
	scene_position = VERTEX;
}

void fragment() {
	// All distances here are in projected pixels, including the falloff.
	vec2 scale = vec2(1.0, projection_depth);
	vec2 point = floor(scene_position * scale);
	vec2 from_min = point - room_min * scale;
	vec2 from_max = room_max * scale - point;
	vec2 outside = max(max(-from_min, -from_max), vec2(0.0));
	// The upper edge also covers projected wall faces. The east and south
	// edges feather into the jamb instead of exposing silhouettes.
	float behind_wall = (1.0 - smoothstep(0.0, 13.0, max(outside.x, -from_max.y)));

	float face_distance = faces_east ? from_max.x : from_max.y;
	vec2 from_door = abs(point - doorway * scale);
	float across = faces_east ? from_door.y : from_door.x;
	float door_light = 1.0 - smoothstep(0.0, 1.0, length(vec2(
		across / (faces_east ? 53.0 : 43.0),
		(faces_east ? from_door.x : from_door.y) / (faces_east ? 84.0 : 62.0)
	)));
	float wall_light = 1.0 - smoothstep(0.0, 47.0, abs(face_distance));
	float mortar = texture(stone, fract(point / vec2(245.0, 150.0))).r;
	float edge = clamp(wall_light * 0.24 + door_light * 0.76, 0.0, 1.0);
	vec3 ink = vec3(0.078, 0.090, 0.099);
	vec3 warm_stone = vec3(0.246, 0.213, 0.162);
	vec3 shade = mix(ink, warm_stone, edge) + (mortar - 0.47) * (0.026 + edge * 0.052);

	// Interior stays opaque at full coverage. Only the outer penumbra blends
	// over the visible masonry, so silhouettes never leak through a wall.
	COLOR = vec4(shade, COLOR.a * behind_wall);
}
