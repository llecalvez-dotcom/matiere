shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// La scène rapprochée est déjà multipliée par son opacité : les halos s'ajoutent
// au ciel sans laisser de liseré sombre.
uniform float fade = 1.;
void fragment(){ COLOR=texture(TEXTURE,UV)*fade; }
