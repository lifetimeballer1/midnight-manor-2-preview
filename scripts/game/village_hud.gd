extends RefCounted
## Phase 2 seam (ADR-0004): read-only view models shared by HUD panels.
## Formats derived simulation data only; owns no state and makes no commands.

## One-line subsistence forecast for the People and Build panels, so hiring
## and building decisions read the same numbers. Never persisted.
func forecast_text(sim) -> String:
	var forecast: Dictionary = sim.needs.forecast(sim)
	var meal_seconds: int = int(forecast["meal_in_seconds"])
	return "Next meal -%d Food in %d:%02d · %d free beds · %d unstaffed" % [
		int(forecast["next_meal_food"]), meal_seconds / 60, meal_seconds % 60,
		int(forecast["free_beds"]), sim.unstaffed_workplaces(),
	]


## Developed outposts at the Manor view: one line with state and multiplier.
func manor_supply_text(sim) -> String:
	var lines: Array[String] = []
	for region_id: String in sim.territories.regions:
		if sim.territories.region_state(region_id) != "developed":
			continue
		var readout: Dictionary = sim.supply_readout(region_id)
		var name: String = str(sim.territories.region_data(region_id).get("name", region_id))
		lines.append("%s %s ×%.1f" % [name, str(readout["state"]), float(readout["multiplier"])])
	return "Outposts: " + " · ".join(lines) + "." if not lines.is_empty() else ""


## Effective (not nominal) outpost yield text for the selected region.
func outpost_text(readout: Dictionary) -> String:
	var produce: Array[String] = []
	for resource: String in readout["yield_per_minute"]:
		var amount: float = float(readout["yield_per_minute"][resource])
		var amount_text: String = str(int(amount)) if amount == floorf(amount) else str(snappedf(amount, 0.1))
		produce.append("+%s %s/60s" % [amount_text, str(resource).capitalize()])
	return " + ".join(produce) if not produce.is_empty() else "held"


func supply_text(readout: Dictionary) -> String:
	return "Supply: %s · %d paved roads." % [str(readout["state"]), int(readout["paved_roads"])]
