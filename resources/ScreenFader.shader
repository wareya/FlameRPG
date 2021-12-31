shader_type canvas_item;
uniform float fadeamount;
uniform bool invert;


void vertex() {
// Output:0

}

void fragment() {
// Texture:2

// Output:0
    float sharpness = 10.0;
    COLOR.rgb = vec3(0.0, 0.0, 0.0);
    float out_a = dot(texture(TEXTURE, UV.xy).rgb, vec3(0.333333, 0.333333, 0.333333))-0.5;
    out_a *= invert?-1.0:1.0;
    out_a += fadeamount*(1.0+1.0/sharpness)-(1.0/sharpness/2.0);
    out_a = (out_a-0.5)*sharpness+0.5;
    COLOR.a = clamp(out_a, 0.0, 1.0);

}

void light() {
// Output:0

}
