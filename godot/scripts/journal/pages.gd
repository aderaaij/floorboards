class_name Pages
extends RefCounted
## What the hider writes down in the morning: two or three sentences, put together from what really happened that night.
## First the visit, then how close it was, then what it was hidden with, or what it cost. A line that was used before comes
## back only when all the others have been.
##
## A new place: its nights in VISIT, what its rules say in `closest` in NEAR and CLOSE, its jobs in WITH and used(). Until then
## it gets the lines under "any".

## What the visit was, by place and night.
const VISIT: Dictionary[String, Array] = {
	"any": ["They were here again tonight.", "One lantern, a lot of walking about.", "They searched, and they went away with nothing.", "He took his time tonight. He always sighs before he starts."],
	"well1": ["He looked straight down the well and saw a well.", "He leaned over, spat, and listened for it. I counted with him.",
		"One man, one lantern. He looked down as if he had dropped something.", "He asked the well if anyone was there. I let the well answer."],
	"well2": ["He came down on a rope tonight. He does not like ropes, I could hear that.", "He climbed down to the bottom, stood in the wet, and climbed up again.",
		"His boots went past, one after the other. The left one has been mended.", "He held the lantern into every hole. He breathes through his mouth."],
	"well3": ["They burn something in a tin now. It smells of tar and old socks.", "He lit the pot and went up to wait where the air was better.",
		"Smoke tonight. Five minutes of it, and he coughed more than I did.", "He told the pot to do its work. I have heard him speak less kindly to men."],
	"well4": ["The pot burned for almost half an hour. He sang the same verse for most of it.", "He was in no hurry. Neither was I, but I had less choice.",
		"He sat on the edge of the well and ate something with a crust.", "Twenty-five minutes of smoke. He used them to take a stone out of his boot."],
	"well5": ["They came twice and they cut the bushes. I had got used to the one at the back.", "Four pots, four men, and one of them did not want to be there either.",
		"The second patrol came before I had finished being glad about the first.", "They have cut everything that grew in the yard. It will grow."],
	"barrel1": ["He put a stick in the wine and looked at it as if it would tell him something.", "The lid came off and there was a face, and it only looked at the wine.",
		"He poked, he looked, he put the lid back crooked.", "He smelled the wine before he searched it. I think he forgot why he had come."],
	"barrel2": ["He filled a jug, and then he sat down with it.", "He drank for twenty minutes. He said it needed another year.",
		"He was thirsty. I listened to him swallow and tried not to.", "He told the barrel about his sister. She has married badly."],
	"barrel3": ["He brought friends, and the friends brought a cask.", "They drank first and searched afterwards, and by then the stick was not very straight.",
		"Forty measures went out through the tap. I heard every one of them leave.", "One of them wanted to look inside. The others wanted him to hold the cask."],
	"barrel4": ["Somebody is getting married. They took more than half the barrel for it.", "Fifty measures for the wedding, and then the other ones came to see what was left.",
		"I hope it is a good wedding. I paid for some of it.", "The wine went, and my roof stood there with nothing on it. I had a quarter of an hour to do something about that."],
	"haystack1": ["He stabbed the hay three times. It was not personal.", "He walked round the stack with his lantern and chose his places like a man buying a melon.",
		"One soldier with a hayfork. He said sorry to the stack, I do not know why.", "Three stabs. He counted them out loud."],
	"haystack2": ["He has a ladder now, and a longer fork.", "Eight stabs. He was out of breath after five.",
		"He climbed up on top of me and complained about his knees.", "He reads the hay like a letter. I try to write him a dull one."],
	"haystack3": ["They brought a dog. Its name is Button.", "The dog went round first. It is a better soldier than he is.",
		"The dog put its nose against the hay and thought about it.", "He asks the dog where to stab. I would ask the dog too."],
	"haystack4": ["The horses needed hay, so they took five rows of my wall.", "They loaded the left side of the house on a cart and drove off with it.",
		"First the cart, then the dog. There is less hay between me and everybody now.", "They forked away hay for the horses. I had nothing against the horses until tonight."],
	"horse1": ["Nobody had ordered a horse. They took it in all the same, because it was free.", "They pulled me home themselves. I have never arrived anywhere with so much help.",
		"They dragged me uphill and quarrelled about who was not pulling.", "One of them wanted to burn it. The others said that it has kind eyes."],
	"horse2": ["They gave the horse away, with me in it. I try not to take that personally.", "Uphill and downhill. I know every board in here by its first name.",
		"The next ones said thank you for the horse, and did not mean it.", "The same horse, other soldiers. These ones sing when it goes downhill."],
	"horse3": ["The gate was too low, so they sawed off the head. They did not touch the gate.", "The one nobody listens to had us knocked on from end to end. Then he apologised to the others.",
		"The head came off tonight. I had got used to it looking ahead for both of us.", "They measured the gate twice, and then they sawed the horse."],
	"horse4": ["The sergeant rode in on top of me. I think he waved.", "The one nobody listens to has thrown his spear at us. He said he felt better after it.", "They have put the tail in the stove. For a present it burns well, they said.",
		"First somebody rode it and then somebody sawed it. It is no life, being a horse.", "They knocked on the belly like good neighbours. I was not at home."],
}

