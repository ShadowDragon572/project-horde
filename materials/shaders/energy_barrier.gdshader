// Eldritch barrier for Project Horde gates.
// A warped, inky veil: what's behind it bends and darkens under drifting smoke, while
// writhing veins of sickly light pulse through it like a heartbeat, with a few rising
// embers, a soft rim, and a glow where it touches walls and the floor. Set dissolve_amount from 0 to 1 to burn it away.
//
// The dissolve part is adapted from "Mesh Dissolve with Glowing Edge":
// MIT License. Copyright (c) 2026 gennai (https://gennai.itch.io)
// https://godotshaders.com/shader/dissolve-shader-with-glowing-edge/
//
// Setup:
// - Use it on the gate's mesh (MeshInstance3D material, or the CSGBox3D's Material).
// - Tick "Local to Scene" on the ShaderMaterial, or every gate dissolves together.
// - Set front_extent to half the gate's height (in the mesh's own units).
// - Glow must be on in the WorldEnvironment for the bright parts to bloom.
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, blend_mix, shadows_disabled;

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;
uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;

group_uniforms barrier;
// Main colour of the barrier. Change it per zone (fire, water, air, electro).
uniform vec4 barrier_color : source_color = vec4(0.45, 1.0, 0.5, 1.0);
// Second colour the veins fade into, deep inside the smoke.
uniform vec4 shimmer_color : source_color = vec4(0.45, 0.1, 0.6, 1.0);
// How dark the smoke makes the world behind it. 0 = no darkening, 1 = pitch black.
uniform float void_darkness : hint_range(0.0, 1.0) = 0.75;
// Brightness. Values above 1 bloom when glow is on.
uniform float barrier_energy : hint_range(0.0, 8.0) = 1.4;
// How much colour covers the empty parts. 0 = clear, 1 = solid colour.
uniform float base_opacity : hint_range(0.0, 1.0) = 0.08;

group_uniforms shimmer;
// How much the barrier bends what's behind it, like heat haze.
uniform float distortion_strength : hint_range(0.0, 0.05) = 0.018;
// Speed the wisps drift upward.
uniform float flow_speed : hint_range(0.0, 3.0) = 0.25;
// Size of the wisps. Higher = smaller and busier.
uniform float flow_scale : hint_range(0.05, 3.0) = 0.45;
// How much the wisps swirl and twist.
uniform float swirl_strength : hint_range(0.0, 4.0) = 2.6;
// Dark drifting smoke.
uniform float wisp_strength : hint_range(0.0, 1.0) = 0.8;
// Thin glowing threads running through the clouds.
uniform float vein_strength : hint_range(0.0, 1.0) = 0.5;
// Higher = thinner threads.
uniform float vein_sharpness : hint_range(1.0, 40.0) = 18.0;
// Heartbeat pulse that travels up the veins.
uniform float vein_pulse_speed : hint_range(0.0, 10.0) = 2.2;
uniform float vein_pulse_spread : hint_range(0.0, 3.0) = 0.6;

group_uniforms sparkles;
// How many embers. 0 = none.
uniform float sparkle_amount : hint_range(0.0, 1.0) = 0.08;
// Sparkles per unit. Higher = more, smaller sparkles.
uniform float sparkle_density : hint_range(0.5, 10.0) = 1.5;
uniform float sparkle_size : hint_range(0.01, 0.5) = 0.08;
// Speed the sparkles float upward.
uniform float sparkle_speed : hint_range(0.0, 3.0) = 0.15;
// Speed the sparkles twinkle.
uniform float twinkle_speed : hint_range(0.0, 10.0) = 1.2;
uniform float sparkle_energy : hint_range(0.0, 10.0) = 2.0;

group_uniforms edges;
// Brighter edges when you look at the barrier at an angle.
uniform float rim_strength : hint_range(0.0, 1.0) = 0.4;
uniform float rim_power : hint_range(0.5, 8.0) = 3.0;
// Glow where the barrier meets the floor and walls, in metres.
uniform float contact_distance : hint_range(0.0, 3.0) = 0.6;
uniform float contact_strength : hint_range(0.0, 1.0) = 0.8;

group_uniforms dissolve;
// 0 = intact, 1 = fully gone. Tween this when the gate is bought.
uniform float dissolve_amount : hint_range(0.0, 1.0) = 0.0;
// Direction the burn travels, in the mesh's own space. (0, 1, 0) burns bottom to top.
uniform vec3 dissolve_direction = vec3(0.0, 1.0, 0.0);
// Half the gate's size along dissolve_direction, measured from the mesh origin.
uniform float front_extent : hint_range(0.05, 20.0) = 4.2;
// 0 = a clean flat line, 1 = a ragged, noisy burn.
uniform float noise_amount : hint_range(0.0, 1.0) = 0.35;
// Size of the burn holes. Higher = smaller.
uniform float noise_scale : hint_range(0.1, 30.0) = 1.5;
// Change it per gate so the burns don't match.
uniform float seed : hint_range(0.0, 100.0) = 0.0;
// Width of the glowing burn edge, as a fraction of the whole dissolve.
uniform float edge_width : hint_range(0.01, 0.5) = 0.12;
uniform vec4 edge_color : source_color = vec4(0.7, 1.0, 0.6, 1.0);
uniform float edge_energy : hint_range(0.0, 12.0) = 4.0;

varying vec3 v_local;
varying vec3 v_local_normal;

// Noise from gennai's dissolve shader. No sin(), so every GPU draws the same pattern.
float ds_hash(vec3 p) {
	vec3 p3 = fract(p * 0.1031);
	p3 += dot(p3, p3.zyx + 31.32);
	return fract((p3.x + p3.y) * p3.z);
}

