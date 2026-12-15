shader_type canvas_item;

// Filtro de posprocesado estilo PS1: cuantización de color, dither, viñeta y grano.
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float levels = 28.0;
uniform float dither_amount = 0.035;
uniform float vignette = 0.55;
uniform float grain = 0.045;
uniform float quantize = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	vec2 px = floor(FRAGCOORD.xy);
	float b = mod(px.x + 2.0 * px.y, 4.0) / 4.0 - 0.5;
	c += b * dither_amount * quantize;
	vec3 q = floor(c * levels + 0.5) / levels;
	c = mix(c, q, quantize);
	vec2 uv = SCREEN_UV - vec2(0.5);
	float v = smoothstep(0.85, 0.25, length(uv * vec2(1.15, 1.0)));
	c *= mix(1.0, v, vignette);
	float g = hash(px + floor(TIME * 24.0) * 17.0) - 0.5;
	c += g * grain;
	COLOR = vec4(c, 1.0);
}
