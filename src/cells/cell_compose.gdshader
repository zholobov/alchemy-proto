shader_type canvas_item;
render_mode unshaded;

// One flat colour per cell, chosen in spec 11.1 order:
// body, then powder, then liquid, then gas tint, else background.

// Gas quantity that maps to a full alpha byte; must equal CellRenderer.GAS_QUANTITY_SCALE.
const float GAS_QUANTITY_SCALE = 2.0;
// Heat overlay ramp: ambient temperature, and the span above it to full red.
const float HEAT_T0 = 20.0;
const float HEAT_SPAN = 200.0;

uniform sampler2D cell_tex : filter_nearest, repeat_disable;    // R solid id, G flags, B gas id, A gas quantity
uniform sampler2D liquid_tex : filter_nearest, repeat_disable;  // R dominant id, G fill, B gas or sediment id, A particles (LiquidLayer)
uniform sampler2D body_tex : filter_nearest, repeat_disable;    // R substance id (plan 3)
uniform sampler2D palette_tex : filter_nearest, repeat_disable; // 256 x 2: full tone, partial tone
uniform sampler2D temp_tex : filter_nearest, repeat_disable;    // R temperature
uniform vec2 grid_size = vec2(96.0, 72.0);
uniform bool heat_overlay = false;
uniform vec4 background : source_color = vec4(0.08, 0.08, 0.10, 1.0);

vec4 palette(int id, int tone) {
	return texelFetch(palette_tex, ivec2(id, tone), 0);
}

void fragment() {
	ivec2 cell = ivec2(floor(UV * grid_size));
	vec4 c = texelFetch(cell_tex, cell, 0);
	vec4 l = texelFetch(liquid_tex, cell, 0);
	int body_id = int(texelFetch(body_tex, cell, 0).r * 255.0 + 0.5);
	int solid_id = int(c.r * 255.0 + 0.5);
	int flags = int(c.g * 255.0 + 0.5);
	int gas_id = int(c.b * 255.0 + 0.5);
	int liquid_id = int(l.r * 255.0 + 0.5);
	vec4 col = background;
	if (body_id > 0) {
		col = palette(body_id, 0);
	} else if (solid_id > 0) {
		col = palette(solid_id, (flags & 1) != 0 ? 1 : 0);
	} else if (liquid_id > 0) {
		col = palette(liquid_id, l.g < 0.75 ? 1 : 0);
	} else if (gas_id > 0) {
		col = mix(background, palette(gas_id, 0), clamp(c.a * GAS_QUANTITY_SCALE, 0.0, 1.0));
	}
	if (heat_overlay) {
		float t = texelFetch(temp_tex, cell, 0).r;
		float k = clamp((t - HEAT_T0) / HEAT_SPAN, 0.0, 1.0);
		vec3 heat = mix(vec3(0.1, 0.2, 0.9), vec3(1.0, 0.2, 0.05), k);
		col.rgb = mix(col.rgb, heat, 0.6);
	}
	COLOR = vec4(col.rgb, 1.0);
}