float ds_noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(ds_hash(i), ds_hash(i + vec3(1.0, 0.0, 0.0)), f.x);
	float b = mix(ds_hash(i + vec3(0.0, 1.0, 0.0)), ds_hash(i + vec3(1.0, 1.0, 0.0)), f.x);
	float c = mix(ds_hash(i + vec3(0.0, 0.0, 1.0)), ds_hash(i + vec3(1.0, 0.0, 1.0)), f.x);
	float d = mix(ds_hash(i + vec3(0.0, 1.0, 1.0)), ds_hash(i + vec3(1.0, 1.0, 1.0)), f.x);
	return mix(mix(a, b, f.y), mix(c, d, f.y), f.z);
}

float ds_fbm(vec3 p) {
	float sum = 0.0;
	float amp = 0.5;
	for (int o = 0; o < 3; o++) {
		sum += ds_noise(p) * amp;
		p *= 2.02;
		amp *= 0.5;
	}
	return sum / 0.875;
}

void vertex() {
	v_local = VERTEX;
	v_local_normal = NORMAL;
}

void fragment() {
	// --- Dissolve (runs first so burnt pixels are skipped) ---
	float along = clamp(dot(v_local, normalize(dissolve_direction)) / (front_extent * 2.0) + 0.5, 0.0, 1.0);
	float burn_noise = clamp(ds_fbm(v_local * noise_scale + seed * 3.7), 0.0, 1.0);
	float field = mix(along, burn_noise, noise_amount);
	float front = dissolve_amount * (1.0 + edge_width);
	if (field < front - edge_width) {
		discard;
	}
	float heat = clamp((front - field) / edge_width, 0.0, 1.0);
	heat = heat * heat;

	// --- Pick a flat 2D plane for the face, used by the sparkles ---
	vec3 n = abs(v_local_normal);
	vec2 plane_uv = v_local.xy;
	if (n.x > n.y && n.x > n.z) {
		plane_uv = v_local.zy;
	} else if (n.y > n.z) {
		plane_uv = v_local.xz;
	}

	// --- Swirling wisps: noise bent by more noise, drifting upward ---
	vec3 p = v_local * flow_scale;
	float t = TIME * flow_speed;
	vec3 warp = vec3(
		ds_fbm(p + vec3(0.0, -t, 0.0)),
		ds_fbm(p + vec3(5.2, 1.3 - t, 2.8)),
		ds_fbm(p + vec3(1.7, 9.2 - t, 4.1))
	) - 0.5;
	float wisp_noise = ds_fbm(p + warp * swirl_strength + vec3(0.0, -t * 0.6, t * 0.2));
	float smoke = smoothstep(0.3, 0.8, wisp_noise) * wisp_strength;
	float vein_shape = pow(1.0 - abs(wisp_noise * 2.0 - 1.0), vein_sharpness);
	float heartbeat = pow(0.5 + 0.5 * sin(TIME * vein_pulse_speed - v_local.y * vein_pulse_spread), 4.0);
	float veins = vein_shape * vein_strength * (0.35 + 0.65 * heartbeat);

	// --- Sparkles: one possible sparkle per grid cell, floating up and twinkling ---
	vec2 suv = plane_uv * sparkle_density + vec2(0.0, -TIME * sparkle_speed);
	vec2 cell = floor(suv);
	vec2 cell_pos = fract(suv);
	float rnd = ds_hash(vec3(cell, seed));
	vec2 spot = vec2(ds_hash(vec3(cell, seed + 1.0)), ds_hash(vec3(cell, seed + 2.0))) * 0.6 + 0.2;
	float twinkle = pow(0.5 + 0.5 * sin(TIME * twinkle_speed + rnd * 6.2831), 6.0);
	float sparkle = step(1.0 - sparkle_amount, rnd) * twinkle
		* (1.0 - smoothstep(0.0, sparkle_size, length(cell_pos - spot)));

	// --- Bright rim when seen at an angle ---
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), rim_power) * rim_strength;

	// --- Glow where it touches the floor and walls ---
	float depth = texture(depth_texture, SCREEN_UV).r;
	vec4 scene_view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	scene_view.xyz /= scene_view.w;
	float gap = (-scene_view.z) - (-VERTEX.z);
	float contact = (1.0 - smoothstep(0.0, max(contact_distance, 0.001), gap)) * contact_strength;

	// --- Heat-haze shimmer: look up what's behind, slightly bent by the wisps ---
	vec2 bend = warp.xy * distortion_strength * (1.0 + veins * 2.0);
	vec3 behind = textureLod(screen_texture, SCREEN_UV + bend, 0.0).rgb;

	// --- Combine: darken the world behind under the smoke, then add the glowing parts ---
	vec3 dark = behind * (1.0 - smoke * void_darkness) * mix(vec3(1.0), shimmer_color.rgb, smoke * 0.5);
	vec3 vein_color = mix(shimmer_color.rgb, barrier_color.rgb, clamp(vein_shape * 1.5, 0.0, 1.0));
	vec3 color = dark;
	color = mix(color, shimmer_color.rgb * barrier_energy * 0.3, clamp(base_opacity * barrier_color.a, 0.0, 1.0));
	color += vein_color * barrier_energy * veins;
	color += barrier_color.rgb * barrier_energy * (rim + contact);
	color += barrier_color.rgb * sparkle * sparkle_energy;

	// --- Burn edge from the dissolve ---
	color = mix(color, edge_color.rgb * edge_energy, heat);

	ALBEDO = color;
	ALPHA = 1.0;
}
