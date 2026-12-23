// Brizna de pasto: se mece con el viento y se encoge a lo lejos para no aparecer de golpe.
shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform vec3 root_color : source_color = vec3(0.16, 0.2, 0.08);
uniform vec3 tip_color : source_color = vec3(0.42, 0.5, 0.2);
uniform vec3 dry_color : source_color = vec3(0.56, 0.5, 0.26);
uniform float wind_strength = 0.12;
uniform float fade_start = 26.0;
uniform float fade_end = 42.0;

varying float height;
varying float dryness;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	height = UV.y;   // 0 en la raíz, 1 en la punta
	dryness = 0.5 + 0.25 * sin(root.x * 0.35 + root.z * 0.2) + 0.25 * sin(root.z * 0.5 - root.x * 0.15);
	VERTEX.y *= 1.0 - smoothstep(fade_start, fade_end, distance(root, CAMERA_POSITION_WORLD));
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float gust = sin(TIME * 1.6 + root.x * 0.5 + root.z * 0.3) + 0.4 * sin(TIME * 4.1 + root.x * 1.7);
	world.xz += vec2(0.8, 0.5) * gust * wind_strength * height * height;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
	// Luz como la del suelo: evita que cada brizna se vea como una placa
	NORMAL = normalize(inverse(mat3(MODEL_MATRIX)) * vec3(0.0, 1.0, 0.0));
}

void fragment() {
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALBEDO = mix(root_color, mix(tip_color, dry_color, dryness * 0.6), height);
	ROUGHNESS = 1.0;
	BACKLIGHT = tip_color * height * 0.5;   // el sol bajo atraviesa la punta
}
