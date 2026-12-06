shader_type spatial;

varying vec3 world_position;

void vertex() {
 world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
 vec2 p = world_position.xz;
 float folds = sin(p.x * 1.4 + sin(p.y * 0.65 + TIME * 0.6) * 2.0)
             + sin(p.y * 1.2 - TIME * 0.75 + sin(p.x * 0.55) * 2.1);
 float veins = 1.0 - smoothstep(0.03, 0.43, abs(folds));
 ALBEDO = mix(vec3(0.12, 0.018, 0.014), vec3(1.0, 0.35, 0.02), veins);
 EMISSION = ALBEDO * (0.2 + 1.1 * veins);
 ROUGHNESS = 0.96;
}
