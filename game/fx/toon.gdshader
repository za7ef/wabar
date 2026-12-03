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
// حركة ثانوية من النوابض في السكربت (بالمتر، بإحداثيات المجسّم)
uniform vec3 swing_hem = vec3(0.0);
uniform vec3 swing_tail = vec3(0.0);
uniform float flutter = 1.0;   // ٠ للجسم (القماش له عظام)، أقل من ١ للقطع لتموّج خفيف فوق العظام
void vertex() {
	float H = max(y1 - y0, 0.01);
	float h = (VERTEX.y - y0) / H;
	// طرف الثوب والبشت: يزيد كل ما نزلنا لتحت
	// طرف الثوب والمشلح: من تحت الخصر، يزيد كل ما نزلنا لتحت
	float hem = smoothstep(0.62, 0.08, h) * smoothstep(0.02, 0.07, h);
	// ذيل الشماغ: من مستوى الأذن لين الكتف، خلف الرأس وعلى الجنبين
	float tail = smoothstep(0.70, 0.80, h) * smoothstep(0.97, 0.88, h) * smoothstep(-0.02 * H, 0.06 * H, zc - VERTEX.z + abs(VERTEX.x - xc) * 0.6);
	// الأكمام وأطراف المشلح عند الذراع
	float sleeve = smoothstep(0.50, 0.60, h) * smoothstep(0.82, 0.72, h) * smoothstep(0.10 * H, 0.18 * H, abs(VERTEX.x - xc));
	float m = (hem * 0.55 + tail * 0.75 + sleeve * 0.15) * flutter;
	float s = length(push);
	// رفرفة: موجتين تمشي على القماش، أسرع وأقوى مع الريح
	float ph = VERTEX.y * 16.0 / H + VERTEX.x * 11.0 / H + VERTEX.z * 9.0 / H;
	float wob = 0.55 + 0.3 * sin(TIME * (5.0 + 8.0 * s) + ph) + 0.25 * sin(TIME * (12.0 + 10.0 * s) + ph * 2.3);
	VERTEX += push * H * m * wob;
	VERTEX.y += s * H * (hem * 0.18 + tail * 0.45) * wob * flutter;   // القماش يرتفع لما ينشد، والشماغ يطير لفوق
	VERTEX += (swing_hem * hem * 2.6 + swing_tail * tail * 3.0) * (H / 1.75) * flutter;
}
void fragment() {
	vec4 tx = texture(albedo_tex, UV);
	if (tx.a < 0.5) discard;   // الأطراف المنسّلة
	vec3 c = tx.rgb * tint.rgb;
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
