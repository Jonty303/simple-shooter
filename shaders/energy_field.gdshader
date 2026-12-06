shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform vec4 tint : source_color;
uniform float half_angle;
uniform float opacity;
uniform float intensity;
uniform float arcs;
uniform float clock;
uniform bool active;
uniform bool overlay;
uniform bool decorative;

varying vec2 p;
void vertex() { p = vec2(VERTEX.x, 0.5 - VERTEX.z); }
void fragment() {
	float r = length(p);
	float angle = atan(p.x, max(0.0001, p.y));
	float edge = min(1.0-r, (half_angle-abs(angle))*max(r,0.01));
	float aa = max(fwidth(edge), 0.002);
	if (edge < -aa) { discard; }
	float boundary = 1.0-smoothstep(0.0, aa*1.6+0.006, abs(edge));
	float spark = 0.0;
	if (active && arcs > 0.0) {
		float step_id = floor(clock*16.0);
		float segment = r*9.0;
		float a = fract(sin(floor(segment)*61.3+step_id*11.7)*4375.1);
		float b = fract(sin((floor(segment)+1.0)*61.3+step_id*11.7)*4375.1);
		float bent = angle/max(half_angle,0.001)*0.5+0.5;
		float wire = abs(fract(bent*arcs + mix(a,b,fract(segment))*0.48)-0.5);
		spark = 1.0-smoothstep(0.005, 0.035+fwidth(wire), wire);
	}
	float warning = step(0.36,fract(angle*4.0+r*5.0));
	float outline = boundary * (active ? 1.0 : warning);
	float signal = decorative ? max(outline, spark) : 0.0;
	float fill = decorative && active ? opacity : 0.0;
	ALBEDO = tint.rgb * (0.52 + 0.48*signal) * intensity + vec3(0.28,0.13,0.035)*spark;
	ALPHA = max(fill,signal*(active ? 0.92 : 0.56));
	if (overlay && boundary > 0.2) { ALBEDO=vec3(0.12,1.0,0.77); ALPHA=boundary; }
	ALPHA *= smoothstep(-aa,aa,edge);
}
