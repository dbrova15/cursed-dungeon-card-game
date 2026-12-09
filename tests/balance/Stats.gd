extends RefCounted

static func rate(numerator: int, denominator: int) -> Variant:
	return float(numerator) / float(denominator) if denominator > 0 else null

static func describe(values: Array) -> Dictionary:
	if values.is_empty():
		return {"n": 0, "mean": null, "median": null, "min": null, "max": null, "p10": null, "p90": null}
	var ordered := values.duplicate()
	ordered.sort()
	var total := 0.0
	for value: Variant in ordered:
		total += float(value)
	return {"n": ordered.size(), "mean": total / ordered.size(), "median": percentile(ordered, 0.5),
		"min": ordered.front(), "max": ordered.back(), "p10": percentile(ordered, 0.1), "p90": percentile(ordered, 0.9)}

static func percentile(ordered: Array, p: float) -> float:
	var index := p * (ordered.size() - 1)
	return lerpf(float(ordered[floori(index)]), float(ordered[ceili(index)]), index - floorf(index))

static func wilson(wins: int, n: int) -> Variant:
	if n == 0:
		return null
	var z := 1.95996398454005
	var p := float(wins) / n
	var d := 1.0 + z * z / n
	var middle := (p + z * z / (2 * n)) / d
	var margin := z * sqrt((p * (1.0 - p) + z * z / (4 * n)) / n) / d
	return [maxf(0.0, middle - margin), minf(1.0, middle + margin)]

static func correlation(pairs: Array) -> Dictionary:
	var n := pairs.size()
	var x := 0.0
	var y := 0.0
	var xx := 0.0
	var yy := 0.0
	var xy := 0.0
	for pair: Array in pairs:
		x += float(pair[0])
		y += float(pair[1])
		xx += float(pair[0]) * float(pair[0])
		yy += float(pair[1]) * float(pair[1])
		xy += float(pair[0]) * float(pair[1])
	var variation := (float(n) * xx - x * x) * (float(n) * yy - y * y)
	return {"n": n, "pearson_r": (float(n) * xy - x * y) / sqrt(variation) if variation > 0.0 else null}
