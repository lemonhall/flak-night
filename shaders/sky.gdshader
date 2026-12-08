shader_type sky;

uniform vec3 zenith_color : source_color = vec3(0.0020, 0.0045, 0.012);
uniform vec3 horizon_color : source_color = vec3(0.020, 0.030, 0.055);
uniform vec3 moon_dir = vec3(0.33, 0.44, -0.83);
uniform vec3 moon_color : source_color = vec3(1.0, 0.93, 0.80);
uniform vec3 city_dir = vec3(-0.75, 0.0, 0.55);
uniform vec3 city_color : source_color = vec3(1.0, 0.52, 0.20);
uniform float star_amount = 1.0;
uniform float cloud_amount = 0.34;
uniform float moon_disc_size = 0.99972;
uniform float daylight : hint_range(0.0, 1.0) = 0.0;

float hash13(vec3 p3) {
	p3 = fract(p3 * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash13(i + vec3(0.0, 0.0, 0.0));
	float n100 = hash13(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash13(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash13(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash13(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash13(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash13(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash13(i + vec3(1.0, 1.0, 1.0));
	float nx00 = mix(n000, n100, f.x);
	float nx10 = mix(n010, n110, f.x);
	float nx01 = mix(n001, n101, f.x);
	float nx11 = mix(n011, n111, f.x);
	float nxy0 = mix(nx00, nx10, f.y);
	float nxy1 = mix(nx01, nx11, f.y);
	return mix(nxy0, nxy1, f.z);
}

float fbm(vec3 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += vnoise(p) * a;
		p = p * 2.03 + vec3(11.3, 7.7, 3.1);
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = clamp(d.y, 0.0, 1.0);
	vec3 col = mix(horizon_color, zenith_color, pow(h, 0.52));

	// thin airglow right above the horizon
	col += vec3(0.012, 0.020, 0.038) * pow(1.0 - h, 10.0);

	// faint distant town glow, low on the horizon
	float city_az = max(dot(normalize(vec3(d.x, 0.0, d.z)), normalize(city_dir)), 0.0);
	col += city_color * pow(city_az, 30.0) * pow(1.0 - h, 10.0) * 0.05;

	// stars
	vec3 sp = d * 330.0;
	vec3 cell = floor(sp);
	float rnd = hash13(cell);
	if (rnd > 0.9855) {
		vec3 center = cell + 0.5 + (vec3(hash13(cell + 1.7), hash13(cell + 3.1), hash13(cell + 5.3)) - 0.5) * 0.72;
		float dist = length(sp - center);
		float tw = 0.6 + 0.4 * sin(TIME * (0.8 + rnd * 2.6) + rnd * 47.0);
		float s = smoothstep(0.52, 0.0, dist) * tw;
		vec3 tint = mix(vec3(0.68, 0.78, 1.0), vec3(1.0, 0.88, 0.72), hash13(cell + 9.4));
		col += tint * s * star_amount * (1.0 - daylight) * smoothstep(0.015, 0.22, d.y) * 1.35;
	}

	// moon / sun
	vec3 md = normalize(moon_dir);
	float mdot = max(dot(d, md), 0.0);
	float disc = smoothstep(moon_disc_size, moon_disc_size + 0.00022, mdot);
	float mottle = 0.82 + 0.18 * hash13(floor(d * 1400.0));
	col += moon_color * disc * mix(9.0, 4.0, daylight) * mottle;
	col += moon_color * (pow(mdot, 260.0) * mix(0.55, 0.9, daylight) + pow(mdot, 16.0) * mix(0.07, 0.18, daylight));

	// cloud deck, lit from the moon / sun side
	if (d.y > 0.015) {
		vec2 cuv = d.xz / (d.y + 0.10);
		float cl = fbm(vec3(cuv * 0.55, TIME * 0.004));
		cl = smoothstep(0.50, 0.80, cl);
		float side = pow(max(dot(d, md), 0.0), 4.0);
		vec3 night_cloud = vec3(0.055, 0.065, 0.088) + moon_color * (0.035 + side * 0.28);
		vec3 day_cloud = vec3(0.62, 0.68, 0.76) + moon_color * (0.10 + side * 0.35);
		vec3 cloud_col = mix(night_cloud, day_cloud, daylight);
		float horizon_fade = smoothstep(0.015, 0.28, d.y) * (1.0 - smoothstep(0.72, 1.0, d.y) * 0.55);
		col = mix(col, cloud_col, cl * cloud_amount * horizon_fade);
	}

	// ground hemisphere
	vec3 ground_haze = mix(vec3(0.008, 0.010, 0.016), vec3(0.22, 0.25, 0.26), daylight);
	col = mix(col, ground_haze, smoothstep(0.0, -0.16, d.y));

	COLOR = col;
}
