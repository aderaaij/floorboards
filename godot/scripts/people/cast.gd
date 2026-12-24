class_name Cast
extends RefCounted
## Who comes at night. They all search by the same rules and see the same things; only their looks and habits differ.

const TALL := "tall"
const EAGER := "eager"
const SERGEANT := "sergeant"
const THIRSTY := "thirsty"
const CAREFUL := "careful"

## Who comes, by place and night, and for the nights with two patrols who comes the second time.
const NIGHTS := {
	"well": [[EAGER], [TALL], [CAREFUL], [SERGEANT], [TALL, EAGER]],
	"barrel": [[THIRSTY], [THIRSTY], [SERGEANT], [THIRSTY, CAREFUL]],
	"haystack": [[EAGER], [CAREFUL], [TALL], [SERGEANT, TALL]],
	"horse": [[TALL], [THIRSTY], [EAGER], [TALL, THIRSTY]], # the one with the lantern. Who else is there: HorseView.CREW
}
## In the duel the searcher has one of these: the barrel and the haystack are two patrols of the same night.
const DUEL := {"barrel": THIRSTY, "haystack": TALL}

# tall: his size. slouch, lean: how he carries himself. stride: the length of two steps. bounce, waddle, lift, arms, toes: how he
# walks. ways: what he does when nobody asks anything of him, the likeliest first.
const PEOPLE := {
	TALL: {"tall": 1.09, "coat": Color("56647c"), "cap": Color("39445a"), "scarf": Color("9aa9b0"), "skin": Color("c7a994"), "hair": Color("7d7a76"),
		"girth": 0.88, "hem": 0.25, "slouch": 0.26, "stride": 1.12, "bounce": 0.014, "waddle": 0.012, "lift": 0.045, "arms": 0.12, "toes": 0.12, "lids": 0.55,
		"ways": ["yawn", "rub", "watch", "yawn", "stretch", "scratch"]},
	EAGER: {"tall": 0.9, "coat": Color("66775f"), "cap": Color("46543f"), "scarf": Color("8b9a7f"), "skin": Color("d8ae93"), "hair": Color("8a5a3c"),
		"girth": 0.95, "hem": 0.4, "slouch": -0.04, "stride": 0.82, "bounce": 0.034, "waddle": 0.01, "lift": 0.1, "arms": 0.2, "toes": 0.05, "lids": 1.1,
		"ways": ["cap", "hop", "shoulder", "cap", "sneeze", "scratch"]},
	SERGEANT: {"tall": 1.0, "coat": Color("665b74"), "cap": Color("443c50"), "scarf": Color("5a5066"), "skin": Color("c99a84"), "hair": Color("4a4441"),
		"girth": 1.24, "hem": 0.31, "slouch": -0.1, "stride": 0.96, "bounce": 0.016, "waddle": 0.03, "lift": 0.06, "arms": 0.17, "toes": 0.3, "lids": 0.8,
		"ways": ["moustache", "belt", "watch", "moustache", "shoulder", "stretch"]},
	THIRSTY: {"tall": 0.96, "coat": Color("7a685c"), "cap": Color("54473f"), "scarf": Color("7d8c8a"), "skin": Color("d29d86"), "hair": Color("5d4a3a"),
		"girth": 1.12, "hem": 0.3, "slouch": 0.08, "stride": 0.86, "bounce": 0.02, "waddle": 0.045, "lift": 0.055, "arms": 0.15, "toes": 0.22, "lids": 0.7,
		"ways": ["sip", "hiccup", "scratch", "sip", "hiccup", "yawn"]},
	CAREFUL: {"tall": 1.0, "coat": Color("4f6d78"), "cap": Color("35505a"), "scarf": Color("b7bfb4"), "skin": Color("cfae98"), "hair": Color("37322f"),
		"girth": 0.94, "hem": 0.3, "slouch": 0.12, "stride": 0.9, "bounce": 0.012, "waddle": 0.008, "lift": 0.055, "arms": 0.1, "toes": 0.08, "lids": 0.95,
		"ways": ["glasses", "note", "shoulder", "glasses", "rub", "note"]},
}


static func who(place: String, night: int, visit := 0) -> String:
	var nights: Array = NIGHTS.get(place, [[TALL]])
	var those: Array = nights[clampi(night - 1, 0, nights.size() - 1)]
	return those[clampi(visit, 0, those.size() - 1)]
