// Радиусы в единицах радиуса планеты. Один профиль для колец и их тени.
float belt(float r, float start, float stop, float edge) {
	return smoothstep(start - edge, start + edge, r) * (1.0 - smoothstep(stop - edge, stop + edge, r));
}

float belt_density(float r, float edge) {
	float inner = 0.21 * belt(r, 1.13, 1.274, edge + 0.016);
	float main_band = 0.76 * belt(r, 1.286, 1.493, edge);
	float outer = 0.54 * belt(r, 1.532, 1.679, edge);
	float filaments = 0.29 * belt(r, 1.702, 1.721, edge) + 0.16 * belt(r, 1.766, 1.78, edge);
	float gaps = 1.0 - 0.64 * belt(r, 1.62, 1.629, edge) - 0.34 * belt(r, 1.363, 1.376, edge);
	return (inner + main_band + outer + filaments) * gaps;
}
