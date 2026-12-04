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
	// كل المسافات بالمتر (المجسّم طوله ~١.٧٥ م). الإزاحة محدودة بسقف عشان ما يطلع شي ممطوط.
	float H = max(y1 - y0, 0.01);
	float h = (VERTEX.y - y0) / H;
	// طرف الثوب والمشلح: من الركبة لتحت، يزيد كل ما نزلنا، ويوقف قبل القدم
	float hem = smoothstep(0.32, 0.10, h) * smoothstep(0.045, 0.085, h);
	// ذيل الشماغ: خلف الرأس بس (من الأذن لين الكتف)، ما يلمس الوجه
	float back = smoothstep(0.02, 0.07, zc - VERTEX.z);
	float tail = smoothstep(0.76, 0.81, h) * smoothstep(0.93, 0.87, h) * back;
	float s = clamp(length(push), 0.0, 1.6);
	vec3 dir = s > 0.001 ? push / max(length(push), 0.001) : vec3(0.0);
	float ph = VERTEX.y * 9.0 + VERTEX.x * 6.0 + VERTEX.z * 5.0;
	float wob = 0.7 + 0.2 * sin(TIME * (2.2 + 2.5 * s) + ph) + 0.1 * sin(TIME * (4.5 + 3.0 * s) + ph * 1.9);
	vec3 off = dir * s * wob * (hem * 0.09 + tail * 0.07);
	vec3 sw = swing_hem * hem * 0.6 + swing_tail * tail * 0.5;
	if (length(sw) > 0.06) sw *= 0.06 / length(sw);
	off += sw;
	off.y = 0.0;
	VERTEX += off * flutter;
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
