extends SceneTree

const Arc = preload("res://scripts/story/days_12_14.gd")
const Night = preload("res://scripts/story/night_eleven_rules.gd")
const Rng = preload("res://addons/gamekit/story/mulberry32.gd")
var arc = Arc.new()
var seen := {}
var endings := {}
var outcomes := {}
var june_rescued := false
var june_asleep := false
var bram_quiet := 0


func _init() -> void:
	run()


func run() -> void:
	var night = Night.new()
	var samples := play_nights(night)
	print("Night Eleven samples ", samples.keys())
	if samples.size() < 5 or not night.errors.is_empty():
		return fail("Missing Night Eleven handoff")
	var prior = night.new_state(night.data.default_dice, [], {})
	for terminal in ["sleeper", "drift"]:
		prior.ending = terminal
		if not arc.continue_from(prior).is_empty():
			return fail("Continued a terminal ending")
	for entry in ["aloud", "whatsaid", "asked", "turning"]:
		prior = samples[entry].duplicate(true)
		for route in range(1024):
			prior.spirit = [1, 5, samples[entry].spirit, samples[entry].spirit][route >> 8]
			var state = arc.continue_from(prior)
			if state.is_empty() or prior.ending != entry or prior.node != entry or state.frags != prior.frags or state.secrets != prior.secrets:
				return fail("Bad handoff from " + entry)
			var rng = Rng.new(route * 7919 + 17)
			var bits = route * 7919 + 17
			var nights := 0
			var watched := false
			for step in range(20):
				var view = state.view
				seen[state.node] = true
				if state.node == "watch":
					watched = true
				if view.has("flip"):
					nights += 1
				if view.kind == "ending":
					if not watched or nights != 2 or state.dreaming or (state.ending == "broken_vote") != (state.spirit == 0):
						return fail("Invalid vote on route " + str(route))
					if entry == "asked":
						if "June" in state.woke:
							june_rescued = true
						else:
							june_asleep = true
					endings[state.ending] = endings.get(state.ending, 0) + 1
					if state.flags.get("bram_quiet", false):
						bram_quiet += 1
						var told := "\n".join(PackedStringArray(state.transcript))
						if not ("tide times" in told and "Low water at six" in told):
							return fail("Bram's rest easy payoff missing on route " + str(route))
					break
				if view.kind == "check":
					var roll = arc.roll(state, bits % 2, rng)
					arc.accept(state, roll)
					outcomes[roll.final] = true
				elif view.kind == "choices" and view.choices.size() > 0:
					var count = view.choices.size()
					arc.choose(state, bits % count)
					if count == 1:
						continue
					bits = int(bits / count)
					continue
				else:
					return fail("Blocked at " + state.node)
				bits >>= 1
			if state.ending == null or not arc.errors.is_empty():
				return fail(str(arc.errors))
	if not (june_rescued and june_asleep):
		return fail("Missing June branch")
	if bram_quiet == 0:
		return fail("Nobody told Bram to stop saying rest easy")
	if seen.size() != arc.nodes.size() or endings.size() != 3 or outcomes.size() != 3:
		return fail(str([seen, endings, outcomes]))
	print("PASS 4096 continuation replays ", endings, " ", outcomes, " bram_quiet ", bram_quiet)
	quit()


func fail(reason: String) -> void:
	push_error(reason)
	quit(1)


func play_nights(night) -> Dictionary:
	var samples := {}
	for i in range(1000):
		var rng = Rng.new(i * 7919 + 17)
		var state = night.new_state(night.data.default_dice, [], {})
		night.start(state)
		for step in range(100):
			var view = state.view
			match view.kind:
				"choices":
					night.choose(state, int(rng.next() * view.choices.size()))
				"check":
					var index := int(rng.next() * view.check.options.size())
					night.accept(state, night.roll(state, index, rng))
				"progress":
					night.accept_progress(state, night.progress_roll(state, rng))
				"ending":
					samples[state.ending] = state
					break
		if samples.size() == 5:
			break
	return samples
