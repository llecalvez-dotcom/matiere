shader_type canvas_item;
// Cliché de sonde ou de télescope : couleurs intactes. Seul le bord de l'image se fond dans
// le noir du ciel, pour qu'on ne voie pas où le cliché s'arrête.
uniform vec4 region = vec4(0.,0.,1.,1.); // Partie montrée (x, y, largeur, hauteur).
uniform float feather = 0.;
void fragment(){
	vec4 c=texture(TEXTURE,UV);
	c.rgb*=smoothstep(.012,.05,max(c.r,c.g));
	float x=(UV.x-region.x)/region.z;
	if(feather>0.) c.rgb*=smoothstep(0.,feather,min(x,1.-x));
	COLOR=c;
}
