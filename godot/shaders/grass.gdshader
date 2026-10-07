// Grass blades that sway in the wind, drawn over the baked ground.
//
// Adapted from Dylearn's 3D pixel-art grass demo
// (https://github.com/DylearnDev/Dylearn-3D-Pixel-Art-Grass-Demo, commit 7486b9b): the two
// diverging scrolling noises for world-space wind, the small back-and-forth sway, the
// stepped frame rate with a per-blade phase, the location seed and rotate_vec2. The toon
// lighting, LIGHT_VERTEX, billboarding, fake perspective, character push and cloud shadows
// are left out: our world is baked pictures seen straight on, with no lights.
//
// That code is under the MIT License:
//
// Copyright (c) 2026 Dylearn
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in
// all copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL
// THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
// THE SOFTWARE.
//
// The blade pictures are "Grass assets by Dylearn", CC BY 4.0, recoloured in here.
//
// Each blade is one instance of a quad whose origin is its root. Per instance:
//   COLOR              the baked ground's colour under the root, which carries each
//                      chapter's light
//   INSTANCE_CUSTOM.x  1 for an accent blade, which uses the second picture

shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;

uniform sampler2D blade_texture : source_color, filter_nearest;
uniform sampler2D accent_texture : source_color, filter_nearest;
uniform sampler2D wind_noise : repeat_enable;

// Blades are lighter than the ground they grow from, and lighter still at the tip, so they
// read against it. Accents are lighter and a little yellower.
uniform float root_light = 0.75;
uniform float tip_light = 1.15;
uniform float saturation = 1.0;
uniform vec3 accent_tint = vec3(1.25, 1.2, 0.9);

uniform float framerate = 6.0;
uniform float sway_angle = 50.0;                // degrees, the wind's largest lean
uniform float noise_scale = 0.09;               // per metre
uniform float noise_speed = 0.035;
uniform vec2 wind_direction = vec2(1.0, 0.25);  // across the screen, a little upward
uniform float diverge_angle = 10.0;             // degrees between the two noises
uniform float noise_threshold = 0.365;
uniform float flutter_angle = 10.0;             // degrees of the small sway on top
uniform float flutter_speed = 0.12;             // cycles a second

varying vec3 tint;
varying float accent;

float location_seed(vec2 location) {
	return fract(sin(dot(location, vec2(12.9898, 78.233))) * 43758.5453123);
}

vec2 rotate_vec2(vec2 v, float degrees) {
	float a = radians(degrees);
	return vec2(v.x * cos(a) - v.y * sin(a), v.x * sin(a) + v.y * cos(a));
}

void vertex() {
	tint = COLOR.rgb;
	accent = INSTANCE_CUSTOM.x;
	vec2 root = MODEL_MATRIX[3].xy;

	// Every blade steps at the same low frame rate, each on its own phase, so the field
	// moves like pixel art without all of it jumping on the same frame
	float seed = 10.0 * location_seed(root);
	float frametime = 1.0 / framerate;
	float time = round((TIME + mod(seed, frametime)) * framerate) / framerate;

	// Two copies of the noise drift apart at a small angle, so gusts change shape as they
	// cross the field instead of sliding along as one pattern
	vec2 dir1 = normalize(rotate_vec2(wind_direction, diverge_angle));
	vec2 dir2 = normalize(rotate_vec2(wind_direction, -diverge_angle));
	float n1 = texture(wind_noise, root * noise_scale - dir1 * time * noise_speed).r;
	float n2 = texture(wind_noise, root * noise_scale * 0.8 - dir2 * time * noise_speed * 0.89 * PI / 3.0).r;
	float gust = (clamp(n1 * n2 + noise_threshold, 0.0, 1.0) - 0.5) * 2.0;

	float lean = gust * sway_angle + sin((time + seed) * flutter_speed * 2.0 * PI) * flutter_angle;
	// Lean with the wind, which blows to the right, so a positive gust tips blades right
	VERTEX.xy = rotate_vec2(VERTEX.xy, -lean);
}

void fragment() {
	vec4 tex = accent > 0.5 ? texture(accent_texture, UV) : texture(blade_texture, UV);
	float light = mix(root_light, tip_light, 1.0 - UV.y);
	float grey = dot(tint, vec3(0.299, 0.587, 0.114));
	vec3 color = max(mix(vec3(grey), tint, saturation), 0.0) * light;
	if (accent > 0.5) {
		color *= accent_tint;
	}
	ALBEDO = color * tex.rgb;
	ALPHA = tex.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
