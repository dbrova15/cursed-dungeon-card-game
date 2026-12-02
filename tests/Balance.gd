extends Node
const P := DungeonRun.Phase
const COUNT := 400

func _ready() -> void:
	for reward in ["rest", "blade"]:
		for policy in ["left","random","planned"]:
			var wins := 0
			var winning_hp := 0
			var loss_by_room := [0,0,0,0,0]
			var rounds := 0
			for run_seed in COUNT:
				var r := DungeonRun.new()
				r.start(run_seed)
				var rng := RandomNumberGenerator.new()
				rng.seed = run_seed + 28945
				while r.phase not in [P.WON,P.LOST] and r.revision < 800:
					match r.phase:
						P.ROLL_ROOM, P.ROLL_INTENT: r.finish_roll(r.roll_id)
						P.MULLIGAN: r.command("keep",[],r.revision)
						P.PLAY:
							var indices := select(r.battle,policy,rng)
							for i in indices.size():
								var index := int(indices[i])
								for j in i:
									if int(indices[j]) < int(indices[i]):
										index -= 1
								r.command("card",index,r.revision)
							r.command("end",null,r.revision)
							rounds += 1
						P.CORRIDOR: r.command("detour",null,r.revision)
						P.TEMPLE: r.command("leave",null,r.revision)
						P.REWARD:
							r.command("reward",reward,r.revision)
				if r.phase == P.WON:
					wins += 1
					winning_hp += r.hero.hp
				else:
					loss_by_room[r.room] += 1
			print(reward," ",policy," ","wins ",wins," avg winning hp ", snappedf(float(winning_hp)/maxi(1,wins),0.1)," rounds ",snappedf(float(rounds)/COUNT,0.1)," loss rooms ",loss_by_room)
	get_tree().quit()

func select(b: DungeonBattle, policy: String, rng: RandomNumberGenerator) -> Array:
	var options := []
	for i in b.deck.hand.size():
		if b.deck.hand[i] != "corruption":
			options.append(i)
	if policy == "left":
		return options.slice(0,b.player.energy)
	if policy == "random":
		for i in range(options.size()-1,0,-1):
			var j := rng.randi_range(0,i)
			var temp = options[i]
			options[i] = options[j]
			options[j] = temp
		return options.slice(0,b.player.energy)
	return best(b,[],options,0,b.player.energy)[1]

# Порівнюємо усі доступні порядки в межах поточної енергії.
func best(b: DungeonBattle, chosen: Array, options: Array, cost: int, energy: int) -> Array:
	var winner := [score(b,chosen,energy-cost),chosen]
	for i in options:
		var card := Registry.get_card(b.deck.hand[i])
		if cost+int(card.cost) <= energy:
			var remaining := options.duplicate()
			remaining.erase(i)
			var other := best(b,chosen+[i],remaining,cost+int(card.cost),energy)
			if other[0]>winner[0]:
				winner = other
	return winner

func score(b: DungeonBattle, chosen: Array, energy: int) -> float:
	var damage := 0
	var defense := b.player.block
	var enemy_block := b.block
	var empower := 0
	var reserve := false
	for i in chosen:
		var e: Dictionary = Registry.get_card(b.deck.hand[i]).effects
		defense+=int(e.get("block",0))
		reserve = reserve or e.has("reserve")
		if e.has("damage"):
			var hit := int(e.damage)+empower
			if enemy_block > 0:
				hit+=int(e.get("vs_block",0))
			damage+=maxi(0,hit-enemy_block)
			enemy_block=maxi(0,enemy_block-hit)
			empower=0
		empower+=int(e.get("empower",0))
	var incoming := int(b.intent.damage)*int(b.intent.hits)
	var lost := maxi(0,incoming-defense)
	var carry := mini(3,maxi(0,defense-incoming)) if energy>0 else 0
	var value := float(mini(b.hp,damage)) - lost*2.4 + carry*0.7 - (float(b.intent.get("energy_loss_on_hit",0))*3.5 if lost > 0 else 0.0)
	if lost >= b.player.hp:
		value -= 500
	if damage >= b.hp and not b.seal:
		value += 12
	if reserve and damage == 0:
		value += 1.5
	return value
