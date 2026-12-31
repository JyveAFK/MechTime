shader_type spatial;
// A crack in glass: lines that run out from where it was hit, and a few across them.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

instance uniform float fltAmount : hint_range(0.0, 1.0) = 1.0; // How far it has spread.
instance uniform float fltSeed = 0.0;
uniform vec4 colLine : source_color = vec4(0.8, 0.86, 0.9, 0.55);

const float FLT_LINES = 13.0;

float hash(float fltAt) {
	return fract(sin(fltAt * 91.345 + fltSeed * 17.13) * 4375.85);
}

void fragment() {
	vec2 vc2At = UV * 2.0 - 1.0;
	float fltFar = length(vc2At);
	float fltSoft = fwidth(fltFar);
	float fltTurn = (atan(vc2At.y, vc2At.x) / TAU + 0.5) * FLT_LINES;
	float fltSeen = 0.0;
	for (float fltNear = -1.0; fltNear <= 1.0; fltNear += 1.0) {
		float fltLine = mod(floor(fltTurn) + fltNear, FLT_LINES);
		// Each line has its own way, wobble and length.
		float fltBend = (abs(fract(fltFar * (3.0 + 3.0 * hash(fltLine + 40.0)) + hash(fltLine)) - 0.5) - 0.25) * 0.5 * fltFar;
		float fltWay = floor(fltTurn) + fltNear + 0.2 + 0.6 * hash(fltLine + 20.0) + fltBend;
		float fltAway = abs(fltTurn - fltWay) / FLT_LINES * TAU * fltFar;
		float fltLong = (0.35 + 0.65 * hash(fltLine + 60.0)) * fltAmount;
		float fltWide = 0.006 * (1.0 - fltFar / max(fltLong, 0.01));
		fltSeen = max(fltSeen, (1.0 - smoothstep(fltWide, fltWide + fltSoft, fltAway)) * step(fltFar, fltLong));
	}
	// Pieces of rings between the lines.
	float fltPiece = floor(fltTurn);
	for (float fltRing = 1.0; fltRing <= 3.0; fltRing += 1.0) {
		float fltAt = (0.1 * fltRing + 0.08 * hash(fltPiece + fltRing * 31.0)) * (0.5 + 0.5 * fltAmount) * (1.0 + 0.15 * (fract(fltTurn) - 0.5));
		float fltThere = step(0.35, hash(fltPiece + fltRing * 77.0)) * step(fltAt, fltAmount * 0.6);
		fltSeen = max(fltSeen, (1.0 - smoothstep(0.004, 0.004 + fltSoft, abs(fltFar - fltAt))) * fltThere * 0.8);
	}
	fltSeen = max(fltSeen, (1.0 - smoothstep(0.02, 0.07, fltFar)) * 0.8);
	ALBEDO = colLine.rgb;
	ALPHA = fltSeen * colLine.a * step(0.001, fltAmount);
}
