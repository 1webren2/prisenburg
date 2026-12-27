shader_type canvas_item;
uniform bool gray=false;
void fragment(){
	vec4 c=texture(TEXTURE,UV);
	// Image generator leaves faint alpha values in its transparent matte.
	// Keep source bytes untouched; use a deterministic pixel cutout in engine.
	c.a=step(0.5,c.a);
	if(gray){float v=dot(c.rgb,vec3(0.2126,0.7152,0.0722));c.rgb=vec3(v);}
	COLOR=c;
}
