shader_type spatial;
// A ring or a dot with a dark edge, over everything else.
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 colLine : source_color = vec4(1.0);
uniform float fltInner = 0.72; // 0 = a dot.
uniform float fltOuter = 0.84;
uniform float fltEdge = 0.07;
uniform bool bolMarks = false;

void fragment() {
	vec2 vc2At = UV * 2.0 - 1.0;
	float fltFar = length(vc2At);
	float fltAway = max(fltInner - fltFar, fltFar - fltOuter); // How far outside the line.
	if (bolMarks) {
		vec2 vc2Turned = abs(vec2(vc2At.x + vc2At.y, vc2At.x - vc2At.y)) * 0.7071;
		float fltMark = max(min(vc2Turned.x, vc2Turned.y) - 0.06, max(0.45 - fltFar, fltFar - fltOuter));
		fltAway = min(fltAway, fltMark);
	}
	float fltSoft = fwidth(fltFar);
	float fltLine = 1.0 - smoothstep(0.0, fltSoft, fltAway);
	float fltDark = 1.0 - smoothstep(fltEdge, fltEdge + fltSoft, fltAway);
	ALBEDO = colLine.rgb * fltLine;
	ALPHA = max(fltLine, fltDark * 0.55) * colLine.a;
}
