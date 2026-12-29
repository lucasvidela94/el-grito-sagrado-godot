shader_type canvas_item;

uniform sampler2D mask_texture : filter_linear, repeat_disable;
uniform vec4 team_color : source_color = vec4(0.2902, 0.6392, 0.8745, 1.0);

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float m = texture(mask_texture, UV).r;
	float lum = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	vec3 tinted = min(vec3(1.0), lum * team_color.rgb * 1.38);
	c.rgb = mix(c.rgb, tinted, m);
	COLOR = c * COLOR;
}
