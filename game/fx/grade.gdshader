shader_type canvas_item;
// تدرج لوني فوق الصورة كاملة بعد التركيب: تشبع أقل، تباين، حبيبات فيلم، وتعتيم الأطراف
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float grain = 0.06;
uniform float vignette = 0.55;
float h(vec2 p){ return fract(sin(dot(p, vec2(12.9898,78.233))) * 43758.5453); }
void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	float l = dot(c, vec3(0.299,0.587,0.114));
	c = mix(vec3(l), c, 0.62);
	// أسود عميق وصلب مثل الرواية المصورة
	c = smoothstep(vec3(0.02), vec3(0.92), c);
	c = pow(c, vec3(1.0));
	// ظلال زرقاء باردة وإضاءات دافئة
	c += vec3(-0.01, 0.0, 0.02) * (1.0 - l);
	c *= vec3(1.0, 0.98, 0.95);
	float g = h(SCREEN_UV * 1000.0 + fract(TIME * 7.13) * 100.0) - 0.5;
	c += g * grain;
	vec2 v = SCREEN_UV - 0.5;
	c *= 1.0 - dot(v, v) * vignette * 2.0;
	COLOR = vec4(max(c, 0.0), 1.0);
}
