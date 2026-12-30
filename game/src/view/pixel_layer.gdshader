shader_type canvas_item;
// The layer comes from a transparent viewport: its colours are already multiplied by alpha.
render_mode unshaded, blend_premul_alpha;

void fragment() {
	vec2 size = vec2(textureSize(TEXTURE, 0));
	vec2 point = UV * size;
	vec2 seam = floor(point + 0.5);
	// One pixel of the screen wide, whatever the scale: at whole scales it is never seen.
	vec2 from_seam = clamp((point - seam) / max(fwidth(point), vec2(0.0001)), -0.5, 0.5);
	COLOR = texture(TEXTURE, (seam + from_seam) / size);
}
