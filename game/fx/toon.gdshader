shader_type spatial;
// تظليل كرتوني بطابع مرسوم: إضاءة على درجات ناعمة + حافة باردة من ضوء القمر
render_mode diffuse_toon, specular_disabled, cull_disabled;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform float bands = 3.0;
uniform vec3 rim_color : source_color = vec3(0.7, 0.7, 0.75);
uniform float rim_amount = 0.2;
// الريح: متجه واحد (اتجاه × قوة) بإحداثيات المجسّم، فيه الريح ناقص سرعة المشي
uniform vec3 push = vec3(0.0);
uniform float y0 = 0.0;
uniform float y1 = 1.8;
uniform float zc = 0.0;
uniform float xc = 0.0;
void vertex() {
	float H = max(y1 - y0, 0.01);
	float h = (VERTEX.y - y0) / H;
	// طرف الثوب والبشت: يزيد كل ما نزلنا لتحت
	float hem = smoothstep(0.45, 0.10, h) * smoothstep(0.03, 0.09, h);
	// ذيل الشماغ: خلف الرقبة
	float tail = smoothstep(0.72, 0.82, h) * smoothstep(0.95, 0.88, h) * smoothstep(0.0, 0.05 * H, zc - VERTEX.z);
	// الأكمام: بعيد عن خط الوسط بمستوى الذراع
	float sleeve = smoothstep(0.55, 0.62, h) * smoothstep(0.80, 0.72, h) * smoothstep(0.10 * H, 0.18 * H, abs(VERTEX.x - xc));
	float m = hem * 0.16 + tail * 0.22 + sleeve * 0.05;
	float s = length(push);
	float wob = 0.7 + 0.3 * sin(TIME * (6.0 + 6.0 * s) + VERTEX.y * 16.0 / H + VERTEX.x * 11.0 / H);
	VERTEX += push * H * m * wob;
	VERTEX.y += s * H * m * 0.25;   // القماش يرتفع شوي لما ينشد
}
void fragment() {
	vec3 c = texture(albedo_tex, UV).rgb * tint.rgb;
	// خفض التشبع شوي ليتطابق مع الخلفية المرسومة
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	ALBEDO = mix(vec3(l), c, 0.7);
	// الوجوه الخلفية (داخل الثوب أو مضلعات ممطوطة عند الركبة) تنرسم داكنة بدل ما تطلع بيضاء
	if (!FRONT_FACING) { ALBEDO *= 0.08; }
	ROUGHNESS = 1.0;
}
void light() {
	float nl = dot(NORMAL, LIGHT);
	float d = clamp(nl * 0.5 + 0.5, 0.0, 1.0);
	float stepped = floor(d * bands + 0.5) / bands;
	stepped = mix(d, stepped, 1.0);
	float lit = smoothstep(0.05, 0.85, stepped);
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * ATTENUATION * lit / PI * 3.0;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * clamp(nl, 0.0, 1.0);
	DIFFUSE_LIGHT += rim_color * rim * rim_amount * LIGHT_COLOR * ATTENUATION;
}