## What the rules say in `closest`, by a few of its words, and which lines belong to it.
const NEAR: Array[Array] = [["last breath", "breath"], ["of air left", "air"], ["would have coughed", "smoke"], ["You kept the cough in", "smoke"], ["smell the smoke", "smell"],
	["one step away", "light"], ["covered your hose", "hose_cover"], ["stood outside his light", "hose_dark"], ["covered your wall", "wall_cover"], ["how little wine", "frown"],
	["nothing left to give", "dregs"], ["above your roof", "rod_roof"], ["beside your wall", "rod_side"], ["short of you", "fork_short"],
	["slid past", "fork_side"], ["The dog stopped", "dog"], ["When the cart", "cart"], ["never came close", "far"],
	["would have gone over", "tipped"], ["layer of straw between", "under"], ["could have held it", "spear_side"], ["stopped in the brace", "spear_brace"], ["stopped at the stone", "spear_stone"], ["knocked right beside", "knocked"],
	["too short to hear", "bump"], ["the straw said nothing", "slid"], ["straight at the straw", "looked_in"], ["ate a good deal", "ate"], ["one of them did", "doubter"]]
const CLOSE: Dictionary[String, Array] = {
	"any": ["It was close enough.", "I am still here, that is the main thing to write down.", "I did not move, and then I still did not move."],
	"breath": ["When he left there was one breath in here and I was using it.", "The air was finished at the same moment he was.", "I had stopped feeling my fingers when the steps went away."],
	"air": ["There were about {air} minutes of air left. I had not planned it that finely.", "The air had gone thick by the end. I had about {air} minutes of it left.",
		"I breathed in for four and out for eight, and at the end there was a little left."],
	"smoke": ["The smoke got as far as me and stopped to think.", "I held my sleeve in my mouth. It tasted of the well.", "I needed to cough from the first minute and did it in the morning, for a long time."],
	"smell": ["I could smell the smoke, no more than that.", "A little of the smoke came to look at me and went away again.", "My hair smells of his pot."],
	"light": ["His light stopped one step from my knee.", "I could see the stones shine right beside me. I looked at them the whole time.", "One step more light and he would have seen a foot."],
	"hose_cover": ["A finger of wine lay over the hose. It was enough.", "The hose was only just under. I could not look, so I looked at the ceiling.", "He looked at the wine and not at what was hardly under it."],
	"hose_dark": ["The end of the hose stood up beside the lid, in the dark. He did not turn the lantern that far.", "He looked at the wine and not at the green thing next to it.", "The hose stuck out. I saw it when he had gone, and sat down for a moment."],
	"wall_cover": ["The wine only just covered my roof.", "There was about a hand of wine on top of me, and I had built for two.", "My roof was wet and that was all that hid it."],
	"frown": ["He thought there was too little wine. He thought it out loud, for a while.", "He frowned at the wine. Somebody else will be blamed for that.", "He asked who had been at this one. Nobody owned up."],
	"dregs": ["The tap was nearly dry when he shut it.", "He took almost all the tap could give. I heard it start to swallow.", "A cup more and it would have dripped."],
	"rod_roof": ["The stick stopped just over my head and went up again.", "His stick came down until I could have touched it. I did not.", "I know now how long his stick is. It is a little shorter than I was afraid of."],
	"rod_side": ["The stick slid down the outside of my wall. I felt it in my teeth.", "The stick went past, a plank away.", "I could follow the stick through the wood with one finger."],
	"fork_short": ["The fork stopped short of me.", "The points were quite near before they went back. I looked at them for as long as they were there.", "The fork ran out of handle before it ran out of hay."],
	"fork_side": ["The fork went by beside me. It has a bent tooth.", "The fork came in and went out again, and I was next to it.", "He missed me by the width of a cat."],
	"dog": ["The dog stopped, and sniffed, and I thought about nothing at all.", "The dog knew. It could not make him understand, and it walked on.", "The dog looked for a long time at exactly this spot. Then it was called."],
	"cart": ["When the cart left there was hardly any hay beside me. I could hear the yard.", "The last forkful came from right next to me.", "I can see one star now that was not there before."],
	"far": ["He never came near.", "He did not come near, and I was still afraid. It does not listen to reason.", "I heard him from far away the whole time. I would like more of those.", "It went so quietly that I kept waiting for the rest of it."],
	"tipped": ["The horse leaned, and thought about it, and came back.", "One loaf of bread in the wrong pocket and we would have gone over.", "I held my breath on the heavy side. I do not know if that helps."],
	"under": ["The lantern came up between the planks, and there was one bale of straw in its way.", "There was light under the straw I lay on. It is not thick, straw.", "I could see the floor glow on both sides of me."],
	"spear_side": ["The spear came past me. It smelled of polish.", "The spear went by where I usually keep my elbow.", "There was a spear in here with me for a while. We did not speak."],
	"spear_brace": ["The spear stopped in the wood in front of my face, and hummed.", "I had nailed that brace there for no good reason. I have a reason now.", "I can say exactly how long his spear is, and where it ends."],
	"spear_stone": ["The spear hit the stone in front of me and gave up. I thanked the stone.", "Iron on stone, one hand from my nose. I can still hear it.", "The stone I complained about all evening has stopped a spear for me."],
	"knocked": ["He knocked right next to me. I nearly said come in.", "I heard the knocking come closer, and stop, and go on. I was the part where it stopped.", "He has a light hand. I felt it through the plank."],
	"bump": ["Something slid on the hill, one plank far. I heard nothing else for an hour.", "A small thing moved, and we both pretended that it had not.", "One bump. They blamed the wheel."],
	"slid": ["I went down the belly on my back and landed in straw. Nobody should enjoy that, and I did, a little.", "The hill put me somewhere else. I kept my arms folded.", "I have now been moved like furniture."],
	"looked_in": ["They looked right at the straw. I was what was behind it.", "A face, a lantern, a bale, and then me, in that order.", "Somebody said that it was hollow. He said it to a heap of straw with me in it."],
	"ate": ["I went to the hatch through my own straw, mostly by eating it.", "It took me half the night to dig through what I had built.", "There was a good deal of straw between me and the way out. There is less now."],
	"doubter": ["Nobody suspected a thing. One of them did, but he has said so about everything since spring.", "The one who does not trust it stood there for a long time. I felt sorry for him. He was right.", "They all slept in the end, the one with the spear last."],
}

