shader_type canvas_item;
// Sagoma piena di un solo colore: serve a disegnare il contorno dei personaggi.
uniform vec4 col : source_color = vec4(1.0);

void fragment() {
	float a = texture(TEXTURE, UV).a * COLOR.a;
	COLOR = vec4(col.rgb, smoothstep(0.25, 0.6, a) * col.a);
}
