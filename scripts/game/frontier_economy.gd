extends RefCounted
## Phase 2 seam: frontier economy (supply state, effective yield readout,
## outpost trickle, threat growth). Owns no state: all territory, road,
## resource and reward state stays on the simulation. Behavior-preserving
## extraction from village_sim.gd (ADR-0004).

var sim


func setup(owner) -> void:
	sim = owner


func paved_roads() -> int:
	var paved: int = 0
	for cell: Dictionary in sim.living.cells.values():
		if cell.get("stone", false):
			paved += 1
	return paved


# Supply lines connect developed outposts to the Manor through the road
# network: CONNECTED with researched masonry and 5+ paved roads, STRAINED
# below that, CUT OFF during alarms. Yield multiplier 1.0 / 0.5 / 0.0.
func supply_state(region: String) -> String:
	if sim.territories.region_state(region) != "developed":
		return "CUT OFF"
	if sim.raid_active or sim.raid_warning:
		return "CUT OFF"
	if "road_masonry" not in sim.living.discoveries or paved_roads() < 5:
		return "STRAINED"
	return "CONNECTED"


## Derived manor-facing supply summary for one region: the same state,
## threat and multiplier the payout tick applies, plus the effective
## per-minute yield after both. Read-only; never persisted separately.
func supply_readout(region: String) -> Dictionary:
	var state: String = supply_state(region)
	var factor: float = {"CONNECTED": 1.0, "STRAINED": 0.5, "CUT OFF": 0.0}.get(state, 0.0)
	var threat_value: float = float(sim.threat.get(region, 0.0))
	var multiplier: float = factor * (0.5 if threat_value >= 70.0 else 1.0)
	var effective_yield: Dictionary = {}
	if sim.territories.region_state(region) == "developed":
		for resource: String in sim.territories.definitions.get("outpost_yield", {}).get(region, {}):
			effective_yield[resource] = float(sim.territories.definitions["outpost_yield"][region][resource]) * multiplier
	return {
		"region": region,
		"state": state,
		"multiplier": multiplier,
		"threat": threat_value,
		"paved_roads": paved_roads(),
		"developed": sim.territories.region_state(region) == "developed",
		"yield_per_minute": effective_yield,
	}


# Developed regions pay a bounded trickle per active game minute through the
# normal reward queue (storage caps apply). Paid cycles persist, so reloads
# never replay them and paused/expedition time earns nothing.
func outpost_tick() -> void:
	var cycle: int = int(sim.elapsed / 60.0)
	var yields: Dictionary = sim.territories.definitions.get("outpost_yield", {})
	for region: String in sim.territories.regions:
		if sim.territories.region_state(region) != "developed":
			continue
		var due: int = cycle - int(sim.outpost_paid.get(region, cycle))
		if due <= 0:
			continue
		var factor: float = float(supply_readout(region)["multiplier"])
		var pay: Dictionary = {}
		for resource: String in yields.get(region, {}):
			pay[resource] = float(yields[region][resource]) * due * factor
		if not pay.is_empty():
			sim._reward(pay)
		sim.outpost_paid[region] = cycle


# Frontier pressure grows on held land over active game time. Patrol victories
# (and new conquests) clear it; at 70+ it harasses supply lines and halves
# outpost yield until cleared. Data-only: no actors, no per-frame cost.
func threat_tick(dt: float) -> void:
	for region: String in sim.territories.regions:
		if sim.territories.region_state(region) not in ["secured", "developed"]:
			continue
		sim.threat[region] = minf(100.0, float(sim.threat.get(region, 0.0)) + dt * 2.0 / 60.0)
