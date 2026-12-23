// Filtro Kuwahara: reemplaza el detalle fino por manchas planas de color, como pinceladas.
// Lo usa texture_painter.gd para generar las texturas *_painted.jpg.
shader_type canvas_item;

uniform sampler2D source : filter_nearest, repeat_enable;
uniform int radius = 5;
uniform float contrast = 1.0;     // < 1 acerca los tonos entre sí
uniform float saturation = 1.0;

void fragment() {
	vec2 texel = 1.0 / vec2(textureSize(source, 0));
	vec3 best = vec3(0.0);
	float lowest = 1e9;
	// De los 4 cuadrantes alrededor del píxel, se queda con el promedio del más uniforme
	for (int q = 0; q < 4; q++) {
		vec2 side = vec2((q & 1) == 0 ? -1.0 : 1.0, (q & 2) == 0 ? -1.0 : 1.0);
		vec3 sum = vec3(0.0);
		vec3 squares = vec3(0.0);
		for (int x = 0; x <= radius; x++) {
			for (int y = 0; y <= radius; y++) {
				vec3 c = textureLod(source, UV + vec2(float(x), float(y)) * side * texel, 0.0).rgb;
				sum += c;
				squares += c * c;
			}
		}
		float count = float((radius + 1) * (radius + 1));
		vec3 mean = sum / count;
		vec3 variance = abs(squares / count - mean * mean);
		float total = variance.r + variance.g + variance.b;
		if (total < lowest) {
			lowest = total;
			best = mean;
		}
	}
	vec3 average = textureLod(source, vec2(0.5), 20.0).rgb;
	best = mix(average, best, contrast);
	float grey = dot(best, vec3(0.299, 0.587, 0.114));
	COLOR = vec4(mix(vec3(grey), best, saturation), 1.0);
}
