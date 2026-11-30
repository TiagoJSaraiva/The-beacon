class_name SkyTimeRules
extends RefCounted
## Regra pura que leva o andamento da noite à hora do céu: a noite do relógio (20h às 6h) é
## espalhada numa faixa do céu que começa já escura e termina no clarão do amanhecer.

const HOURS_PER_DAY := 24.0


## Devolve a hora do céu (0 a 24) para o andamento `night_progress` da noite (0 = início, 1 = fim,
## preso a esse intervalo). A hora anda em linha reta de `sky_start` até `sky_end`, cruzando a
## meia-noite se preciso (22h → 5,5h = 7,5 h de céu).
static func sky_hour(night_progress: float, sky_start: float, sky_end: float) -> float:
	var span: float = fposmod(sky_end - sky_start, HOURS_PER_DAY)
	return fposmod(sky_start + span * clampf(night_progress, 0.0, 1.0), HOURS_PER_DAY)
