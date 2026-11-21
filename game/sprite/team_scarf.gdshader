shader_type canvas_item;
// Şalın turkuaz pikselleri takım rengine çevrilir; parlaklık (V) korunur. flash: beyaza karışım.

uniform vec4 team_color : source_color = vec4(0.16, 0.41, 0.91, 1.0);
uniform vec4 flash_color : source_color = vec4(1.0, 0.96, 0.88, 1.0);
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float hue_min = 0.417;  // 150° (Toprakçı göğüs taşı yeşilimsi turkuaz: 156–172°)
uniform float hue_max = 0.542;  // 195°
uniform float min_sat = 0.35;
// Kılıç izi taraması (reveal_len > 0 iken): iz, köke uzaklığa (reveal_x0..+reveal_len px) göre açılır;
// baş (reveal_head) keskin, arkasında reveal_width kadar kuyruk tek yönde sönümlenir.
uniform float reveal_len = 0.0;
uniform float reveal_x0 = 0.0;
uniform float reveal_head = 1.0;
uniform float reveal_tail_end = 0.0;
uniform float reveal_width = 0.4;
uniform float reveal_alpha = 1.0;

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv2rgb(vec3 c) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec3 hsv = rgb2hsv(tex.rgb);
	float edge = 0.012;
	float m = smoothstep(hue_min - edge, hue_min + edge, hsv.x) * (1.0 - smoothstep(hue_max - edge, hue_max + edge, hsv.x));
	m *= smoothstep(min_sat - 0.05, min_sat + 0.05, hsv.y);
	vec3 t = rgb2hsv(team_color.rgb);
	// takım tonu; doygunluk hem takım hem piksel doygunluğundan (gölge kıvrımları korunur), V pikselin kendisi
	vec3 recolored = hsv2rgb(vec3(t.x, clamp(t.y * (0.6 + 0.4 * hsv.y), 0.0, 1.0), hsv.z));
	vec3 rgb = mix(tex.rgb, recolored, m);
	rgb = mix(rgb, flash_color.rgb, flash);
	float a = tex.a;
	if (reveal_len > 0.0) {
		float x = (UV.x / TEXTURE_PIXEL_SIZE.x - reveal_x0) / reveal_len;
		a *= step(x, reveal_head) * clamp((x - reveal_tail_end) / reveal_width, 0.0, 1.0) * reveal_alpha;
	}
	COLOR = vec4(rgb, a);
}