## What the hideout was made with that night, by what used() finds.
const WITH: Dictionary[String, Array] = {
	"nothing": ["I did not change a thing today. I slept.", "Yesterday's work was still good. I must thank whoever I was yesterday.", "I left everything as it was and spent the evening being unsure about it."],
	"dig1": ["One hole more. My nails will not come clean.", "A little digging, nothing to speak of."],
	"dig": ["I dug until the shovel was too loud, and then I used my hands.", "It is strange how much earth there is in a small room.", "I have carried up more ground than I own.",
		"The dirt goes up in a bucket. It is heavier than yesterday, or I am lighter."],
	"boards": ["The boards are from a bed. It was my bed.", "A few boards and some straw between me and him. It looks like nothing, which is the idea."],
	"clay": ["Clay takes the print of everything. My whole hand is in that wall.", "I shut myself in with clay and then sat there with what I had done."],
	"pipe": ["The pipe comes up under a bush. All my air tastes of leaves.", "I put my mouth to the pipe and there was a night out there, a normal one."],
	"wall": ["Building under wine is slow work. The nails float.", "I can nail a plank without a sound now. Nobody will ever ask me to.", "The planks swell in the wine and hold better than I do."],
	"bail": ["I have poured good wine down the drain. My father must never hear of it.", "I bailed with a cooking pot. I smell like a holiday."],
	"hose": ["The hose came from the innkeeper's garden. He will want it back in spring.", "The hose is green. I have decided to be fond of it."],
	"pull": ["There is hay in my collar, my shoes and my bread.", "I moved along like a mole, and shut the door behind me with my feet.", "Hay is warm. Nobody tells you how loud it is."],
	"board": ["I put a board in the hay. If he knocks on it I am not at home.", "One board, held up by hay, holding up hay."],
	"comb": ["I combed the hay with my fingers until it looked like nobody.", "I tidied the outside. I have never kept a house so well."],
	"decoy": ["I made a mess where I was not, for him to be interested in.", "I left him some untidy places to look at. It felt a little rude."],
	"brace": ["I nailed only when the wind blew. It is slow work, waiting for wind.", "One plank from wall to wall, and I hold on to it in the bends."],
	"stone": ["I carried stones up the rope, one by one, in a sock.", "The stone and I weigh the same. I sat across from it for a while."],
	"straw": ["Straw is the best neighbour. It is soft and it says nothing.", "The straw is from their own stable. They will not miss it before winter.", "I have a bed again. It is somebody's breakfast, but it is a bed."],
	"cleared": ["I took some of it out again. Less is also a plan.", "I spent the evening throwing out what I had carried in."],
}

