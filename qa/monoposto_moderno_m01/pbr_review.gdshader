shader_type spatial;
render_mode cull_back;

uniform sampler2D baked_albedo : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D baked_normal : filter_linear_mipmap_anisotropic;
uniform sampler2D baked_orm : filter_linear_mipmap_anisotropic;
uniform sampler2D baked_emissive : source_color, filter_linear_mipmap_anisotropic;

void fragment() {
	ALBEDO = texture(baked_albedo, UV2).rgb;
	vec3 orm = texture(baked_orm, UV2).rgb;
	AO = orm.r;
	ROUGHNESS = orm.g;
	METALLIC = orm.b;
	EMISSION = texture(baked_emissive, UV2).rgb;

	// UV2 is independent of the vertex tangent basis authored for UV0.
	vec3 vertex_dx = dFdx(VERTEX);
	vec3 vertex_dy = dFdy(VERTEX);
	vec2 uv_dx = dFdx(UV2);
	vec2 uv_dy = dFdy(UV2);
	float determinant = uv_dx.x * uv_dy.y - uv_dx.y * uv_dy.x;
	if (abs(determinant) > 1e-12) {
		vec3 n = normalize(NORMAL);
		vec3 dpdu = (vertex_dx * uv_dy.y - vertex_dy * uv_dx.y) * sign(determinant);
		vec3 dpdv = (vertex_dy * uv_dx.x - vertex_dx * uv_dy.x) * sign(determinant);
		vec3 t = normalize(dpdu - n * dot(n, dpdu));
		vec3 b = cross(n, t);
		b *= -sign(dot(b, dpdv)); // Blender's bake uses the original bottom-up V axis.
		vec3 detail = texture(baked_normal, UV2).xyz * 2.0 - 1.0;
		NORMAL = normalize(t * detail.x + b * detail.y + n * detail.z);
	}
}
