shader_type canvas_item;

uniform vec4 ink : source_color = vec4(0.043137, 0.058824, 0.101961, 1.0);
uniform float coverage = 0.5;
uniform float keep_rgb = 0.0;

float bayer4(ivec2 p) {
	int x = p.x & 3;
	int y = p.y & 3;
	int i = y * 4 + x;
	float m[16] = float[16](
		0.0, 8.0, 2.0, 10.0,
		12.0, 4.0, 14.0, 6.0,
		3.0, 11.0, 1.0, 9.0,
		15.0, 7.0, 13.0, 5.0
	);
	return (m[i] + 0.5) / 16.0;
}

void fragment() {
	float gate = bayer4(ivec2(FRAGCOORD.xy));
	if (keep_rgb > 0.5) {
		vec4 tex = texture(TEXTURE, UV);
		if (tex.a < 0.5 || gate > coverage) {
			discard;
		}
		COLOR = vec4(tex.rgb, 1.0);
	} else if (gate > coverage) {
		discard;
	} else {
		COLOR = vec4(ink.rgb, 1.0);
	}
}