## What is left to say.
const MORE: Dictionary[String, Array] = {
	"again": ["It took me {tries} tries to think of it.", "I had it wrong before I had it right. This was try number {tries}.", "I know now what does not work. It is the longer list."],
	"spare": ["There were {left} minutes over. I spent them looking at my hands.", "I was ready {left} minutes early and used them all for listening.", "{left} minutes to spare. I ate the apple."],
	"none": ["I put the last thing in its place when I could already hear his boots.", "There was not a minute left over.", "I was still building when the gate went."],
	"dare": ["I did it the difficult way. There was nobody to see it.", "It could have been done more sensibly. I wanted to know if I could.", "I was a little proud afterwards, and then a little cold."],
	"plain": ["It is getting light. I will sleep on the other side today.", "In the morning a bird sat there as if nothing had been searched.", "I still have half the bread.", "Next door they are putting out the washing.",
		"I have started saying good night to him, not out loud.", "It rained a bit towards morning. That is good for the footprints.", "My leg went to sleep before I did."],
	"last": ["They say he has been sent somewhere else. I hope it has a chair.", "Nobody else is coming, they say. I do not know what to do with the evening.", "I came out and stood there. It is very high, outside."],
}

const NUMBERS: Array[String] = ["no", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve"]


## facts: {place, night, closest: what the rules said, used: Array of keys of WITH, left, tries, dare, last}. said: lines that
## were used before, the oldest first; the new ones are added.
static func write(facts: Dictionary, said: Array) -> String:
	var closest: String = facts.closest
	var near := nearest(closest)
	var out: Array[String] = [_pick(VISIT.get(facts.place + str(facts.night), VISIT.any), said), _pick(CLOSE[near], said)]
	var rest: Array = []
	if facts.last:
		rest = MORE.last
	elif facts.tries >= 3:
		rest = MORE.again
	elif facts.left == 0:
		rest = MORE.none
	elif facts.dare and _fresh(MORE.dare, said):
		rest = MORE.dare
	else:
		# What was used tonight, but nothing that was told already while there is something new.
		for key: String in facts.used:
			if rest.is_empty() and WITH.has(key) and _fresh(WITH[key], said):
				rest = WITH[key]
		if rest.is_empty():
			rest = MORE.spare if facts.left >= 3 and _fresh(MORE.spare, said) else MORE.plain
	out.append(_pick(rest, said))
	var minutes := closest.get_slice("about ", 1).to_int() if near == "air" else 0
	for i in out.size():
		var line := out[i].format({"air": _number(minutes), "left": _number(facts.left), "tries": _number(facts.tries)})
		line = line.replace("were about one minutes", "was about one minute").replace("one minutes of it", "one minute of it")
		out[i] = line[0].to_upper() + line.substr(1)
	return " ".join(out)


static func _number(n: int) -> String:
	return NUMBERS[n] if n < NUMBERS.size() else str(n)


static func _fresh(list: Array, said: Array) -> bool:
	return list.any(func(l: String) -> bool: return not said.has(l))


## The first that was never said, or else the one that was said longest ago.
static func _pick(list: Array, said: Array) -> String:
	var best: String = list[0]
	var when := said.size()
	for l: String in list:
		var at := said.rfind(l)
		if at < when:
			when = at
			best = l
	said.erase(best)
	said.append(best)
	return best


## Which lines of CLOSE belong to what the rules said was the closest call.
static func nearest(closest: String) -> String:
	for part: Array in NEAR:
		if closest.contains(part[0]):
			return part[1]
	return "any"


## What was done to the place in the course of a night, the most telling first. Empty for work this does not know.
static func used(place: Place, evening: GameState, end: GameState) -> Array[String]:
	var out: Array[String] = []
	var more := func(t: int) -> int: return end.grid.count(t) - evening.grid.count(t)
	match place.id():
		"well":
			for k: Array in [[Sim.Tile.PIPE, "pipe"], [Sim.Tile.CLAY, "clay"], [Sim.Tile.BOARDS, "boards"]]:
				if more.call(k[0]) > 0:
					out.append(k[1])
			var dug: int = more.call(Sim.Tile.OPEN)
			if dug > 0:
				out.append("dig" if dug > 1 else "dig1")
		"barrel":
			var a := evening as BarrelState
			var b := end as BarrelState
			if b.hoses.count(1) > a.hoses.count(1):
				out.append("hose")
			if more.call(BarrelState.Tile.WALL) > 0:
				out.append("wall")
			if b.total_units() < a.total_units() and end.visit == 0:
				out.append("bail")
		"haystack":
			var a := evening as HaystackState
			var b := end as HaystackState
			if more.call(HaystackState.Tile.BOARD) > 0:
				out.append("board")
			if b.combed.count(1) > a.combed.count(1):
				out.append("comb")
			for i in b.stack.size():
				if b.stack[i] == 0 and b.grid[i] == HaystackState.Tile.HAY and not "decoy" in out:
					out.append("decoy")
			if b.loose.count(1) > a.loose.count(1):
				out.append("pull")
		"horse":
			for k: Array in [[HorseState.Tile.BRACE, "brace"], [HorseState.Tile.STONE, "stone"], [HorseState.Tile.STRAW, "straw"]]:
				if more.call(k[0]) > 0:
					out.append(k[1])
			if more.call(HorseState.Tile.OPEN) > 0 and evening.visit == end.visit: # what the road or the saw did is not their work
				out.append("cleared")
	if out.is_empty() and evening.visit == end.visit and Par.same_work(evening, end):
		out.append("nothing")
	return out
