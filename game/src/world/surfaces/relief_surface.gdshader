// Superficie del mapa con relieve aparente (parallax): las juntas entre piedras se hunden
// según el ángulo de la cámara. Proyecta la textura en metros del mundo, así que no necesita
// UV, pero está pensada para caras alineadas con los ejes (suelos, muros, techos planos).
shader_type spatial;

uniform sampler2D albedo_texture : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_texture : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D roughness_texture : hint_default_white, repeat_enable, filter_linear_mipmap;
uniform sampler2D height_texture : hint_default_white, repeat_enable, filter_linear_mipmap;
uniform vec3 tint = vec3(1.0);
uniform float repeats_per_meter = 0.33;
uniform float depth = 0.05;               // hundimiento máximo, en metros
uniform float normal_strength = 1.0;
uniform float cavity_shadow : hint_range(0.0, 1.0) = 0.6;   // oscurece las juntas
uniform float fade_start = 14.0;          // el parallax se apaga entre estas distancias
uniform float fade_end = 24.0;

varying vec3 world_position;
varying vec3 world_normal;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	// Ejes de la textura (u, v) sobre la cara, según hacia dónde mira
	vec3 facing = abs(world_normal);
	vec3 axis_u = vec3(1.0, 0.0, 0.0);
	vec3 axis_v = vec3(0.0, -1.0, 0.0);
	vec3 face = vec3(0.0, 0.0, sign(world_normal.z));
	if (facing.y > facing.x && facing.y > facing.z) {
		axis_v = vec3(0.0, 0.0, 1.0);
		face = vec3(0.0, sign(world_normal.y), 0.0);
	} else if (facing.x > facing.z) {
		axis_u = vec3(0.0, 0.0, 1.0);
		face = vec3(sign(world_normal.x), 0.0, 0.0);
	}
	vec2 uv = vec2(dot(world_position, axis_u), dot(world_position, axis_v)) * repeats_per_meter;
	vec2 ddx = dFdx(uv);
	vec2 ddy = dFdy(uv);

	// Avanza por el rayo de la cámara hasta tocar el relieve
	vec3 to_eye = CAMERA_POSITION_WORLD - world_position;
	float fade = 1.0 - smoothstep(fade_start, fade_end, length(to_eye));
	to_eye = normalize(to_eye);
	if (fade > 0.0 && depth > 0.0) {
		float slope = max(dot(to_eye, face), 0.2);
		vec2 total = -vec2(dot(to_eye, axis_u), dot(to_eye, axis_v)) / slope * depth * fade * repeats_per_meter;
		float steps = mix(28.0, 10.0, slope);
		float layer = 1.0 / steps;
		float ray = 0.0;
		float surface = 1.0 - textureGrad(height_texture, uv, ddx, ddy).r;
		float previous_gap = surface;
		for (int i = 0; i < 28 && ray < surface; i++) {
			previous_gap = surface - ray;
			ray += layer;
			surface = 1.0 - textureGrad(height_texture, uv + total * ray, ddx, ddy).r;
		}
		float gap = ray - surface;
		ray -= layer * gap / max(gap + previous_gap, 0.0001);
		uv += total * clamp(ray, 0.0, 1.0);
	}

	float height = textureGrad(height_texture, uv, ddx, ddy).r;
	ALBEDO = textureGrad(albedo_texture, uv, ddx, ddy).rgb * tint
			* mix(1.0, smoothstep(0.0, 0.6, height), cavity_shadow);
	ROUGHNESS = textureGrad(roughness_texture, uv, ddx, ddy).r;
	SPECULAR = 0.25;
	vec3 bump = textureGrad(normal_texture, uv, ddx, ddy).rgb;
	bump.xy = (bump.xy * 2.0 - 1.0) * normal_strength;
	bump.z = sqrt(max(1.0 - dot(bump.xy, bump.xy), 0.05));
	NORMAL = normalize((VIEW_MATRIX * vec4(axis_u * bump.x - axis_v * bump.y + face * bump.z, 0.0)).xyz);
}
