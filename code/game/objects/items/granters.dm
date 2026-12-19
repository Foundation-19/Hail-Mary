///books that teach things (intrinsic actions like bar flinging, spells like fireball or smoke, or martial arts)///

/obj/item/book/granter
	due_date = 0 // Game time in deciseconds
	unique = 1   // 0  Normal book, 1  Should not be treated as normal book, unable to be copied, unable to be modified
	var/list/remarks = list() //things to read about while learning.
	var/pages_to_mastery = 3 //Essentially controls how long a mob must keep the book in his hand to actually successfully learn
	var/reading = FALSE //sanity
	var/oneuse = TRUE //default this is true, but admins can var this to 0 if we wanna all have a pass around of the rod form book
	var/used = FALSE //only really matters if oneuse but it might be nice to know if someone's used it for admin investigations perhaps
	var/select = FALSE
	var/time_per_page = 5 SECONDS

/obj/item/book/granter/proc/turn_page(mob/user)
	playsound(user, pick('sound/effects/pageturn1.ogg','sound/effects/pageturn2.ogg','sound/effects/pageturn3.ogg'), 30, 1)
	if(do_after(user,50, TRUE, user))
		if(remarks.len)
			to_chat(user, span_notice("[pick(remarks)]"))
		else
			to_chat(user, span_notice("You keep reading..."))
		return TRUE
	return FALSE

/obj/item/book/granter/proc/recoil(mob/user) //nothing so some books can just return

/obj/item/book/granter/proc/already_known(mob/user)
	return FALSE

/obj/item/book/granter/proc/on_reading_start(mob/user)
	to_chat(user, span_notice("You start reading [name]..."))

/obj/item/book/granter/proc/on_reading_stopped(mob/user)
	to_chat(user, span_notice("You stop reading..."))

/obj/item/book/granter/proc/on_reading_finished(mob/user)
	to_chat(user, span_notice("You finish reading [name]!"))

/obj/item/book/granter/proc/onlearned(mob/user)
	used = TRUE


/obj/item/book/granter/attack_self(mob/user)
	//if(user.special_i<5&&!istype(src,/obj/item/book/granter/trait/selection))//SPECIAL Integration
	//	to_chat(user, span_warning("You feel like you are too stupid to understand this."))
	//	return
	if(reading)
		to_chat(user, span_warning("You're already reading this!"))
		return FALSE
	if(already_known(user))
		return FALSE
	if(used && oneuse)
		recoil(user)
	else
		on_reading_start(user)
		reading = TRUE
		for(var/i in 1 to pages_to_mastery)
			if(!turn_page(user))
				on_reading_stopped()
				reading = FALSE
				return
		if(do_after(user, time_per_page, TRUE, user))
			on_reading_finished(user)
		reading = FALSE
	return TRUE
///TRAITS///

/obj/item/book/granter/trait
	var/granted_trait
	var/traitname = "being cool"
	var/list/crafting_recipe_types = list()
	//If set, this book's granted_trait overlaps with a Wasteland Perk family's rank quirks (see
	//the ranked skill books below). Once the reader already holds a rank in that family (from a
	//quirk picked at chargen or earned from a dedicated rank book), further reads defer entirely
	//to the ranked progression instead of just refusing with "you already know this".
	var/list/rank_quirks = list()

/obj/item/book/granter/trait/proc/get_current_rank(mob/living/user)
	for(var/i in length(rank_quirks) to 1 step -1)
		if(user.has_quirk(rank_quirks[i]))
			return i
	return 0

/obj/item/book/granter/trait/proc/meets_next_rank_special(mob/living/user)
	var/next_rank = get_current_rank(user) + 1
	if(next_rank > length(rank_quirks))
		return TRUE
	var/datum/quirk/next_path = rank_quirks[next_rank]
	var/stat_name = initial(next_path.required_special_stat)
	var/stat_name_2 = initial(next_path.required_special_stat_2)
	if((!stat_name || user.vars[stat_name] >= initial(next_path.required_special_value)) && (!stat_name_2 || user.vars[stat_name_2] >= initial(next_path.required_special_value_2)))
		return TRUE
	var/req_text = "[initial(next_path.required_special_name)] [initial(next_path.required_special_value)]"
	if(stat_name_2)
		req_text += " and [initial(next_path.required_special_name_2)] [initial(next_path.required_special_value_2)]"
	to_chat(user, span_warning("You can't make sense of this - you'd need [req_text] or better to learn the next level of [traitname]."))
	return FALSE

/obj/item/book/granter/trait/proc/rank_already_known(mob/user)
	if(!isliving(user) || !length(rank_quirks))
		return TRUE
	var/mob/living/L = user
	if(get_current_rank(L) >= length(rank_quirks))
		to_chat(user, span_notice("You already know everything this book could teach you about [traitname]."))
		return TRUE
	if(!meets_next_rank_special(L))
		return TRUE
	var/conflict = SSquirks.get_conflicting_quirk(L, rank_quirks[get_current_rank(L) + 1])
	if(conflict)
		to_chat(user, span_warning("This runs against everything your [conflict] has taught your body. You can't make it stick."))
		return TRUE
	var/next_name = SSquirks.quirk_name_by_path(rank_quirks[get_current_rank(L) + 1])
	var/list/owned = list()
	for(var/datum/quirk/held in L.roundstart_quirks)
		owned += held.name
	if(!SSquirks.prereqs_met(owned, next_name))
		to_chat(user, span_warning("You lack the grounding to follow this - you'd need [SSquirks.prereq_text(next_name)] first."))
		return TRUE
	return FALSE

/obj/item/book/granter/trait/proc/rank_on_reading_finished(mob/user)
	if(!isliving(user))
		return
	var/mob/living/L = user
	if(!meets_next_rank_special(L))
		return
	var/current = get_current_rank(L)
	var/next_rank = current + 1
	if(current > 0)
		L.remove_quirk(rank_quirks[current])
	L.add_quirk(rank_quirks[next_rank], TRUE)
	to_chat(user, span_notice("You feel like you've got a good handle on [traitname]! (Rank [next_rank]/[length(rank_quirks)])"))
	onlearned(user)

/obj/item/book/granter/trait/already_known(mob/user)
	if(length(rank_quirks) && isliving(user) && get_current_rank(user))
		return rank_already_known(user)
	if(!granted_trait)
		return TRUE
	if(HAS_TRAIT(user, granted_trait))
		to_chat(user, "<span class ='notice'>You already have all the insight you need about [traitname].")
		return TRUE
	return FALSE

/obj/item/book/granter/trait/on_reading_start(mob/user)
	to_chat(user, span_notice("You start reading about [traitname]..."))

/obj/item/book/granter/trait/on_reading_finished(mob/user)
	if(length(rank_quirks) && isliving(user) && get_current_rank(user))
		rank_on_reading_finished(user)
		return
	. = ..()
	to_chat(user, span_notice("You feel like you've got a good handle on [traitname]!"))
	ADD_TRAIT(user, granted_trait, BOOK_TRAIT)
	if(!user.mind)
		return
	for(var/crafting_recipe_type in crafting_recipe_types)
		var/datum/crafting_recipe/R = crafting_recipe_type
		user.mind.teach_crafting_recipe(crafting_recipe_type)
		to_chat(user,span_notice("You learned how to make [initial(R.name)]."))
	onlearned(user)

/obj/item/book/granter/trait/rifleman
	name = "The Neo-Russian Rifleman\'s Primer"
	desc = "A book with stains of vodka and...blood? The back is hard to read, but says something about bolt-actions. Or pump-actions. Both, maybe."
	oneuse = TRUE
	granted_trait = TRAIT_FAST_PUMP
	traitname = "riflery"
	icon_state = "book1"
	remarks = list("One smooth motion...", "Palm the bolt...", "Push up, rotate back, push forward, down...", "Don't slap yourself with the bolt...", "Wait, what's this about pumping?", "Who just scribbled \"Z\" and \"LMB\" on this page?")

/obj/item/book/granter/trait/lockpicking
	name = "Confidential: The Art of the Open Door"
	desc = "A slim, dog-eared manual with no author listed. Chapters cover pin-tumbler theory, tension control, and reading binding order by feel. Someone has underlined the words 'patience' and 'don\'t rush' in every chapter."
	oneuse = TRUE
	granted_trait = TRAIT_LOCKPICKING
	traitname = "lockpicking"
	icon_state = "book2"
	remarks = list(
		"Single-pin picking: apply light tension, find the binding pin...",
		"The binding pin is the one the cylinder is pressing on hardest...",
		"Set it, move to the next. Don\'t rush — the cylinder remembers...",
		"False sets feel almost right. Trust the feedback, not the click...",
		"If it jams, you pushed too fast. The pick is now your enemy...",
		"The last pin drops and something clicks. That\'s the feeling."
	)

///RANKED WASTELAND PERK SKILL BOOKS///
//Each copy of one of these books bumps the reader's rank in a Wasteland Perk family (Gun Nut,
//Science!, Chemist, Demolition Expert) up by exactly one, replacing their current rank quirk
//with the next one via add_quirk()/remove_quirk() (bypassing the Perk Point economy entirely -
//these are found/earned in the world, not bought at chargen). Reading one with no prior rank
//grants Rank I for free. Reading one at the family's max rank says so and does nothing.

/obj/item/book/granter/trait/rank/already_known(mob/user)
	return rank_already_known(user)

/obj/item/book/granter/trait/rank/on_reading_start(mob/user)
	to_chat(user, span_notice("You start reading about [traitname]..."))

/obj/item/book/granter/trait/rank/on_reading_finished(mob/user)
	rank_on_reading_finished(user)

/obj/item/book/granter/trait/rank/gunnut
	name = "Guns and Bullets"
	desc = "A well-worn gun enthusiast magazine. Dog-eared pages cover everything from basic gunsmithing to advanced modifications."
	oneuse = TRUE
	traitname = "gunsmithing"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/gunsmith_rank1, /datum/quirk/gunsmith_rank2, /datum/quirk/gunsmith_rank3)
	remarks = list("Headspace and timing...", "A good gunsmith never blames his tools, but checks them twice...", "Scrap steel makes for a fine receiver, if you know how to work it...", "Threading a barrel for a suppressor takes a steady hand...", "The breakdown diagrams in the back are worth the price alone.")

/obj/item/book/granter/trait/rank/science
	name = "Nikola Tesla and You"
	desc = "A pre-war science comic, oddly engaging for something ostensibly about electrical engineering. Later chapters get surprisingly technical."
	oneuse = TRUE
	traitname = "pre-war technology"
	icon_state = "book2"
	rank_quirks = list(/datum/quirk/technophreak_rank1, /datum/quirk/technophreak_rank2, /datum/quirk/technophreak_rank3)
	remarks = list("Tesla grins knowingly from every panel...", "Capacitor arrays explained in surprisingly plain terms...", "A full schematic of an energy cell, helpfully labeled...", "The appendix covers servo motor calibration in exhaustive detail...", "Somehow this comic book taught me more than four years of pre-war college.")

/obj/item/book/granter/trait/rank/chemist
	name = "The Chemist's Companion"
	desc = "A battered chemistry reference, its cover held together with tape. Someone has scrawled extensive margin notes about makeshift lab equipment."
	oneuse = TRUE
	traitname = "chemistry"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/chemwhiz_rank1, /datum/quirk/chemwhiz_rank2, /datum/quirk/chemwhiz_rank3)
	remarks = list("Stabilizing a compound is half the battle...", "Reagent purity matters more than people think...", "The margin notes argue passionately about reaction temperatures...", "A whole chapter on synthesizing stimulants from scrap chemicals...", "The last page just says 'measure twice, mix once.'")

/obj/item/book/granter/trait/rank/demolitions
	name = "Duck and Cover!"
	desc = "A cheerfully illustrated civil defense pamphlet that, between the propaganda cartoons, contains an unsettling amount of real demolitions theory."
	oneuse = TRUE
	traitname = "demolitions"
	icon_state = "book2"
	rank_quirks = list(/datum/quirk/explosive_crafting_rank1, /datum/quirk/explosive_crafting_rank2, /datum/quirk/explosive_crafting_rank3)
	remarks = list("Bertie the Turtle demonstrates proper blast radius awareness...", "A disturbingly detailed diagram of a frag charge...", "Timing fuses: an art, not a science, the pamphlet insists...", "The chapter on incendiary mixtures has clearly been read many times...", "Remember kids: duck, cover, and always account for shrapnel spread!")

/obj/item/book/granter/trait/rank/bigleagues
	name = "The Slugger's Digest"
	desc = "A pulpy sports magazine devoted entirely to beating things with blunt objects. Surprisingly thorough on swing mechanics."
	oneuse = TRUE
	traitname = "hitting things with melee weapons"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/bigleagues_rank1, /datum/quirk/bigleagues_rank2, /datum/quirk/bigleagues_rank3)
	remarks = list("Keep your eye on the target, not the bat...", "A full swing telegraphs - sometimes a short chop is smarter...", "Grip strength matters more than arm strength...", "The back pages are just advertisements for 'Grognak' serials.")

/obj/item/book/granter/trait/rank/ironfist
	name = "Brawler's Guide to Fisticuffs"
	desc = "An advanced manual on fistfighting. It has pictures, too!"
	oneuse = TRUE
	traitname = "punching"
	icon_state = "book2"
	rank_quirks = list(/datum/quirk/ironfist_rank1, /datum/quirk/ironfist_rank2, /datum/quirk/ironfist_rank3)
	remarks = list("Keep your fists up...", "Don't clench your thumb in your fist, or you might break it...", "Turn into your punch, and put your body weight behind it...", "Footwork is everything, make sure to step into your punches...", "Aim for their jaw for an easy K-O...")

/obj/item/book/granter/trait/rank/lifegiver
	name = "Vault-Tec Official Wellness Guide"
	desc = "A cheerful pre-war pamphlet on healthy living. Several pages are stained, but the exercises still seem legible."
	oneuse = TRUE
	traitname = "wellness"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/lifegiver_rank1, /datum/quirk/lifegiver_rank2, /datum/quirk/lifegiver_rank3)
	remarks = list("A balanced diet means more than just eating a balanced ration bar...", "Stretch every morning, even in a crater...", "The breathing exercises in chapter 3 are surprisingly effective...", "Vault-Tec: preparing you for the future, whether you like it or not!")

/obj/item/book/granter/trait/rank/trekker
	name = "The Long Walk: A Wanderer's Companion"
	desc = "A hand-copied guide on surviving long treks across the wasteland, clearly passed between many owners."
	oneuse = TRUE
	traitname = "trekking"
	icon_state = "book2"
	rank_quirks = list(/datum/quirk/trekker_rank1, /datum/quirk/trekker_rank2)
	remarks = list("Pace yourself - a wanderer who sprints everywhere burns out fast...", "Reading terrain saves more energy than any boot ever will...", "Rest before you're tired, not after...", "The last chapter is just a hand-drawn map, mostly worn away.")

/obj/item/book/granter/trait/rank/radresist
	name = "Atomic Health Monthly"
	desc = "A pre-war pulp magazine about 'the miracle of the atom.' Most of the health claims are nonsense, but the chapters on shielding and decontamination hold up."
	oneuse = TRUE
	traitname = "radiation resistance"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/radresist_rank1, /datum/quirk/radresist_rank2, /datum/quirk/radresist_rank3)
	remarks = list("A cheerful cartoon atom insists radiation is good for the complexion...", "The chapter on lead shielding thicknesses is oddly precise...", "Rotating stock in a well-sealed cellar can halve your exposure, the magazine claims...", "A full-page ad for 'Rad-Tox' tonic promises to cure anything...", "The last chapter is a surprisingly sober breakdown of decontamination procedure.")

/obj/item/book/granter/trait/rank/sneak
	name = "Quiet Company: A Scout's Handbook"
	desc = "A handwritten scouting manual on moving unseen and unheard, its pages soft from handling."
	oneuse = TRUE
	traitname = "sneaking"
	icon_state = "book2"
	rank_quirks = list(/datum/quirk/sneak_rank1, /datum/quirk/sneak_rank2)
	remarks = list("Roll your foot heel-to-toe, never flat...", "Watch the ground ahead, not your feet...", "A loose floorboard is worse than any guard dog...", "The last page is just a crude sketch of someone flattened against a wall.")

/obj/item/book/granter/trait/rank/greenthumb
	name = "The Dirt Under Your Nails"
	desc = "A grubby, sun-faded gardening almanac, its margins full of notes on soil, seed saving and the knack of knowing when a plant is ready."
	oneuse = TRUE
	traitname = "farming"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/green_thumb)
	remarks = list("Squeeze the soil: if it holds together and then crumbles, it's ready...", "Save seeds from your best plants, not your biggest...", "Compost everything that was ever alive and isn't a meat pie...", "A ripe plant tells you when it's ready, if you pay attention...", "The last page is a hand-drawn calendar, every square annotated with weather and yield.")

/obj/item/book/granter/trait/rank/strongback
	name = "Pack Mule's Pocket Guide"
	desc = "A battered little pamphlet on load distribution and pack rigging, clearly written by someone who hauled a lot of scrap for a living."
	oneuse = TRUE
	traitname = "load bearing"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/strongback_rank1, /datum/quirk/strongback_rank2)
	remarks = list("Cinch the straps high and tight, never let a bag swing loose...", "Heavy items go closest to your spine, not your hips...", "A well-packed bag is worth more than a stronger back, but both help...", "The last page is just a diagram of someone buried under scrap metal, with a caption reading 'DON'T'.")

/obj/item/book/granter/trait/rank/nuclearphysicist
	name = "Fission Theory for the Layman"
	desc = "A dense pre-war textbook on fusion cell efficiency. Most of it is over your head, but a few chapters are annotated with surprisingly practical shortcuts."
	oneuse = TRUE
	traitname = "fusion core efficiency"
	icon_state = "book2"
	rank_quirks = list(/datum/quirk/nuclear_physicist_rank1, /datum/quirk/nuclear_physicist_rank2)
	remarks = list("A margin note reads 'bleed the core slow, not fast'...", "The diagrams on cell regulation are hand-corrected in red pen...", "A whole chapter is devoted to why Vault-Tec's official figures are wrong...", "The last page is a crude hand-drawn chart comparing core lifespans.")

/obj/item/book/granter/trait/rank/toughness
	name = "Taking It on the Chin"
	desc = "A battered self-help pamphlet for brawlers and bounty hunters on how to absorb punishment."
	oneuse = TRUE
	traitname = "toughness"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/toughness_rank1, /datum/quirk/modular/toughness_rank2, /datum/quirk/modular/toughness_rank3)
	remarks = list("Tense the abs before impact...", "Roll with the hit, don't fight it...", "Scar tissue is just armor you grew yourself...", "A diagram shows exactly where not to get stabbed.")

/obj/item/book/granter/trait/rank/actionboy
	name = "Pep Talk Weekly"
	desc = "A stack of pre-war fitness magazines full of tips for stamina and quick recovery."
	oneuse = TRUE
	traitname = "stamina and recovery"
	icon_state = "book2"
	rank_quirks = list(/datum/quirk/modular/actionboy_rank1, /datum/quirk/modular/actionboy_rank2, /datum/quirk/modular/actionboy_rank3)
	remarks = list("Breathe in for four, out for six...", "Never stop moving between sets...", "Hydration is half the battle...", "The interval-training charts are surprisingly detailed.")

/obj/item/book/granter/trait/rank/survivalist
	name = "Wasteland Survival Guide"
	desc = "A thumbed-through field guide to rationing food, reading the weather, and not dying out in the sticks."
	oneuse = TRUE
	traitname = "wasteland survival"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/survivalist_rank1, /datum/quirk/modular/survivalist_rank2, /datum/quirk/modular/survivalist_rank3)
	remarks = list("Eat before you're hungry, drink before you're thirsty...", "Layers, always layers...", "Never trust a puddle...", "A hand-drawn map marks every shady spot in the region.")

/obj/item/book/granter/trait/rank/silentrun
	name = "Light on Your Feet"
	desc = "A grubby courier's pamphlet on running without announcing yourself to the whole wasteland."
	oneuse = TRUE
	traitname = "quiet running"
	icon_state = "book2"
	rank_quirks = list(/datum/quirk/modular/silentrun_rank1, /datum/quirk/modular/silentrun_rank2, /datum/quirk/modular/silentrun_rank3)
	remarks = list("Land on the ball of the foot, not the heel...", "Keep your gear tied down so it doesn't rattle...", "Short strides, long breaths...", "The last page is a sketch of a courier outrunning a very annoyed dog.")

/obj/item/book/granter/trait/rank/fixit
	name = "Handyman's Almanac"
	desc = "A grease-stained almanac of shortcuts for fixing, building and jury-rigging nearly anything."
	oneuse = TRUE
	traitname = "fixing things"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/fixit_rank1, /datum/quirk/modular/fixit_rank2, /datum/quirk/modular/fixit_rank3)
	remarks = list("Right tool, right job, half the time...", "Label every screw bin, thank yourself later...", "Duct tape solves everything except bad planning...", "The margins are full of someone's cheerful repair notes.")

/obj/item/book/granter/trait/rank/leadbelly
	name = "Eating Rust and Other Survival Tips"
	desc = "A dog-eared guide to what you can safely eat and drink out in the wastes, and what you can't but will anyway."
	oneuse = TRUE
	traitname = "iron stomachs"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/leadbelly_rank1, /datum/quirk/modular/leadbelly_rank2, /datum/quirk/modular/leadbelly_rank3)
	remarks = list("Boil it twice, then boil it again...", "If the can bulges, the can wins...", "Small bites, big grudges...", "The last chapter is a recipe for something that should not be a recipe.")

/obj/item/book/granter/trait/rank/fortunefinder
	name = "Lucky Breaks and How to Make Them"
	desc = "A scavenger's memoir about always showing up just before someone else got there."
	oneuse = TRUE
	traitname = "finding fortune"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/fortune_finder_rank1, /datum/quirk/modular/fortune_finder_rank2, /datum/quirk/modular/fortune_finder_rank3)
	remarks = list("Always check the bottom of the pile...", "Luck is mostly showing up...", "The shiny thing is usually the trap...", "A folded page marks someone's very lucky find.")

/obj/item/book/granter/trait/rank/scrounger
	name = "Waste Not: A Scrounger's Handbook"
	desc = "Practical advice on getting a second helping out of every pile of junk."
	oneuse = TRUE
	traitname = "scrounging"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/scrounger_rank1, /datum/quirk/modular/scrounger_rank2, /datum/quirk/modular/scrounger_rank3)
	remarks = list("Dig past the first layer...", "Every pile has a hidden second layer...", "Cartridges roll, look under things...", "The back cover lists dozens of places to look.")

/obj/item/book/granter/trait/rank/trader
	name = "The Art of the Haggle"
	desc = "A worn merchant's guide to talking prices down."
	oneuse = TRUE
	traitname = "haggling"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/trader_rank1, /datum/quirk/modular/trader_rank2)
	remarks = list("Never accept the first price...", "Act uninterested, always...", "Silence is the best counteroffer...", "Someone has scribbled 'works on vending machines too' in the margin.")

/obj/item/book/granter/trait/rank/leader
	name = "Lead from the Front"
	desc = "A dog-eared field guide on keeping a group together when things go bad."
	oneuse = TRUE
	traitname = "leadership"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/leader_rank1, /datum/quirk/modular/leader_rank2)
	remarks = list("Say where you're going before you go...", "Never ask anyone to do what you won't...", "Know who is tired before they say it...", "A margin note reads 'works best with a party aura'.")

/obj/item/book/granter/trait/rank/sniper
	name = "Long Shots: A Marksman's Primer"
	desc = "A field manual on breath control, windage and patience."
	oneuse = TRUE
	traitname = "sniping"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/sniper_rank1, /datum/quirk/modular/sniper_rank2)
	remarks = list("Exhale halfway, then hold...", "Never chase the wobble...", "Squeeze, don't pull...", "The last page is a hand-drawn range card.")

/obj/item/book/granter/trait/rank/commando
	name = "Controlled Bursts"
	desc = "An infantry pamphlet on keeping automatic fire on target."
	oneuse = TRUE
	traitname = "automatic fire"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/commando_rank1, /datum/quirk/modular/commando_rank2)
	remarks = list("Short bursts, always...", "Lean into the gun...", "Walk the rounds on target...", "Someone has underlined 'ammo is not infinite'.")

/obj/item/book/granter/trait/rank/gunslinger
	name = "Fast Hands, Faster Triggers"
	desc = "A dime-novel gunfighter's guide to one-handed shooting."
	oneuse = TRUE
	traitname = "gunslinging"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/gunslinger_rank1, /datum/quirk/modular/gunslinger_rank2)
	remarks = list("Never look at the gun, look at the man...", "Smooth is fast...", "Thumb the hammer, ease the trigger...", "The cover shows a duel at high noon.")

/obj/item/book/granter/trait/rank/heavygunner
	name = "Heavy Weapons Handling"
	desc = "A grimy army manual on carrying and firing the big guns."
	oneuse = TRUE
	traitname = "heavy weapons"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/heavy_gunner_rank1, /datum/quirk/modular/heavy_gunner_rank2)
	remarks = list("Brace the weight, don't fight it...", "Let the gun do the work...", "Feed the belt clean...", "Grease stains cover half the diagrams.")

/obj/item/book/granter/trait/rank/blademaster
	name = "The Edge and the Hand"
	desc = "A treatise on cutting weapons, from machetes to katanas."
	oneuse = TRUE
	traitname = "bladework"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/blademaster_rank1, /datum/quirk/modular/blademaster_rank2, /datum/quirk/modular/blademaster_rank3)
	remarks = list("Cut through, don't chop...", "The edge does the work...", "Keep your wrist loose...", "Sketches of stances fill the margins.")

/obj/item/book/granter/trait/rank/brawler
	name = "Knuckles and Elbows"
	desc = "A battered guide to dirty, effective unarmed fighting."
	oneuse = TRUE
	traitname = "brawling"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/brawler_rank1, /datum/quirk/modular/brawler_rank2, /datum/quirk/modular/brawler_rank3)
	remarks = list("Hit with your hips, not your arm...", "Aim past the target...", "Protect your jaw...", "A ring of old blood stains the cover.")

/obj/item/book/granter/trait/rank/dodger
	name = "Not Where You Aimed"
	desc = "A street fighter's notes on slipping blows."
	oneuse = TRUE
	traitname = "dodging"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/dodger_rank1, /datum/quirk/modular/dodger_rank2)
	remarks = list("Watch the shoulders, not the fist...", "Move off the line...", "Stay light on your feet...", "Several pages are stained with someone's blood.")

/obj/item/book/granter/trait/rank/awareness
	name = "Eyes Open, Mouth Shut"
	desc = "A survival guide to noticing what's wrong before it goes wrong."
	oneuse = TRUE
	traitname = "awareness"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/awareness_rank1, /datum/quirk/modular/awareness_rank2, /datum/quirk/modular/awareness_rank3)
	remarks = list("Look for the thing that doesn't belong...", "Disturbed dirt means something below...", "Trust the hairs on your neck...", "A pressed flower marks a page on tripwires.")

/obj/item/book/granter/trait/rank/scout
	name = "Reading the Wastes"
	desc = "A ranger's field notes on watching and tracking from afar."
	oneuse = TRUE
	traitname = "scouting"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/scout_rank1, /datum/quirk/modular/scout_rank2, /datum/quirk/modular/scout_rank3)
	remarks = list("Take the high ground first...", "Tracks tell you everything...", "Watch the horizon, not the road...", "Hand-drawn maps fill the endpapers.")

/obj/item/book/granter/trait/rank/shadow
	name = "Walk in Shadow"
	desc = "A thin pamphlet on moving unseen and unheard."
	oneuse = TRUE
	traitname = "shadow work"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/shadow_rank1, /datum/quirk/modular/shadow_rank2)
	remarks = list("Heel to toe, always...", "Stay where the light isn't...", "Breathe with the wind...", "The last page is blank except for a single word: patience.")

/obj/item/book/granter/trait/rank/medic
	name = "Wasteland Field Medicine"
	desc = "A battered handbook on treating wounds with whatever is on hand."
	oneuse = TRUE
	traitname = "medicine"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/medic_rank1, /datum/quirk/modular/medic_rank2, /datum/quirk/modular/medic_rank3)
	remarks = list("Pressure first, then cleanliness...", "Keep the patient talking...", "Don't pull the shrapnel yet...", "Coffee rings and dried blood mark the pages.")

/obj/item/book/granter/trait/rank/healer
	name = "Principles of Surgical Practice"
	desc = "A pre-war surgical textbook, remarkably intact."
	oneuse = TRUE
	traitname = "surgery"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/healer_rank1, /datum/quirk/modular/healer_rank2)
	remarks = list("Cut once, cut clean...", "Know the anatomy before the incision...", "Sterility is half the surgery...", "Diagrams of organs fill the margins.")

/obj/item/book/granter/trait/rank/mad_scientist
	name = "Mad Science Weekly"
	desc = "A stack of lurid pulp issues full of improbable gadgets."
	oneuse = TRUE
	traitname = "mad science"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/mad_scientist_rank1, /datum/quirk/modular/mad_scientist_rank2)
	remarks = list("It will work if you believe...", "More power, always more power...", "Never label the green bottle...", "Scorch marks run along the spine.")

/obj/item/book/granter/trait/rank/robotics_expert
	name = "Robotics Maintenance Compendium"
	desc = "A technical manual on robot internals and salvage."
	oneuse = TRUE
	traitname = "robotics"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/robotics_expert_rank1, /datum/quirk/modular/robotics_expert_rank2)
	remarks = list("The motivator is rarely the problem...", "Mind the capacitors...", "Salvage the servos first...", "Greasy fingerprints cover every page.")

/obj/item/book/granter/trait/rank/more_criticals
	name = "Anatomy for the Armed"
	desc = "A grim field guide to where a bullet or blade does the most harm."
	oneuse = TRUE
	traitname = "finding weak points"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/more_criticals_rank1, /datum/quirk/modular/more_criticals_rank2, /datum/quirk/modular/more_criticals_rank3)
	remarks = list("The throat, the eye, the gap in the plate...", "Everyone drops their guard when they think they've won...", "Don't aim for the center, aim for what's behind it...", "Dark stains cover the diagrams.")

//Single-perk Luck books: the same rank-book machinery with a one-entry rank list, so the SPECIAL lock still applies.
/obj/item/book/granter/trait/rank/lucky_pins
	name = "Pins and Needles"
	desc = "A locksmith's pocket notebook, with a lot of notes on not snapping your pins."
	oneuse = TRUE
	traitname = "careful lockpicking"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/lucky_pins)
	remarks = list("Light touch, slow turn...", "A pin bends before it breaks, listen for it...", "Never force a stubborn lock, ask it nicely...", "A few bent pins are taped to the back cover.")

/obj/item/book/granter/trait/rank/jackpot
	name = "House Always Wins (Except When It Doesn't)"
	desc = "A casino regular's tell-all about the one-armed bandits."
	oneuse = TRUE
	traitname = "slot machines"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/jackpot)
	remarks = list("Never walk away from a machine that's warming up...", "Quit while you're ahead, and then don't...", "Three of a kind is a promise, not a guarantee...", "Coffee rings circle a list of lucky numbers.")

/obj/item/book/granter/trait/rank/hot_streak
	name = "Riding the Streak"
	desc = "A gambler's journal on pushing your luck without losing your shirt."
	oneuse = TRUE
	traitname = "hot streaks"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/hot_streak)
	remarks = list("When the terminal blinks, you blink back...", "A wrong guess is only wrong if you let it be...", "Confidence is a currency...", "The last page just says 'again'.")

/obj/item/book/granter/trait/rank/lucky_break
	name = "Reliable Arms"
	desc = "A rumpled armorer's pamphlet on why some guns never let their owners down."
	oneuse = TRUE
	traitname = "reliable weapons"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/lucky_break)
	remarks = list("Clean it, then trust it...", "A jam is a conversation you didn't want to have...", "Every gun has a mood...", "Oil stains cover half the diagrams.")

/obj/item/book/granter/trait/rank/second_wind
	name = "Nine Lives, More or Less"
	desc = "A collection of survivors' stories that all end the same way: against all odds."
	oneuse = TRUE
	traitname = "cheating death"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/second_wind)
	remarks = list("They said he was gone, he disagreed...", "One more breath, always one more...", "Fortune favours those who refuse to quit...", "Someone has written 'don't push it' in the margin.")

/obj/item/book/granter/trait/rank/lucky_catch
	name = "The Patient Angler"
	desc = "A fisherman's diary, mostly about the one that didn't get away."
	oneuse = TRUE
	traitname = "lucky fishing"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/lucky_catch)
	remarks = list("The fish bite when they're ready...", "Still water, still hands...", "Sometimes two for the price of one...", "A fish scale is pressed between the pages.")

/obj/item/book/granter/trait/rank/vein_finder
	name = "Reading the Rock"
	desc = "A prospector's handbook on spotting where the good ore hides."
	oneuse = TRUE
	traitname = "finding ore veins"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/vein_finder)
	remarks = list("A crack in the stone is a door...", "Ore likes company, look around it...", "Strike once, strike true...", "Dust coats every page.")

/obj/item/book/granter/trait/rank/gamblers_eye
	name = "Loaded Odds"
	desc = "A dice-hustler's guide to making the numbers behave."
	oneuse = TRUE
	traitname = "dice"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/gamblers_eye)
	remarks = list("Watch the hand, never the dice...", "Roll like you mean it...", "Every table has a rhythm...", "A pair of worn dice are taped inside the cover.")

/obj/item/book/granter/trait/rank/wild_card
	name = "The Unexpected Move"
	desc = "A brawler's treatise on doing the one thing nobody saw coming."
	oneuse = TRUE
	traitname = "wild cards"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/wild_card)
	remarks = list("Never fight the same way twice...", "A good hit makes room for a better one...", "When they're reeling, improvise...", "The margins are full of scribbled diagrams.")

/obj/item/book/granter/trait/rank/redline
	name = "Engines Don't Care About Warranties"
	desc = "A backyard mechanic's dog-eared notes on squeezing one more mile out of anything with a motor."
	oneuse = TRUE
	traitname = "redlining machinery"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/redline)
	remarks = list("A dry tank still has a few good swings left in it...", "The gauge on the dash is a suggestion, not a law...", "Run it hot, just know when to let go of the trigger...", "Grease-stained pages end mid-sentence.")

/obj/item/book/granter/trait/rank/efficient_builder
	name = "Waste Not"
	desc = "A settlement scrapper's notebook on getting a wall out of half the lumber everyone else uses."
	oneuse = TRUE
	traitname = "efficient building"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/efficient_builder)
	remarks = list("Measure twice, waste nothing...", "Every offcut is a future repair...", "A joint done right needs less to hold it...", "Sketches crowd every margin.")

/obj/item/book/granter/trait/rank/fleet_footed
	name = "Light on Your Feet"
	desc = "A courier's pamphlet on staying quick over long, ugly ground. The spine is cracked from being carried everywhere."
	oneuse = TRUE
	traitname = "moving fast"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/fleet_footed)
	remarks = list("Don't stomp, roll through the step...", "Weight on the balls of the feet, always...", "A runner who stops to look back gets caught...", "Someone has drawn footprints along every margin.")

/obj/item/book/granter/trait/rank/adrenal_kill
	name = "Blood Up"
	desc = "A raider's crude field notes on turning a fresh kill into a second wind."
	oneuse = TRUE
	traitname = "killing rush"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/adrenal_kill)
	remarks = list("The first one drops, the rest feel slower...", "Don't think, keep moving...", "Stand over a kill and you're already behind...", "The pages are stained brown at the edges.")

/obj/item/book/granter/trait/rank/hunters_pursuit
	name = "Never Let Them Run"
	desc = "A slaver-hunter's guide to closing on wounded prey before it finds cover."
	oneuse = TRUE
	traitname = "hunting down the wounded"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/hunters_pursuit)
	remarks = list("A bleeding target slows. Be there when it does...", "Read the stumble, then take the step...", "Wounded things run in straight lines...", "A tally of marks is scratched inside the cover.")

/obj/item/book/granter/trait/rank/shock_value
	name = "The Look of a Madman"
	desc = "A brawler's treatise on putting the fear of God into whoever is standing in front of you."
	oneuse = TRUE
	traitname = "intimidation"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/shock_value)
	remarks = list("Fear is a weapon that never needs reloading...", "Hit loud, hit first, keep hitting...", "A man who flinches has already lost...", "Margin notes: 'worked on the raiders, didn't work on the brahmin.'")

/obj/item/book/granter/trait/rank/shoulder_check
	name = "Through the Crowd"
	desc = "A gang enforcer's handbook on using your whole body to move people who don't want to be moved."
	oneuse = TRUE
	traitname = "shoulder charging"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/shoulder_check)
	remarks = list("Lead with the shoulder, never the head...", "Momentum is a weapon, spend it wisely...", "Hit them while they're stepping back...", "A bruised-up diagram shows exactly where to hit.")

/obj/item/book/granter/trait/rank/entomologist
	name = "Know Your Bugs"
	desc = "A pest hunter's field guide to the wasteland's insects, annotated with exactly where each one is soft."
	oneuse = TRUE
	traitname = "insect anatomy"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/entomologist, /datum/quirk/modular/entomologist/rank_two)
	remarks = list("Every carapace has a seam, and the seam is always in the same place...", "A roach is mostly armor over very little...", "Scorpions favour the tail, so aim for the joint behind it...", "Pressed wings are taped in the margins.")

/obj/item/book/granter/trait/rank/ferocious_loyalty
	name = "Nobody Gets Left Behind"
	desc = "A mercenary company's creed on fighting hardest when your friends are watching."
	oneuse = TRUE
	traitname = "fighting for your friends"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/ferocious_loyalty)
	remarks = list("A wounded man with a friend at his back is worth three of the other kind...", "Pain is a thing you can put off until the shooting stops...", "Never let them see you kneel...", "The last page lists names, most crossed out.")

/obj/item/book/granter/trait/rank/cult_of_personality
	name = "The Magnetic Leader"
	desc = "A caravan master's memoir on being the person everyone gathers around. It assumes you are already someone people follow."
	oneuse = TRUE
	traitname = "inspiring crowds"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/cult_of_personality)
	remarks = list("It isn't what you say, it's that they want to hear it...", "A room tilts toward whoever stands as if they own it...", "Confidence is contagious. So is doubt...", "The author's signature has been copied a lot of times in the margins.")

/obj/item/book/granter/trait/rank/pipboy_wearer
	name = "Pip-Boy 3000 Owner's Manual"
	desc = "A pre-war manual that insists, in several languages, that the device must be worn on the left wrist. A strap is stapled inside the cover."
	oneuse = TRUE
	traitname = "wearing a Pip-Boy"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/pipboy_wearer)
	remarks = list("Do not remove the device while it is operating...", "Vault-Tec accepts no liability for radiation exposure...", "The strap adjusts to fit any wrist...", "Someone has drawn a small smiling face on the diagnostics page.")

/obj/item/book/granter/trait/rank/rapid_reload
	name = "Speed Loading for the Working Gunman"
	desc = "A dog-eared pamphlet of magazine-swap drills, with timing marks pencilled in the margins."
	oneuse = TRUE
	traitname = "rapid reloading"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/rapid_reload)
	remarks = list("Seat the magazine before you look at it...", "Thumb the release as the hand comes down...", "A dropped magazine is a lost second...", "Someone has timed these drills in blood-smudged pencil.")

/obj/item/book/granter/trait/rank/run_n_gun
	name = "Fire on the Move"
	desc = "A pre-war pamphlet on shooting a sidearm while crossing open ground."
	oneuse = TRUE
	traitname = "shooting on the move"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/run_n_gun)
	remarks = list("Roll the foot, don't stomp it...", "Let the hips absorb the step and the arm stay level...", "Stopping to aim is how you get shot...", "The author never once mentions standing still.")

/obj/item/book/granter/trait/rank/shotgun_surgeon
	name = "Patterning the Scattergun"
	desc = "A hunter's notebook full of sketched shot patterns on paper targets."
	oneuse = TRUE
	traitname = "shotgun patterning"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/shotgun_surgeon)
	remarks = list("A tight pattern is a deadly pattern...", "Choke, range and powder, in that order...", "Every target on these pages is shredded in the same place...", "The margins are covered in tiny hand-drawn circles.")

/obj/item/book/granter/trait/rank/laser_commander
	name = "Efficient Energy Weapons Handling"
	desc = "A technical bulletin on getting more shots out of every cell."
	oneuse = TRUE
	traitname = "energy weapon efficiency"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/laser_commander)
	remarks = list("Never let the focusing crystal heat soak...", "Tap the trigger, never hold it...", "A cell is a budget, spend it like one...", "A page of sums shows the author squeezing out an extra shot.")

/obj/item/book/granter/trait/rank/opening_shot
	name = "The First Shot"
	desc = "A sniper's primer that insists the first round is the only one that matters."
	oneuse = TRUE
	traitname = "opening shots"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/opening_shot)
	remarks = list("Breathe, wait, squeeze...", "The target doesn't know you're there until you want it to...", "Patience is the best optic...", "The author claims to have never fired a second round.")

/obj/item/book/granter/trait/rank/piercing_strike
	name = "Gaps in the Armor"
	desc = "A combat manual with detailed diagrams of every seam and joint in common armor."
	oneuse = TRUE
	traitname = "armor-piercing strikes"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/piercing_strike)
	remarks = list("Plate shifts at the elbow...", "Every suit has a seam, and every seam has a gap...", "Aim for the buckle, not the breastplate...", "Someone has circled all the weak points in red.")

/obj/item/book/granter/trait/rank/super_slam
	name = "Swing Through"
	desc = "A rough-and-tumble guide to using a heavy club like it was meant to hit things."
	oneuse = TRUE
	traitname = "heavy slams"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/super_slam)
	remarks = list("Don't hit them, hit through them...", "Put your hips into it...", "Momentum does half the work...", "The cover has a dent shaped like a very large head.")

/obj/item/book/granter/trait/rank/paralyzing_palm
	name = "Pressure Points of the Human Body"
	desc = "A weathered medical-martial arts hybrid text. Several pages of nerve diagrams."
	oneuse = TRUE
	traitname = "paralyzing strikes"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/paralyzing_palm)
	remarks = list("Strike here and the limb stops listening...", "A palm to the right place beats a fist to the wrong one...", "Precision over power...", "A few pages are stained, as if from heavy use.")

/obj/item/book/granter/trait/rank/riposte
	name = "The Art of the Counter"
	desc = "A duelist's treatise on punishing every missed attack."
	oneuse = TRUE
	traitname = "counter-attacking"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/riposte)
	remarks = list("A miss leaves a man open...", "Slip it, then strike while he's still swinging...", "Let them tire themselves out, then answer...", "The margins are scribbled with annotated duels.")

/obj/item/book/granter/trait/rank/grenadier
	name = "Fuse Lengths and Field Craft"
	desc = "A sapper's pocket guide to cutting fuses to the second."
	oneuse = TRUE
	traitname = "fuse craft"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/grenadier)
	remarks = list("Count it out as you throw...", "A short fuse leaves no time to throw it back...", "The pin is just a suggestion once you've committed...", "Burn marks decorate the corners of every page.")

/obj/item/book/granter/trait/rank/hit_the_deck
	name = "Surviving the Blast"
	desc = "A pre-war field survival pamphlet about explosive threats."
	oneuse = TRUE
	traitname = "surviving blasts"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/hit_the_deck)
	remarks = list("Face down, hands over the head...", "Blast waves go up and out, so get low...", "Open your mouth to equalise pressure...", "A cartoon soldier demonstrates the correct posture.")

/obj/item/book/granter/trait/rank/breaker
	name = "Breaking the Line"
	desc = "A grim training manual on defeating armored opponents with plain blunt force."
	oneuse = TRUE
	traitname = "armor-breaking blows"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/breaker)
	remarks = list("Armor spreads force, so give it more than it can spread...", "Hit the same plate twice...", "A good hammer is an argument armor cannot win...", "Several pages are stained with something rusty.")

/obj/item/book/granter/trait/rank/iron_grip
	name = "Grit and Grip"
	desc = "A drill sergeant's guide to holding your ground while somebody is hitting you."
	oneuse = TRUE
	traitname = "gritting through pain"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/iron_grip)
	remarks = list("Pain is information, not an order...", "Finish the swing...", "Let them hit you, then show them what it cost...", "The margins say 'again' in several different handwritings.")

/obj/item/book/granter/trait/rank/snap_swing
	name = "Fast Hands, Heavy Blows"
	desc = "A sparring manual about swinging hard without telegraphing it."
	oneuse = TRUE
	traitname = "quick heavy swings"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/snap_swing)
	remarks = list("Start the swing from your feet...", "Wind-up is wasted motion...", "Every extra heartbeat is another chance to be hit...", "Footwork diagrams cover every page.")

/obj/item/book/granter/trait/rank/conserve_strength
	name = "The Economy of Force"
	desc = "A laborer's guide to working hard all day without wearing out."
	oneuse = TRUE
	traitname = "pacing your strength"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/conserve_strength)
	remarks = list("Breathe out as you swing...", "A missed swing taught you nothing, so recover...", "Strength is a ration, not a river...", "Somebody has doodled a very tired hammer.")

/obj/item/book/granter/trait/rank/momentum
	name = "Follow Through"
	desc = "A sports and brawling primer on turning one hit into the next."
	oneuse = TRUE
	traitname = "chaining blows"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/momentum)
	remarks = list("A good swing already contains the next one...", "Do not stop when you connect...", "Let the weight do the traveling...", "A bookmark made from a snapped bat handle.")

/obj/item/book/granter/trait/rank/sweeping_arc
	name = "Fighting the Crowd"
	desc = "A battlefield treatise on weapons used against many opponents at once."
	oneuse = TRUE
	traitname = "wide sweeping blows"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/sweeping_arc)
	remarks = list("The man beside your target is also your target...", "Reach, then turn your hips...", "A crowd is just a lot of openings...", "The diagrams show a lot of circles around a lot of stick figures.")

/obj/item/book/granter/trait/rank/headsman
	name = "A Merciful Ending"
	desc = "A short, bleak guide to ending a fight cleanly once it is decided."
	oneuse = TRUE
	traitname = "finishing blows"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/headsman)
	remarks = list("Wait for the weakness, then do not hesitate...", "A hurt opponent has already told you where to strike...", "One clean blow is kinder than ten messy ones...", "The binding is stained at the corner.")

/obj/item/book/granter/trait/rank/concussive_blow
	name = "Ringing Their Bell"
	desc = "A brawler's notebook on rattling opponents behind their own guard."
	oneuse = TRUE
	traitname = "rattling blows"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/concussive_blow)
	remarks = list("Hit the guard hard enough and the person behind it feels it...", "Dizzy opponents cannot dodge...", "Aim through the shield, not at it...", "Someone drew a small cartoon of stars circling a head.")

/obj/item/book/granter/trait/rank/pounce
	name = "Closing the Gap"
	desc = "A fencer's manual on covering distance in a single committed motion."
	oneuse = TRUE
	traitname = "long lunges"
	icon_state = "book1"
	rank_quirks = list(/datum/quirk/modular/pounce)
	remarks = list("Commit with the back foot...", "If you can see them, you can reach them...", "A short lunge is a mistake you can survive. Learn to land it...", "The margins are full of footprints.")

/obj/item/book/granter/trait/rank/pa_advanced
	name = "US Army: Advanced Mechanized Systems Manual"
	desc = "A thick, restricted-access manual on power armor reactor management. Assumes you already know how to wear the stuff."
	oneuse = TRUE
	traitname = "Power Armor systems"
	icon_state = "book2"
	rank_quirks = list(/datum/quirk/pa_wear, /datum/quirk/modular/pa_wear_rank2)
	remarks = list("Never run a fusion cell below ten percent, the core hates it...", "Idle your servos between engagements...", "Reactor load scales with how hard you push the actuators...", "The appendix is a wiring diagram nobody could possibly memorize.")

//Rank 1 can come from a job, the basic handbook or a quirk, so training is judged by the trait, not the quirk
/obj/item/book/granter/trait/rank/pa_advanced/get_current_rank(mob/living/user)
	if(user.has_quirk(/datum/quirk/modular/pa_wear_rank2))
		return 2
	return HAS_TRAIT(user, TRAIT_PA_WEAR) ? 1 : 0

/obj/item/book/granter/trait/rank/pa_advanced/already_known(mob/user)
	if(isliving(user) && !HAS_TRAIT(user, TRAIT_PA_WEAR))
		to_chat(user, span_warning("You can't follow any of this without basic Power Armor training."))
		return TRUE
	return ..()

/obj/item/book/granter/action
	var/granted_action
	var/actionname = "catching bugs" //might not seem needed but this makes it so you can safely name action buttons toggle this or that without it fucking up the granter, also caps

/obj/item/book/granter/action/already_known(mob/user)
	if(!granted_action)
		return TRUE
	for(var/datum/action/A in user.actions)
		if(A.type == granted_action)
			to_chat(user, span_notice("You already know all about [actionname]."))
			return TRUE
	return FALSE

/obj/item/book/granter/action/on_reading_start(mob/user)
	to_chat(user, span_notice("You start reading about [actionname]..."))

/obj/item/book/granter/action/on_reading_finished(mob/user)
	to_chat(user, span_notice("You feel like you've got a good handle on [actionname]!"))
	var/datum/action/G = new granted_action
	G.Grant(user)
	onlearned(user)

/obj/item/book/granter/trait/onlearned(mob/living/user)
	..()
	if(oneuse)
		user.visible_message(
		message = span_notice("Just as [user] finishes reading [p_their(user)] copy of [src], the ancient book crumbles to dust!"),
		self_message = span_caution("The ancient copy of [src] crumbles to dust as you finish reading it."),
		blind_message = span_notice("You hear something crumble."))
		ADD_TRAIT(src, TRAIT_NODROP, TRAIT_GENERIC)
		qdel(src)

/obj/item/book/granter/action/drink_fling
	granted_action = /datum/action/innate/drink_fling
	name = "Tapper: This One's For You"
	desc = "A seminal work on the dying art of booze sliding."
	icon_state = "barbook"
	actionname = "drink flinging"
	oneuse = TRUE
	remarks = list("The trick is keeping a low center of gravity it seems...", "The viscosity of the liquid is important...", "Accounting for crosswinds... really?", "Drag coefficients of various popular drinking glasses...", "What the heck is laminar flow and why does it matter here?", "Greasing the bar seems like it'd be cheating...", "I don't think I'll be working with superfluids...")

/datum/action/innate/drink_fling
	name = "Drink Flinging"
	desc = "Toggles your ability to satisfyingly throw glasses without spilling them."
	button_icon_state = "drinkfling_off"
	check_flags = 0

/datum/action/innate/drink_fling/Activate()
	button_icon_state = "drinkfling_on"
	active = TRUE
	UpdateButtonIcon()

/datum/action/innate/drink_fling/Deactivate()
	button_icon_state = "drinkfling_off"
	active = FALSE
	UpdateButtonIcon()

/obj/item/book/granter/action/origami
	granted_action = /datum/action/innate/origami
	name = "The Art of Origami"
	desc = "A meticulously in-depth manual explaining the art of paper folding."
	icon_state = "origamibook"
	actionname = "origami"
	oneuse = TRUE
	remarks = list("Dead-stick stability...", "Symmetry seems to play a rather large factor...", "Accounting for crosswinds... really?", "Drag coefficients of various paper types...", "Thrust to weight ratios?", "Positive dihedral angle?", "Center of gravity forward of the center of lift...")

/datum/action/innate/origami
	name = "Origami Folding"
	desc = "Toggles your ability to fold and catch robust paper airplanes."
	button_icon_state = "origami_off"
	check_flags = NONE

/datum/action/innate/origami/Activate()
	to_chat(owner, span_notice("You will now fold origami planes."))
	button_icon_state = "origami_on"
	active = TRUE
	UpdateButtonIcon()

/datum/action/innate/origami/Deactivate()
	to_chat(owner, span_notice("You will no longer fold origami planes."))
	button_icon_state = "origami_off"
	active = FALSE
	UpdateButtonIcon()

///SPELLS///

/obj/item/book/granter/spell
	var/spell
	var/spellname = "conjure bugs"

/obj/item/book/granter/spell/already_known(mob/user)
	if(!spell)
		return TRUE
	for(var/obj/effect/proc_holder/spell/knownspell in user.mind.spell_list)
		if(knownspell.type == spell)
			if(user.mind)
				if(iswizard(user))
					to_chat(user,span_notice("You're already far more versed in this spell than this flimsy how-to book can provide."))
				else
					to_chat(user,span_notice("You've already read this one."))
			return TRUE
	return FALSE

/obj/item/book/granter/spell/on_reading_start(mob/user)
	to_chat(user, span_notice("You start reading about casting [spellname]..."))

/obj/item/book/granter/spell/on_reading_finished(mob/user)
	to_chat(user, span_notice("You feel like you've experienced enough to cast [spellname]!"))
	var/obj/effect/proc_holder/spell/S = new spell
	user.mind.AddSpell(S)
	user.log_message("learned the spell [spellname] ([S])", LOG_ATTACK, color="orange")
	onlearned(user)

/obj/item/book/granter/spell/recoil(mob/user)
	user.visible_message(span_warning("[src] glows in a black light!"))

/obj/item/book/granter/spell/onlearned(mob/user)
	..()
	if(oneuse)
		user.visible_message(span_caution("[src] glows dark for a second!"))

/obj/item/book/granter/spell/fireball
	spell = /obj/effect/proc_holder/spell/aimed/fireball
	spellname = "fireball"
	icon_state ="bookfireball"
	desc = "This book feels warm to the touch."
	remarks = list("Aim...AIM, FOOL!", "Just catching them on fire won't do...", "Accounting for crosswinds... really?", "I think I just burned my hand...", "Why the dumb stance? It's just a flick of the hand...", "OMEE... ONI... Ugh...", "What's the difference between a fireball and a pyroblast...")

/obj/item/book/granter/spell/fireball/recoil(mob/user)
	..()
	explosion(user.loc, 1, 0, 2, 3, FALSE, FALSE, 2)
	qdel(src)

/obj/item/book/granter/spell/nuclearfist
	spell = /obj/effect/proc_holder/spell/targeted/touch/nuclear_fist
	spellname = "nuclear fist"
	icon_state ="booknuclearfist"
	desc = "This book radiates confidence."
	remarks = list("Line them up....", ".. knock em' down...", "Dress in yellow for maximum effect... why?", "The energy comes from spinach... huh", "Work out for three years? No way!", "Oh I'll cast you a spell allright...", "What ho mighty wizard... ho ho ho...")

/obj/item/book/granter/spell/nuclearfist/recoil(mob/living/carbon/user)
	..()
	to_chat(user, span_danger("Your arm spontaneously detonates!"))
	explosion(user.loc, -1, 0, 2, -1, FALSE, FALSE, 2)
	var/obj/item/bodypart/part = user.get_holding_bodypart_of_item(src)
	if(part)
		part.dismember()
		qdel(part)


/obj/item/book/granter/spell/sacredflame
	spell = /obj/effect/proc_holder/spell/targeted/sacred_flame
	spellname = "sacred flame"
	icon_state ="booksacredflame"
	desc = "Become one with the flames that burn within... and invite others to do so as well."
	remarks = list("Well, it's one way to stop an attacker...", "I'm gonna need some good gear to stop myself from burning to death...", "Keep a fire extinguisher handy, got it...", "I think I just burned my hand...", "Apply flame directly to chest for proper ignition...", "No pain, no gain...", "One with the flame...")

/obj/item/book/granter/spell/smoke
	spell = /obj/effect/proc_holder/spell/targeted/smoke
	spellname = "smoke"
	icon_state ="booksmoke"
	desc = "This book is overflowing with the dank arts."
	remarks = list("Smoke Bomb! Heh...", "Smoke bomb would do just fine too...", "Wait, there's a machine that does the same thing in chemistry?", "This book smells awful...", "Why all these weed jokes? Just tell me how to cast it...", "Wind will ruin the whole spell, good thing we're in space... Right?", "So this is how the spider clan does it...")

/obj/item/book/granter/spell/smoke/lesser //Chaplain smoke book
	spell = /obj/effect/proc_holder/spell/targeted/smoke/lesser

/obj/item/book/granter/spell/smoke/recoil(mob/user)
	..()
	to_chat(user,span_caution("Your stomach rumbles..."))
	if(user.nutrition > NUTRITION_LEVEL_STARVING + 50)
		user.set_nutrition(NUTRITION_LEVEL_STARVING + 50)

/obj/item/book/granter/spell/blind
	spell = /obj/effect/proc_holder/spell/pointed/trigger/blind
	spellname = "blind"
	icon_state ="bookblind"
	desc = "This book looks blurry, no matter how you look at it."
	remarks = list("Well I can't learn anything if I can't read the damn thing!", "Why would you use a dark font on a dark background...", "Ah, I can't see an Oh, I'm fine...", "I can't see my hand...!", "I'm manually blinking, damn you book...", "I can't read this page, but somehow I feel like I learned something from it...", "Hey, who turned off the lights?")

/obj/item/book/granter/spell/blind/recoil(mob/user)
	..()
	to_chat(user,span_warning("You go blind!"))
	user.blind_eyes(10)

/obj/item/book/granter/spell/mindswap
	spell = /obj/effect/proc_holder/spell/pointed/mind_transfer
	spellname = "mindswap"
	icon_state ="bookmindswap"
	desc = "This book's cover is pristine, though its pages look ragged and torn."
	var/mob/stored_swap //Used in used book recoils to store an identity for mindswaps
	remarks = list("If you mindswap from a mouse, they will be helpless when you recover...", "Wait, where am I...?", "This book is giving me a horrible headache...", "This page is blank, but I feel words popping into my head...", "GYNU... GYRO... Ugh...", "The voices in my head need to stop, I'm trying to read here...", "I don't think anyone will be happy when I cast this spell...")

/obj/item/book/granter/spell/mindswap/onlearned()
	spellname = pick("fireball","smoke","blind","forcewall","knock","barnyard","charge")
	icon_state = "book[spellname]"
	name = "spellbook of [spellname]" //Note, desc doesn't change by design
	..()

/obj/item/book/granter/spell/mindswap/recoil(mob/user)
	..()
	if(stored_swap in GLOB.dead_mob_list)
		stored_swap = null
	if(!stored_swap)
		stored_swap = user
		to_chat(user,span_warning("For a moment you feel like you don't even know who you are anymore."))
		return
	if(stored_swap == user)
		to_chat(user,span_notice("You stare at the book some more, but there doesn't seem to be anything else to learn..."))
		return
	var/obj/effect/proc_holder/spell/pointed/mind_transfer/swapper = new
	if(swapper.cast(list(stored_swap), user, TRUE, TRUE))
		to_chat(user,span_warning("You're suddenly somewhere else... and someone else?!"))
		to_chat(stored_swap,span_warning("Suddenly you're staring at [src] again... where are you, who are you?!"))
	else
		user.visible_message(span_warning("[src] fizzles slightly as it stops glowing!")) //if the mind_transfer failed to transfer mobs, likely due to the target being catatonic.

	stored_swap = null

/obj/item/book/granter/spell/forcewall
	spell = /obj/effect/proc_holder/spell/targeted/forcewall
	spellname = "forcewall"
	icon_state ="bookforcewall"
	desc = "This book has a dedication to mimes everywhere inside the front cover."
	remarks = list("I can go through the wall! Neat.", "Why are there so many mime references...?", "This would cause much grief in a hallway...", "This is some surprisingly strong magic to create a wall nobody can pass through...", "Why the dumb stance? It's just a flick of the hand...", "Why are the pages so hard to turn, is this even paper?", "I can't mo Oh, i'm fine...")

/obj/item/book/granter/spell/forcewall/recoil(mob/living/user)
	..()
	to_chat(user,span_warning("You suddenly feel very solid!"))
	user.Stun(40, ignore_canstun = TRUE)
	user.petrify(30)

/obj/item/book/granter/spell/knock
	spell = /obj/effect/proc_holder/spell/aoe_turf/knock
	spellname = "knock"
	icon_state ="bookknock"
	desc = "This book is hard to hold closed properly."
	remarks = list("Open Sesame!", "So THAT'S the magic password!", "Slow down, book. I still haven't finished this page...", "The book won't stop moving!", "I think this is hurting the spine of the book...", "I can't get to the next page, it's stuck t- I'm good, it just turned to the next page on it's own.", "Yeah, staff of doors does the same thing. Go figure...")

/obj/item/book/granter/spell/knock/recoil(mob/living/user)
	..()
	to_chat(user,span_warning("You're knocked down!"))
	user.DefaultCombatKnockdown(40)

/obj/item/book/granter/spell/barnyard
	spell = /obj/effect/proc_holder/spell/pointed/barnyardcurse
	spellname = "barnyard"
	icon_state ="bookhorses"
	desc = "This book is more horse than your mind has room for."
	remarks = list("Moooooooo!","Moo!","Moooo!", "NEEIIGGGHHHH!", "NEEEIIIIGHH!", "NEIIIGGHH!", "HAAWWWWW!", "HAAAWWW!", "Oink!", "Squeeeeeeee!", "Oink Oink!", "Ree!!", "Reee!!", "REEE!!", "REEEEE!!")

/obj/item/book/granter/spell/barnyard/recoil(mob/living/carbon/user)
	if(ishuman(user))
		to_chat(user,"<font size='15' color='red'><b>HORSIE HAS RISEN</b></font>")
		var/obj/item/clothing/magichead = new /obj/item/clothing/mask/horsehead/cursed(user.drop_location())
		if(!user.dropItemToGround(user.wear_mask))
			qdel(user.wear_mask)
		user.equip_to_slot_if_possible(magichead, SLOT_WEAR_MASK, TRUE, TRUE)
		qdel(src)
	else
		to_chat(user,span_notice("I say thee neigh")) //It still lives here

/obj/item/book/granter/spell/charge
	spell = /obj/effect/proc_holder/spell/targeted/charge
	spellname = "charge"
	icon_state ="bookcharge"
	desc = "This book is made of 100% postconsumer wizard."
	remarks = list("I feel ALIVE!", "I CAN TASTE THE MANA!", "What a RUSH!", "I'm FLYING through these pages!", "THIS GENIUS IS MAKING IT!", "This book is ACTION PAcKED!", "HE'S DONE IT", "LETS GOOOOOOOOOOOO", "Just wait faster is all...")

/obj/item/book/granter/spell/charge/recoil(mob/user)
	..()
	to_chat(user,span_warning("[src] suddenly feels very warm!"))
	empulse_using_range(src, 1)

/obj/item/book/granter/spell/summonitem
	spell = /obj/effect/proc_holder/spell/targeted/summonitem
	spellname = "instant summons"
	icon_state ="booksummons"
	desc = "This book is bright and garish, very hard to miss."
	remarks = list("I can't look away from the book!", "The words seem to pop around the page...", "I just need to focus on one item...", "Make sure to have a good grip on it when casting...", "Slow down, book. I still haven't finished this page...", "Sounds pretty great with some other magical artifacts...", "Magicians must love this one.")

/obj/item/book/granter/spell/summonitem/recoil(mob/user)
	..()
	to_chat(user,span_warning("[src] suddenly vanishes!"))
	qdel(src)

/obj/item/book/granter/spell/random
	icon_state = "random_book"

///MARTIAL ARTS///

/obj/item/book/granter/martial
	var/martial
	var/martialname = "bug jitsu"
	var/greet = "You feel like you have mastered the art in breaking code. Nice work, jackass."

/obj/item/book/granter/martial/already_known(mob/user)
	if(!martial)
		return TRUE
	var/datum/martial_art/MA = martial
	if(user.mind.has_martialart(initial(MA.id)))
		to_chat(user,span_warning("You already know [martialname]!"))
		return TRUE
	return FALSE

/obj/item/book/granter/martial/on_reading_start(mob/user)
	to_chat(user, span_notice("You start reading about [martialname]..."))

/obj/item/book/granter/martial/on_reading_finished(mob/user)
	to_chat(user, "[greet]")
	var/datum/martial_art/MA = new martial
	MA.teach(user)
	user.log_message("learned the martial art [martialname] ([MA])", LOG_ATTACK, color="orange")
	onlearned(user)

/obj/item/book/granter/martial/cqc
	martial = /datum/martial_art/cqc
	name = "old manual"
	martialname = "close quarters combat"
	desc = "A small, black manual. There are drawn instructions of tactical hand-to-hand combat."
	greet = span_boldannounce("You've mastered the basics of CQC.")
	icon_state = "cqcmanual"
	remarks = list("Kick... Slam...", "Lock... Kick...", "Strike their abdomen, neck and back for critical damage...", "Slam... Lock...", "I could probably combine this with some other martial arts!", "Words that kill...", "The last and final moment is yours...")

/obj/item/book/granter/martial/cqc/onlearned(mob/living/carbon/user)
	..()
	if(oneuse == TRUE)
		to_chat(user, span_warning("[src] beeps ominously..."))

/obj/item/book/granter/martial/cqc/recoil(mob/living/carbon/user)
	to_chat(user, span_warning("[src] explodes!"))
	playsound(src,'sound/effects/explosion1.ogg',40,1)
	user.flash_act(1, 1)
	user.adjustBruteLoss(6)
	user.adjustFireLoss(6)
	qdel(src)

/obj/item/book/granter/martial/carp
	martial = /datum/martial_art/the_sleeping_carp
	name = "mysterious scroll"
	martialname = "sleeping carp"
	desc = "A scroll filled with strange markings. It seems to be drawings of some sort of martial art."
	greet = "<span class='sciradio'>You have learned the ancient martial art of the Sleeping Carp! Your hand-to-hand combat has become much more effective, and you are now able to deflect any projectiles \
	directed toward you while in Throw Mode. Your body is also honed to protect you from damage and punctures, and even briefly survive space. \
	However, you are also unable to use any ranged weaponry, and some medical supplies will prove useless to you. You can learn more about your newfound art by using the Recall Teachings verb in the Sleeping Carp tab.</span>"
	icon = 'icons/obj/wizard.dmi'
	icon_state = "scroll2"
	remarks = list("Wait, a high protein diet is really all it takes to become bulletproof...?", "Overwhelming force, immovable object...", "Focus... And you'll be able to incapacitate any foe in seconds...", "I must pierce armor for maximum damage...", "I don't think this would combine with other martial arts...", "Become one with the carp...", "Glub...")

/obj/item/book/granter/martial/carp/onlearned(mob/living/carbon/user)
	..()
	if(oneuse == TRUE)
		desc = "It's completely blank."
		name = "empty scroll"
		icon_state = "blankscroll"

/obj/item/book/granter/martial/bass
	martial = /datum/martial_art/the_rising_bass
	name = "shifting scroll"
	martialname = "rising bass"
	desc = "A paper scroll that seems to move even as you read it, the letters never seem to stay still."
	greet = "<span class='sciradio'>You have learned the ancient martial art of the Rising Bass. Your skill at running away has increased quite a bit. Use the combos to get away from opponents quickly. Along with this, you now dodge all projectiles and catch anything thrown at you. \
	However, you are also unable to use any ranged weaponry. You can learn more about your newfound art by using the Recall Teachings verb in the Rising Bass tab.</span>"
	icon = 'icons/obj/wizard.dmi'
	icon_state = "scroll2"
	remarks = list("The trick is to disarm them...","Running away helps in many situations...","Never stay still...","Fighting won't help unless you're forced to...", "Crush their limbs to incapacitate them...", "Stay as far away as possible...")

/obj/item/book/granter/martial/bass/onlearned(mob/living/carbon/user)
	..()
	if(oneuse == TRUE)
		desc = "It's completely blank."
		name = "empty scroll"
		icon_state = "blankscroll"

/obj/item/book/granter/martial/raging_boar
	martial = /datum/martial_art/raging_boar
	name = "raging scroll"
	martialname = "raging boar"
	desc = "A paper scroll written in a thick, red, angry-looking typeface. Half of it is just the letter 'A' repeated thousands of times, \
			in between vivid descriptions of why drugs are disgusting and something about a pork hammer? Weird."
	greet = "<span class='sciradio'>You have learned the violent screaming fury of the Raging Boar! \
			Your skill at diving headfirst into combat is unmatched! You can tackle just about anything at any time! \
			Along with this, your hand-to-hand attacks knock creatures back. \
			However, you are also unable to use any ranged weaponry. You can learn more about your newfound art by using the Recall \
			Teachings verb in the Rising Bass tab.</span>"
	icon = 'icons/obj/wizard.dmi'
	icon_state = "scroll2"
	remarks = list(
		span_red("DIVE THE FUKC IN RUN TOO SLOW"),
		span_red("AAAAAAAAAAAAAAAAAAAAAAAAAAA"),
		span_userdanger("AAAAAAAAAAAAAAAAAAAAA"),
		span_red("FACEPLANT MUDERFUKC KILLHARD"),
		span_red("JUST FUKCING JUMP AT THEM"),
		span_red("SCREM SO YOUR FUCK HIT HARDER"),
		span_red("WINNERS DONT DO DRUGS"),
		span_red("SPIN2FUKCIN KILLFUCK"))

/obj/item/book/granter/martial/raging_boar/onlearned(mob/living/carbon/user)
	..()
	if(oneuse == TRUE)
		desc = "It's completely blank."
		name = "empty scroll"
		icon_state = "blankscroll"

/obj/item/book/granter/martial/berserker
	martial = /datum/martial_art/berserker
	name = "berserker's rites"
	martialname = "berserkers rites"
	desc = "A paper scroll detailing the sacred rites of the berserker. It is against the law of the Legion for any not walking the path of the berserker to read this."
	greet = span_sciradio("You have mastered the rites of the berserker. Use the help verb to see your combos.")
	icon = 'icons/obj/wizard.dmi'
	icon_state = "scroll2"
	remarks = list("Rip and tear...", "Overwhelming force, immovable object...", "Focus... And you'll be able to incapacitate any foe in seconds...", "I must pierce armor for maximum damage...", "You are huge, that means you have huge guts...")

/obj/item/book/granter/martial/berserker/onlearned(mob/living/carbon/user)
	..()
	if(oneuse == TRUE)
		desc = "It's completely blank."
		name = "empty scroll"
		icon_state = "blankscroll"

/obj/item/book/granter/martial/wrestling
	martial = /datum/martial_art/wrestling
	name = "pro wrestling magazine"
	martialname = "wrestling"
	desc = "A magazine detailing various grapples, holds, suplexes and elbow drops. Oooh yeah, brother."
	greet = "<span class='sciradio'>You have mastered the power of pro wrestling. Use the buttons at the top of your screen to harm others, grab to initiate a move.</span>"
	remarks = list("Drop the leg...", "Cream of the crop...", "Hell yeah brother...", "The Macho Man is gonna...", "Warrior nation...", "One two three...")


/obj/item/book/granter/martial/plasma_fist
	martial = /datum/martial_art/plasma_fist
	name = "frayed scroll"
	martialname = "plasma fist"
	desc = "An aged and frayed scrap of paper written in shifting runes. There are hand-drawn illustrations of pugilism."
	greet = "<span class='boldannounce'>You have learned the ancient martial art of Plasma Fist. Your combos are extremely hard to pull off, but include some of the most deadly moves ever seen including \
	the plasma fist, which when pulled off will make someone violently explode.</span>"
	icon = 'icons/obj/wizard.dmi'
	icon_state ="scroll2"
	remarks = list("Balance...", "Power...", "Control...", "Mastery...", "Vigilance...", "Skill...")

/obj/item/book/granter/martial/plasma_fist/onlearned(mob/living/carbon/user)
	..()
	if(oneuse == TRUE)
		desc = "It's completely blank."
		name = "empty scroll"
		icon_state = "blankscroll"

/obj/item/book/granter/martial/krav_maga
	martial = /datum/martial_art/krav_maga
	name = "parchment scroll"
	martialname = "krav maga"
	desc = "A worn parchment scrap written in an ancient language. Somehow you can still understand the lessons!"
	greet = span_sciradio("You have learned the ancient martial art of Krav Maga. You have special attacks with which to take down your foes.")
	icon = 'icons/obj/wizard.dmi'
	icon_state ="scroll2"
	remarks = list("Sweep the legs...", "Chop the throat...", "Punch the lungs...", "Get the gold...", "Where are my sick gloves..?")

/obj/item/book/granter/martial/krav_maga/onlearned(mob/living/carbon/user)
	. = ..()
	if(oneuse == TRUE)
		desc = "It's completely blank."
		name = "empty scroll"
		icon_state = "blankscroll"

// I did not include mushpunch's grant, it is not a book and the item does it just fine.


//Crafting Recipe books

/obj/item/book/granter/crafting_recipe
	var/list/crafting_recipe_types = list() //Use full /datum/crafting_recipe/what_you_craft

/obj/item/book/granter/crafting_recipe/on_reading_finished(mob/user)
	. = ..()
	if(!user.mind)
		return
	for(var/crafting_recipe_type in crafting_recipe_types)
		var/datum/crafting_recipe/R = crafting_recipe_type
		user.mind.teach_crafting_recipe(crafting_recipe_type)
		to_chat(user,span_notice("You learned how to make [initial(R.name)]."))
	onlearned(user)

/obj/item/book/granter/crafting_recipe/onlearned(mob/living/user)
	..()
	if(oneuse)
		user.visible_message(
		message = span_notice("Just as [user] finishes reading [p_their(user)] copy of [src], the ancient document crumbles to dust!"),
		self_message = span_caution("The ancient copy of [src] crumbles to dust as you finish reading it."),
		blind_message = span_notice("You hear something crumble."))
		qdel(src)


/obj/item/book/granter/crafting_recipe/threads //Durathread crafting book
	name = "Credible Threads"
	desc = "A simple book about sewing and usefull clothing crafting with cloth and durathreads."
//	crafting_recipe_types = list(/datum/crafting_recipe/durathread_duffelbag, /datum/crafting_recipe/durathread_toolbelt, /datum/crafting_recipe/durathread_bandolier, /datum/crafting_recipe/durathread_helmet, /datum/crafting_recipe/durathread_vest)
	icon_state = "tailers_art1"
	oneuse = FALSE
	remarks = list("Durathread is cloth thats also fire-resistant?", "Strong threads that can be used with leather for some light weight storage!", "The cloth can withstand a beating it said but not that much...")

/obj/item/book/granter/crafting_recipe/cooking_sweets_101 //We start at 101 for 103 and 105
	name = "Cooking Desserts 101"
	desc = "A cook book that teaches you about desserts."
	crafting_recipe_types = list(/datum/crafting_recipe/smg10mm)
	icon_state = "cooking_learing_sweets"
	oneuse = FALSE
	remarks = list("So that is how icing is made!", "Placing fruit on top? How simple...", "Huh layering cake seems harder then this...", "This book smells like candy", "A clown must have made this page, or they forgot to spell check it before printing...", "Wait, a way to cook slime to be safe?")

/obj/item/book/granter/crafting_recipe/coldcooking //Icecream
	name = "Cooking with Ice"
	desc = "A cook book that teaches you many old icecream treats."
	crafting_recipe_types = list(/datum/crafting_recipe/smg10mm)
	icon_state = "cooking_learing_ice"
	oneuse = FALSE
	remarks = list("Looks like these would sell much better in a plasma fire...", "Using glass bowls rather then cones?", "Mixing soda and ice-cream?", "Tall glasses with of liquids and solids...", "Just add a bit of icecream and cherry on top?")

/obj/item/book/granter/crafting_recipe/bone_bow //Bow crafting for non-ashwalkers
	name = "bowyery sandstone slab" // this is an actual word
	desc = "A sandstone slab with inscriptions describing the Ash Walkers of Lavaland's bowyery."
//	crafting_recipe_types = list(/datum/crafting_recipe/bone_arrow, /datum/crafting_recipe/bone_bow, /datum/crafting_recipe/ashen_arrow, /datum/crafting_recipe/quiver, /datum/crafting_recipe/bow_tablet)
	icon_state = "stone_tablet"
	oneuse = FALSE
	remarks = list("Sticking burning arrows into the sand makes them stronger...", "Breaking the bone apart to get shards, not sharpening the bone...", "Sinew is just like rope...")

/obj/item/book/granter/crafting_recipe/under_the_oven //Illegal cook book
	name = "Under The Oven"
	desc = "A cook book that teaches you many illegal and fun candys. MALF AI approved, and a best seller on the blackmarket."
	crafting_recipe_types = list()
	icon_state = "cooking_learing_illegal"
	oneuse = FALSE
	remarks = list()

/obj/item/book/granter/crafting_recipe/gunsmith_one
	name = "Guns and Bullets, Part 1"
	desc = "A rare issue of Guns and Bullets detailing the basic manufacture of firearms, allowing the reader to craft firearms. It's barely holding up, and looks like only one person can study the knowledge from it."
	icon_state = "gab1"
	oneuse = TRUE
	remarks = list("Always keep your gun well lubricated...", "Keep your barrel free of grime...", "Perfect fitment is the key to a good firearm...", "Maintain a proper trigger pull length...", "Keep your sights zeroed to proper range...")
	crafting_recipe_types = list(/datum/crafting_recipe/ninemil, /datum/crafting_recipe/huntingrifle, /datum/crafting_recipe/tec22, /datum/crafting_recipe/mp5, /datum/crafting_recipe/flintlock)

/obj/item/book/granter/crafting_recipe/gunsmith_two
	name = "Guns and Bullets, Part 2"
	desc = "A rare issue of Guns and Bullets following up Part 1, going further indepth into weapon mechanics, allowing the reader to craft certain firearms. It's barely holding up, and looks like only one person can study the knowledge from it."
	icon_state = "gab2"
	oneuse = TRUE
	remarks = list("Always keep your gun well lubricated...", "Keep your barrel free of grime...", "Perfect fitment is the key to a good firearm...", "Maintain a proper trigger pull length...", "Keep your sights zeroed to proper range...")
	crafting_recipe_types = list(/datum/crafting_recipe/n99, /datum/crafting_recipe/huntingrifle, /datum/crafting_recipe/m1911, /datum/crafting_recipe/varmintrifle, /datum/crafting_recipe/caravanshotty, /datum/crafting_recipe/widowmakershotty, /datum/crafting_recipe/auto9mm)

/obj/item/book/granter/crafting_recipe/gunsmith_three
	name = "Guns and Bullets, Part 3"
	desc = "A rare issue of Guns and Bullets following up Part 2, explaining difficult ballistics theory and weapon mechanics, allowing the reader to craft weapon attachments. It's barely holding up, and looks like only one person can study the knowledge from it."
	icon_state = "gab3"
	oneuse = TRUE
	remarks = list("Always keep your gun well lubricated...", "Keep your barrel free of grime...", "Perfect fitment is the key to a good firearm...", "Maintain a proper trigger pull length...", "Keep your sights zeroed to proper range...")
	crafting_recipe_types = list(/datum/crafting_recipe/scope, /datum/crafting_recipe/suppressor, /datum/crafting_recipe/ergonomic_grip, /datum/crafting_recipe/metal_guard, /datum/crafting_recipe/forged_barrel, /datum/crafting_recipe/booster, /datum/crafting_recipe/laserguide, /datum/crafting_recipe/gigalens, /datum/crafting_recipe/battshunt, /datum/crafting_recipe/overdrivemod, /datum/crafting_recipe/ai_tool)

/obj/item/book/granter/crafting_recipe/gunsmith_four
	name = "Guns and Bullets, Part 4"
	desc = "An extremely rare issue of Guns and Bullets, showing some design flaws of weapons and how to rectify them. It's barely holding up, and looks like only one person can study the knowledge from it."
	icon_state = "gab4"
	oneuse = TRUE
	remarks = list("Always keep your gun well lubricated...", "Keep your barrel free of grime...", "Perfect fitment is the key to a good firearm...", "Maintain a proper trigger pull length...", "Keep your sights zeroed to proper range...")
	crafting_recipe_types = list(/datum/crafting_recipe/flux, /datum/crafting_recipe/lenses, /datum/crafting_recipe/conductors, /datum/crafting_recipe/receiver, /datum/crafting_recipe/assembly, /datum/crafting_recipe/alloys)

/obj/item/book/granter/crafting_recipe/gunsmith_five
	name = "Soldier of Fortune Magazine, 2074 Edition"
	desc = "The hottest magazine in the pre-war private and governmental military sectors, the favorite of mercenary, cop, soldier and wannabe alike! The 2077 Edition of the Soldier of Fortune magazine features the newest when it comes to updates in the global military scene and the most recent news on firearms development. This edition seems to have a specific focus on the weapons from the other side of the iron curtain, featuring a deep dive into their mechanics and functionality. Likewise, another item of distinct focus is the newest and brightest when it comes to publically and not-so publically available weapon attachments inside and outside of pre-war america."
	icon_state = "book1"
	oneuse = TRUE
	remarks = list("The first rule of gun safety is to have fun...", ".45 ACP is God's gift to mankind...", "Nyet, rifle is fine...", "That's a gimmick sonny, back in my day...", "Studies show that the higher you set your sights, the harder the bullet hits...")
	crafting_recipe_types = list(/datum/crafting_recipe/eastern_pdw, /datum/crafting_recipe/eastern_compact_shotgun, /datum/crafting_recipe/eastern_light_machine_gun, /datum/crafting_recipe/killer, /datum/crafting_recipe/raidertrigger, /datum/crafting_recipe/blender)

/obj/item/book/granter/crafting_recipe/scav_one
	name = "SCAV! Issue 1"
	desc = "A popular post-war comic series detailing the trials and tribulations of scavengers and their tools."
	oneuse = TRUE
	remarks = list("And it was here that I stabbed a man over a desk fan...", "The paint was chipping, but that didn't matter when he lay dead...", "A tank here, a pipe there...", "A bit of duct tape wrapped around everything...", "My flamethrower spat fire! Wait, where are my eyebrows...")
	crafting_recipe_types = list(/datum/crafting_recipe/chainsaw, /datum/crafting_recipe/tools/forged/entrenching_tool, /datum/crafting_recipe/durathread_vest, /datum/crafting_recipe/steeltower)

/obj/item/book/granter/crafting_recipe/scav_two
	name = "SCAV! Issue 2"
	desc = "A popular post-war comic series detailing the trials and tribulations of scavengers and their tools."
	oneuse = TRUE
	remarks = list("And it was here that I stabbed a man over a desk fan...", "The paint was chipping, but that didn't matter when he lay dead...", "A tank here, a pipe there...", "A bit of duct tape wrapped around everything...", "My flamethrower spat fire! Wait, where are my eyebrows...")
	crafting_recipe_types = list(/datum/crafting_recipe/steelsaw)

/obj/item/book/granter/crafting_recipe/scav_three
	name = "SCAV! Issue 3"
	desc = "A popular post-war comic series detailing the trials and tribulations of scavengers and their tools."
	oneuse = TRUE
	remarks = list("And it was here that I stabbed a man over a desk fan...", "The paint was chipping, but that didn't matter when he lay dead...", "A tank here, a pipe there...", "A bit of duct tape wrapped around everything...", "My flamethrower spat fire! Wait, where are my eyebrows...")
	crafting_recipe_types = list(/datum/crafting_recipe/autoaxe)

// New Blueprints, yay! -Superballs
/obj/item/book/granter/crafting_recipe/blueprint
	name = "blueprint"
	icon = 'icons/obj/items.dmi'
	icon_state = "blueprint_empty"
	desc = "A detailed schematic for crafting an item."
	w_class = WEIGHT_CLASS_TINY
	oneuse = TRUE
	remarks = list()

/obj/item/book/granter/crafting_recipe/blueprint/marksman
	name = "marksman carbine blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/marksmancarbine)

/obj/item/book/granter/crafting_recipe/blueprint/combatrifle
	name = "combat rifle blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/combatrifle)

/obj/item/book/granter/crafting_recipe/blueprint/r84
	name = "r84 lmg blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/lmg)

/obj/item/book/granter/crafting_recipe/blueprint/service
	name = "service rifle blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/servicerifle)

/obj/item/book/granter/crafting_recipe/blueprint/aep7
	name = "aep7 blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/AEP7)

/obj/item/book/granter/crafting_recipe/blueprint/leveraction
	name = "lever action shotgun blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/lever_action)

/obj/item/book/granter/crafting_recipe/blueprint/trailcarbine
	name = "trail carbine blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/trail_carbine)

/obj/item/book/granter/crafting_recipe/blueprint/thatgun
	name = ".308 pistol blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/thatgun)

/obj/item/book/granter/crafting_recipe/blueprint/plasmapistol
	name = "plasma pistol blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/plasmapistol)

/obj/item/book/granter/crafting_recipe/blueprint/lightplasmapistol
	name = "light plasma pistol blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/lightplasmapistol)

/obj/item/book/granter/crafting_recipe/blueprint/uzi
	name = "mini uzi blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/uzi)

/obj/item/book/granter/crafting_recipe/blueprint/smg10mm
	name = "10mm smg blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/smg10mm)

/obj/item/book/granter/crafting_recipe/blueprint/greasegun
	name = "m3a1 grease gun blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/grease_gun)

/obj/item/book/granter/crafting_recipe/blueprint/brushgun
	name = "brush gun blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/brush)

/obj/item/book/granter/crafting_recipe/blueprint/r91
	name = "r91 assault rifle blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/r91)

/obj/item/book/granter/crafting_recipe/blueprint/riotshotgun
	name = "riot shotgun blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/riotshotgun)

/obj/item/book/granter/crafting_recipe/blueprint/sniper
	name = "sniper rifle blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/sniper)

/obj/item/book/granter/crafting_recipe/blueprint/deagle
	name = "desert eagle blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/deagle)

/obj/item/book/granter/crafting_recipe/blueprint/rcw
	name = "rcw blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/rcw)
/obj/item/book/granter/crafting_recipe/blueprint/aer9
	name = "aer9 blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/AER9)

/obj/item/book/granter/crafting_recipe/blueprint/aer9/overclocked
	name = "overclocked aer9 blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/aer9_overclocked)

/obj/item/book/granter/crafting_recipe/blueprint/aer9/overclocked/rynn
	name = "aer10 blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/aer9_overclocked_rynn)

/obj/item/book/granter/crafting_recipe/blueprint/plasmarifle
	name = "plasma rifle blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/plasmarifle)

/obj/item/book/granter/crafting_recipe/blueprint/tribeam
	name = "tribeam laser rifle blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/tribeam)

/obj/item/book/granter/crafting_recipe/blueprint/tribeam_stun
	name = "tribeam Stun rifle blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/tribeam_stun)

/obj/item/book/granter/crafting_recipe/blueprint/am_rifle
	name = "anti-materiel rifle blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/am_rifle)

/obj/item/book/granter/crafting_recipe/blueprint/citykiller
	name = "citykiller blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/city_killer)

/obj/item/book/granter/crafting_recipe/blueprint/rangemaster
	name = "colt rangemaster blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/rangemaster)

/obj/item/book/granter/crafting_recipe/blueprint/bozar
	name = "bozar blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/bozar)

/obj/item/book/granter/crafting_recipe/blueprint/m1garand
	name = "battle rifle blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/m1garand)

/obj/item/book/granter/crafting_recipe/blueprint/infiltrator
	name = "infiltrator blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/infiltrator)

/obj/item/book/granter/crafting_recipe/blueprint/lsw
	name = "lsw blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/gun/lsw)

/obj/item/book/granter/crafting_recipe/blueprint/m1carbine
	name = "m1 carbine blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/m1carbine)

/obj/item/book/granter/crafting_recipe/blueprint/pps
	name = "ppsh-41 blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/pps)

/obj/item/book/granter/crafting_recipe/blueprint/commando
	name = "commando carbine blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/commando)

/obj/item/book/granter/crafting_recipe/blueprint/armalite
	name = "armalite blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/armalite)

/obj/item/book/granter/crafting_recipe/blueprint/rangerrepeater
	name = "ranger repeater carbine"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/rangerlever)
/*
/obj/item/book/granter/crafting_recipe/blueprint/schmeisser
	name = "schmeisser blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/schmeisser)
*/
/obj/item/book/granter/crafting_recipe/blueprint/trapper
	name = "guide to minelaying"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/explosive/shrapnelmine, /datum/crafting_recipe/explosive/explomine, /datum/crafting_recipe/explosive/stingmine, /datum/crafting_recipe/explosive/pulsemine, /datum/crafting_recipe/explosive/stunmine)

/*
/obj/item/book/granter/crafting_recipe/blueprint/fnfal
	name = "fn fal blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/fnfal)

/obj/item/book/granter/crafting_recipe/blueprint/caws
	name = "h&k caws blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/caws)
*/

/obj/item/book/granter/crafting_recipe/blueprint/scoutcarbine
	name = "scout carbine blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/scoutcarbine)
/obj/item/book/granter/crafting_recipe/blueprint/magnum_revolver
	name = "Magnum Revolver blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/m2405)

/obj/item/book/granter/crafting_recipe/blueprint/neostead
	name = "neostead 2000 blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/neostead)

/obj/item/book/granter/crafting_recipe/blueprint/gauss
	name = "gauss rifle blueprint"
	icon_state = "blueprint2"
	crafting_recipe_types = list(/datum/crafting_recipe/gaussrifle)

/obj/item/book/granter/crafting_recipe/manual/denvr
	name = "den vr configuration"
	icon_state = "book"
	remarks = list("Never make dreams...", "Don't pick from an empty list...", "Runtimes are not good for cardio...", "Report an issue to a nearby technician, and expect to be told to post it to their terminal...", "Probably don't adjust the default safety settings.", "Clean up any messes left in the pod before the next use.")
	crafting_recipe_types = list(/datum/crafting_recipe/set_vrboard/den)

/obj/item/book/granter/crafting_recipe/ODF
	name = "Weapons of Pahrump and the Eastwood Defense Force"
	desc = "a book detailing weapons used in the region and by the local town, it has lithiographed pictures of hand-drawn schematics for each weapon type"
	oneuse = TRUE
	crafting_recipe_types = list(/datum/crafting_recipe/policepistol, /datum/crafting_recipe/durathread_vest, /datum/crafting_recipe/policerifle, /datum/crafting_recipe/steelbib/heavy, /datum/crafting_recipe/armyhelmetheavy, /datum/crafting_recipe/huntingshotgun)
	remarks = list("Looks like Eastwood hand-crafts replicas from a pre-war police armory", "Some of these weapons are more than 200 years old....", "Duct tape really can hold it together!", "So that is how you laminate armor sheets together", "Looks like you can beat metal into just the right shape to replace the bits")


/obj/item/book/granter/trait/tagger
	name = "Picket Fences"
	desc = "A guide to home decor! The American Dream might be dead and the white picket fences might be caked in rads, but at least you can read about it!"
	oneuse = TRUE
	granted_trait = TRAIT_TAGGER
	traitname = "tagger"
	remarks = list("Just two tins of paint is enough for your whole house!", "Move your sofa to the left three paces, and you've discovered Feng Shui! Please report to the nearest police station.", "Your neighbours got a new BBQ and is hosting one at the weekend! Here's what you do...")

/obj/item/book/granter/trait/chemistry
	name = "Big Book of Science"
	desc = "This heavy textbook can teach basic chemistry, but saw more use as a blunt weapon shortly after the Collapse."
	oneuse = TRUE
	granted_trait = TRAIT_CHEMWHIZ
	traitname = "chemistry"
	rank_quirks = list(/datum/quirk/chemwhiz_rank1, /datum/quirk/chemwhiz_rank2, /datum/quirk/chemwhiz_rank3) //overlaps with the Chemist perk family - see /obj/item/book/granter/trait/rank/chemist
	remarks = list("Always ensure a safe working environment, promptly clean any chemical mess.", "Improperly stored chemicals can quickly lead to safety hazards.", "Do not abuse chemicals for recreational use in the laboratory!", "Labcoats and goggles not only protect you from burns, but give an aura of authority.", "Keep your laboratory clean and organized, utilize cabinets and shelves.", "Potassium and water should not be mixed, or they will react violently.")
	crafting_recipe_types = list(
		/datum/crafting_recipe/jet,
		/datum/crafting_recipe/turbo,
		/datum/crafting_recipe/psycho,
		/datum/crafting_recipe/medx,
		/datum/crafting_recipe/medx/chemistry,
		/datum/crafting_recipe/stimpak/chemistry,
		/datum/crafting_recipe/stimpak5/chemistry,
		/datum/crafting_recipe/buffout,
		/datum/crafting_recipe/steady)

/obj/item/book/granter/trait/bigleagues
	name = "Grognak the Barbarian"
	desc = "A pulp fiction paperback detailing the adventures of a violent barbarian. Surprisingly, this was sold to children."
	oneuse = TRUE
	granted_trait = TRAIT_BIG_LEAGUES
	traitname = "hitting things"
	remarks = list("Grognak hit the Death Knight only once, but that was enough.", "Grognak is surprisingly agile, never committing too heavily on an attack, dancing between his enemies.", "Grognak isn't good at talking, but he knows it has its place. He has friends to talk for him.", "Other barbarians might change their weapons, but Grognak could never leave his beloved axe.")

/obj/item/book/granter/trait/specopguide
	name = "Special Operation Guide"
	desc = "A book about how to never miss again!."
	granted_trait = TRAIT_INSANE_AIM
	traitname = "perfect shooting"
	remarks = list("Switching to your sidearm is always faster than reloading.", "Use a bola to slow down your target.", "A smoke grenade will make the enemy drop small item that they're holding", "Never chase an enemy alone even if you think you're winning.")

/obj/item/book/granter/trait/lowsurgery
	name = "First Aid Pamphlet"
	desc = "A flimsy collection of vital tips and tricks for the average American with a sudden injury."
	oneuse = TRUE
	granted_trait = TRAIT_SURGERY_LOW
	traitname = "minor surgery"
	remarks = list("Keep your hands and any injuries clean!", "While bandages help to seal a wound, they do not heal a wound.", "Remain calm, focus on the task at hand, stop the bleeding.", "An open wound can lead to easy infection of said wound.", "Keep track of your home's first aid kit, restock used components regularly.", "If a body part has been lost, ice and transport it with the injured to a hospital.",)

/obj/item/book/granter/trait/lowsurgery/already_known(mob/user)
	if(HAS_TRAIT(user, TRAIT_SURGERY_MID) || HAS_TRAIT(user, TRAIT_SURGERY_HIGH))
		to_chat(user, "<span class ='notice'>This book is too basic for you!")
		return TRUE
	return ..()

/obj/item/book/granter/trait/midsurgery
	name = "D.C. Journal of Internal Medicine"
	desc = "A nearly intact guide on surgery for pre-collapse medical students and physicians."
	oneuse = TRUE
	granted_trait = TRAIT_SURGERY_MID
	traitname = "intermediate surgery"
	remarks = list("Sterilization is essential before and after surgery.", "Keep track of all your tools, double check body cavities.", "Ensure complete focus while operating on the patient.", "Cauterize incisions once the operation concludes.", "Spare organs and blood must be kept at a low temperature.", "Most prosthesis come with significant trade-offs, and maintenance costs.",)

/obj/item/book/granter/trait/midsurgery/already_known(mob/user)
	if(HAS_TRAIT(user, TRAIT_SURGERY_HIGH))
		to_chat(user, "<span class ='notice'>This book is too basic for you!")
		return TRUE
	return ..()

/obj/item/book/granter/trait/highsurgery
	name = "Trauma Surgery Compendium"
	desc = "A rare, meticulously preserved pre-war surgical textbook covering the most advanced trauma and cybernetic procedures known to medicine."
	oneuse = TRUE
	granted_trait = TRAIT_SURGERY_HIGH
	traitname = "advanced surgery"
	remarks = list("Cybernetic interfaces require microscopic precision...", "Advanced trauma care means stabilizing three failures at once...", "A steady hand is nothing without a steadier mind...", "The old masters wrote notes in the margins that the textbook itself wouldn't dare print...", "Master this, and there's little the human body can hide from you.")

/obj/item/book/granter/trait/techno
	name = "Dean's Electronics"
	desc = "A study book on the field of electronics. A note on the cover says that it is for the budding young electrician in everyone!"
	oneuse = TRUE
	granted_trait = TRAIT_TECHNOPHREAK
	traitname = "craftsmanship"
	rank_quirks = list(/datum/quirk/technophreak_rank1, /datum/quirk/technophreak_rank2, /datum/quirk/technophreak_rank3) //overlaps with the Science! perk family - see /obj/item/book/granter/trait/rank/science
	crafting_recipe_types = list(/datum/crafting_recipe/tribalradio, /datum/crafting_recipe/durathread_vest, /datum/crafting_recipe/enhancedecp, /datum/crafting_recipe/enhancedenergycell, /datum/crafting_recipe/enhancedmfcell)
	remarks = list("Troubleshooting is a systematic approach to problem solving, do not skip any steps in the process.", "Ensure you have all the required parts before you begin.", "Always wear personal protective equipment, electric shock can be fatal.", "Combustibles and sparks do not mix, store welding fuel in a safe location.", "Don't lose track of your tools, or you have a new problem to deal with.")

/obj/item/book/granter/trait/wirevision
	name = "Popular Electronics"
	desc = "An issue of Popular Electronics, dated January 1975. This one has a wiring guide for the Altair 8800 computer, and a few other projects to boot!"
	oneuse = TRUE
	granted_trait = TRAIT_WIREVISION
	traitname = "wirevision"
	remarks = list("Troubleshooting is a systematic approach to problem solving, do not skip any steps in the process.", "Ensure you have all the required parts before you begin.", "Don't lose track of your tools, or you have a new problem to deal with.", "Make sure you check the colouring of wires extremely carefully- you don't want to be mixing up yellow and lime, or purple and indigo!")

/obj/item/book/granter/trait/trekking
	name = "Wasteland Survival Guide"
	desc = "This indispensable guidebook contains everything that a survivor in the wasteland would need to know."
	oneuse = TRUE
	granted_trait = TRAIT_HARD_YARDS
	traitname = "trekking"
	rank_quirks = list(/datum/quirk/modular/survivalist_rank1, /datum/quirk/modular/survivalist_rank2, /datum/quirk/modular/survivalist_rank3) //overlaps with the Survivalist perk family - see /obj/item/book/granter/trait/rank/survivalist
	remarks = list("Tribes and gangs often hide the best loot in the back room.", "Radiation is best avoided entirely, but it helps to carry spare rad-x.", "Whether ancient or recent, landmines are still a threat, and readers should look out for them.", "Injuries and open bleeding make it harder to travel, always carry spare medical supplies.", "Most animals are simple-minded, and can be led into easy lines of fire.")

/obj/item/book/granter/trait/pa_wear
	name = "US Army: Mechanized Infantry Handbook"
	desc = "A battered olive-green handbook, detailing lessons to ancient mechanized US Army infantry units."
	oneuse = TRUE
	granted_trait = TRAIT_PA_WEAR
	traitname = "Power Armor"
	remarks = list("Daily maintenance is essential, clean and repair your suit often.", "Don't let overconfidence kill you, you are not invincible.", "Mechanized infantry should always be supported by regular infantry.", "You move slowly, pay attention to your position relative to the enemy.", "You are always vulnerable to ambush, do not rest in the field.", "AP rounds will shred your suit, you are not invincible.")

/obj/item/book/granter/trait/pilot
	name = "Vertibird Valkiries : The Balkan War"
	desc = "A comic book, with a guide to learn how to fly vertibirds. And balloons."
	oneuse = TRUE
	granted_trait = TRAIT_PILOT
	traitname = "Pilot"
	remarks = list("You feel the need for speed.", "The transition between horizontal and vertical flight is tricky, rotor angle is key.", "Stalling is a risk", "Yo buddy, Still alive ?", "Watch out, the skys are yours.", "... Hold on, there is a page on baloons ?!",)

/obj/item/book/granter/trait/explosives
	name = "Industrial Society and Its Future"
	desc = "This lengthy manifesto happens to contain a variety of valuable knowledge on how to craft explosives of all kinds."
	oneuse = TRUE
	granted_trait = TRAIT_EXPLOSIVE_CRAFTING
	traitname = "explosive crafting"
	rank_quirks = list(/datum/quirk/explosive_crafting_rank1, /datum/quirk/explosive_crafting_rank2, /datum/quirk/explosive_crafting_rank3) //overlaps with the Demolition Expert perk family - see /obj/item/book/granter/trait/rank/demolitions
	remarks = list("If you want to get started making bombs, you're going to need a lot of igniters and black powder.", "Did a Follower write this book, or something?", "All thermite takes is some aluminum and iron.", "Coconut shells make acceptable grenade casings in a pinch.")
	crafting_recipe_types = list(/datum/crafting_recipe/frag_shrapnel, /datum/crafting_recipe/stinger, /datum/crafting_recipe/flashbang,
/datum/crafting_recipe/smokebomb, /datum/crafting_recipe/rocket_base, /datum/crafting_recipe/weakrocket)

/obj/item/book/granter/trait/explosives_advanced
	name = "Advanced Techniques for Winning at Postal Chess"
	desc = "Author: Ted Kaczynski."
	oneuse = TRUE
	granted_trait = TRAIT_ADVANCED_EXPLOSIVE_CRAFTING
	traitname = "advanced explosive crafting"
	remarks = list("Is this actually a legal chess move...?", "If you hook electronic parts up to a flux capacitor-oh, that makes a lot of sense, actually.", "Radium? What would you use radium f-oh no.", "Why would anyone actually publish this?")
	crafting_recipe_types = list(/datum/crafting_recipe/incendiary, /datum/crafting_recipe/concussion, /datum/crafting_recipe/radgrenade, /datum/crafting_recipe/empgrenade, /datum/crafting_recipe/incendiaryrocket, /datum/crafting_recipe/strongrocket, /datum/crafting_recipe/frag_shrapnel, /datum/crafting_recipe/stinger, /datum/crafting_recipe/flashbang,
/datum/crafting_recipe/smokebomb, /datum/crafting_recipe/rocket_base, /datum/crafting_recipe/weakrocket)

/obj/item/book/granter/trait/gunslinger
	name = "Tycho: Life of a Lawman"
	desc = "The memoirs of a self-acclaimed companion to a mythical folk hero, between the blustering and tales of Texas Rangers there are snippets of useful information."
	oneuse = TRUE
	granted_trait = TRAIT_NICE_SHOT
	traitname = "gunslinging"
	remarks = list("Engravings offer no tactical advantage whatsoever!", "I love to reload during battle.", "There's nothing like the feeling of slamming a long silver bullet into a well greased chamber.", "It doesn't feel right to shoot an unarmed man, but you get over it.", "He was pretty good, but I was better. At least, so I thought.", "The moment any truth is passed on, it starts turning into fiction. The problem is, fiction inspires people more than facts.")

/obj/item/book/granter/trait/medical
	name = "Medical Booklet"
	desc = "An instruction manual on basic medicine!"
	granted_trait = null
	pages_to_mastery = 0
	time_per_page = 0

/obj/item/book/granter/trait/medical/attack_self(mob/user)
	var/list/choices = list("Big Book of Science","First Aid Pamphlet")
	if(granted_trait == null)
		var/choice = input("Choose a trait:") in choices
		switch(choice)
			if(null)
				return 0
			if("First Aid Pamphlet")
				granted_trait = TRAIT_SURGERY_LOW
				traitname = "minor surgery"
				remarks = list("Keep your hands and any injuries clean!", "While bandages help to seal a wound, they do not heal a wound.", "Remain calm, focus on the task at hand, stop the bleeding.", "An open wound can lead to easy infection of said wound.", "Keep track of your home's first aid kit, restock used components regularly.", "If a body part has been lost, ice and transport it with the injured to a hospital.",)
			if("Big Book of Science")
				granted_trait = TRAIT_CHEMWHIZ
				traitname = "chemistry"
				crafting_recipe_types = list(/datum/crafting_recipe/jet, /datum/crafting_recipe/turbo, /datum/crafting_recipe/psycho, /datum/crafting_recipe/medx, /datum/crafting_recipe/medx/chemistry, /datum/crafting_recipe/buffout, /datum/crafting_recipe/steady)
				rank_quirks = list(/datum/quirk/chemwhiz_rank1, /datum/quirk/chemwhiz_rank2, /datum/quirk/chemwhiz_rank3) //overlaps with the Chemist perk family - see /obj/item/book/granter/trait/rank/chemist
				remarks = list("Always ensure a safe working environment, promptly clean any chemical mess.", "Improperly stored chemicals can quickly lead to safety hazards.", "Do not abuse chemicals for recreational use in the laboratory!", "Labcoats and goggles not only protect you from burns, but give an aura of authority.", "Keep your laboratory clean and organized, utilize cabinets and shelves.", "Potassium and water should not be mixed, or they will react violently.")
	return ..()


/obj/item/book/granter/trait/selection
	name = "Burned Book"
	desc = "Pulled from the ashes of the old world, it feels warm to the touch. It looks to be in poor condition."
	granted_trait = null
	pages_to_mastery = 0
	time_per_page = 0

/obj/item/book/granter/trait/selection/attack_self(mob/user)
	var/list/choices = list("Big Book of Science","Dean's Electronics","Grognak the Barbarian","First Aid Pamphlet","Wasteland Survival Guide")
	if(granted_trait == null)
		var/choice = input("Choose a trait:") in choices
		switch(choice)
			if(null)
				return 0
			if("Wasteland Survival Guide")
				granted_trait = TRAIT_HARD_YARDS
				traitname = "trekking"
				rank_quirks = list(/datum/quirk/modular/survivalist_rank1, /datum/quirk/modular/survivalist_rank2, /datum/quirk/modular/survivalist_rank3) //overlaps with the Survivalist perk family - see /obj/item/book/granter/trait/rank/survivalist
				remarks = list("Tribes and gangs often hide the best loot in the back room.", "Radiation is best avoided entirely, but it helps to carry spare rad-x.", "Whether ancient or recent, landmines are still a threat, and readers should look out for them. Their detonators can be removed with a screwdriver.", "Injuries and open bleeding make it harder to travel, always carry spare medical supplies.", "Most animals are simple-minded, and can be led into easy lines of fire.")
			if("First Aid Pamphlet")
				granted_trait = TRAIT_SURGERY_LOW
				traitname = "minor surgery"
				remarks = list("Keep your hands and any injuries clean!", "While bandages help to seal a wound, they do not heal a wound.", "Remain calm, focus on the task at hand, stop the bleeding.", "An open wound can lead to easy infection of said wound.", "Keep track of your home's first aid kit, restock used components regularly.", "If a body part has been lost, ice and transport it with the injured to a hospital.",)
			if("Big Book of Science")
				granted_trait = TRAIT_CHEMWHIZ
				traitname = "chemistry"
				rank_quirks = list(/datum/quirk/chemwhiz_rank1, /datum/quirk/chemwhiz_rank2, /datum/quirk/chemwhiz_rank3) //overlaps with the Chemist perk family - see /obj/item/book/granter/trait/rank/chemist
				remarks = list("Always ensure a safe working environment, promptly clean any chemical mess.", "Improperly stored chemicals can quickly lead to safety hazards.", "Do not abuse chemicals for recreational use in the laboratory!", "Labcoats and goggles not only protect you from burns, but give an aura of authority.", "Keep your laboratory clean and organized, utilize cabinets and shelves.", "Potassium and water should not be mixed, or they will react violently.")
			if("Dean's Electronics")
				granted_trait = TRAIT_TECHNOPHREAK
				traitname = "craftsmanship"
				rank_quirks = list(/datum/quirk/technophreak_rank1, /datum/quirk/technophreak_rank2, /datum/quirk/technophreak_rank3) //overlaps with the Science! perk family - see /obj/item/book/granter/trait/rank/science
				remarks = list("Troubleshooting is a systematic approach to problem solving, do not skip any steps in the process.", "Ensure you have all the required parts before you begin.", "Always wear personal protective equipment, electric shock can be fatal.", "Combustibles and sparks do not mix, store welding fuel in a safe location.", "Don't lose track of your tools, or you have a new problem to deal with.")
			if("Grognak the Barbarian")
				granted_trait = TRAIT_BIG_LEAGUES
				traitname = "hitting things"
				remarks = list("Grognak hit the Death Knight only once, but that was enough.", "Grognak is surprisingly agile, never committing too heavily on an attack, dancing between his enemies.", "Grognak isn't good at talking, but he knows it has its place. He has friends to talk for him.", "Other barbarians might change their weapons, but Grognak could never leave his beloved axe.")

	if(!length(rank_quirks) && HAS_TRAIT(user, granted_trait))
		to_chat(user, "<span class ='notice'>You already have all the insight you need about [traitname].")
		granted_trait = null
		return FALSE

	return ..()

//TRIBAL BOOKS

/obj/item/book/granter/trait/selection/tribal
		name = "Book of Ancient Knowledge"
		desc = "A compendium of knowledge passed down from the elders. It looks to be in poor condition."

/obj/item/book/granter/trait/selection/tribal/attack_self(mob/user)
	var/list/choices = list("Hit Them With Sticks","Technophilia","Pugilist","Padded Feet","Veteran Table Climber","Basic Surgery")
	if(granted_trait == null)
		var/choice = input("Choose a trait:") in choices
		switch(choice)
			if(null)
				return 0
			if("Hit Them With Sticks")
				granted_trait = TRAIT_BIG_LEAGUES
				traitname = "fighting with melee weapons"
			if("Technophilia")
				granted_trait = TRAIT_TECHNOPHREAK
				traitname = "technology and crafting"
			if("Pugilist")
				granted_trait = TRAIT_IRONFIST
				traitname = "using your fists"
			if("Padded Feet")
				granted_trait = TRAIT_LIGHT_STEP
				traitname = "treading carefully"
			if("Veteran Table Climber")
				granted_trait = TRAIT_FREERUNNING
				traitname = "....climbing tables"
			if("Basic Surgery")
				granted_trait = TRAIT_SURGERY_LOW
				traitname = "basic surgery"
			if("Desert Affinity")
				granted_trait = TRAIT_HARD_YARDS
				traitname = "trekking"

	if(HAS_TRAIT(user, granted_trait))
		to_chat(user, "<span class ='notice'>You already have all the insight you need about [traitname].")
		granted_trait = null
		return FALSE

	return ..()

/obj/item/book/granter/crafting_recipe/tribal
	name = "Tribal traditions"
	desc = "A book of traditions passed down through generations within the tribe."
	crafting_recipe_types = list(
		/datum/crafting_recipe/tribalwar/lighttribe,
		/datum/crafting_recipe/tribalwar/heavytribe,
		/datum/crafting_recipe/healpoultice,
		/datum/crafting_recipe/healpoultice5,
		//datum/crafting_recipe/redpotion,
		//datum/crafting_recipe/bluepotion,
		//datum/crafting_recipe/greenpotion,
		/datum/crafting_recipe/warmace)

/obj/item/book/granter/trait/tribaltraditions
	name = "Tribal Traditions Booklet"
	desc = "An instruction manual on your tribes garments!"
	oneuse = TRUE
	granted_trait = null
	pages_to_mastery = 0
	time_per_page = 0

/obj/item/book/granter/trait/tribaltraditions/attack_self(mob/user)
	var/list/choices = list("Dead Horses traditions","White Legs traditions","Rustwalkers traditions","Eighties traditions","Sorrows traditions","Wayfarer traditions","Bone Dancer traditions")
	if(granted_trait == null)
		var/choice = input("Choose a trait:") in choices
		switch(choice)
			if(null)
				return 0

			if("White Legs traditions")
				traitname = "White Legs traditions"
				granted_trait = TRAIT_WHITELEGS_TRAD
				crafting_recipe_types = list(
					/datum/crafting_recipe/tribalwar/whitelegs/lightarmour,
					/datum/crafting_recipe/tribalwar/whitelegs/armour,
					/datum/crafting_recipe/tribalwar/whitelegs/garb,
					/datum/crafting_recipe/tribalwar/whitelegs/femalegarb,
					/datum/crafting_recipe/tribalwar/whitelegs/heavyarmour
					)

			if("Dead Horses traditions")
				traitname = "Dead Horses traditions"
				granted_trait = TRAIT_DEADHORSES_TRAD
				crafting_recipe_types = list(
					/datum/crafting_recipe/tribalwar/deadhorses/lightarmour,
					/datum/crafting_recipe/tribalwar/deadhorses/armour,
					/datum/crafting_recipe/tribalwar/deadhorses/garb,
					/datum/crafting_recipe/tribalwar/deadhorses/femalegarb,
					/datum/crafting_recipe/tribalwar/deadhorses/heavyarmour
					)

			if("Rustwalkers traditions")
				traitname = "Rustwalkers traditions"
				granted_trait = TRAIT_RUSTWALKERS_TRAD
				crafting_recipe_types = list(
					/datum/crafting_recipe/tribalwar/rustwalkers/lightarmour,
					/datum/crafting_recipe/tribalwar/rustwalkers/armour,
					/datum/crafting_recipe/tribalwar/rustwalkers/garb,
					/datum/crafting_recipe/tribalwar/rustwalkers/femalegarb,
					/datum/crafting_recipe/tribalwar/rustwalkers/heavyarmour
					)

			if("Eighties traditions")
				traitname = "Eighties traditions"
				granted_trait = TRAIT_EIGHTIES_TRAD
				crafting_recipe_types = list(
					/datum/crafting_recipe/tribalwar/eighties/lightarmour,
					/datum/crafting_recipe/tribalwar/eighties/armour,
					/datum/crafting_recipe/tribalwar/eighties/garb,
					/datum/crafting_recipe/tribalwar/eighties/femalegarb,
					/datum/crafting_recipe/tribalwar/eighties/heavyarmour
					)

			if("Sorrows traditions")
				traitname = "Sorrows traditions"
				granted_trait = TRAIT_SORROWS_TRAD
				crafting_recipe_types = list(
					/datum/crafting_recipe/tribalwar/sorrows/armour,
					/datum/crafting_recipe/tribalwar/sorrows/garb,
					/datum/crafting_recipe/tribalwar/sorrows/femalegarb,
					/datum/crafting_recipe/tribalwar/sorrows/yaoguaigauntlet
					)

			if("Wayfarer traditions")
				traitname = "Wayfarer traditions"
				granted_trait = TRAIT_WAYFARER_TRAD
				crafting_recipe_types = list(
					/datum/crafting_recipe/tribalwar/lighttribe,
					/datum/crafting_recipe/tribalwar/heavytribe,
					/datum/crafting_recipe/warmace
					)

			if("Bone Dancer traditions")
				traitname = "Bone Dancer traditions"
				granted_trait = TRAIT_BONEDANCER_TRAD
				crafting_recipe_types = list(
					/datum/crafting_recipe/tribalwar/bone/lightarmour,
					/datum/crafting_recipe/tribalwar/bone/armour,
					/datum/crafting_recipe/tribalwar/bone/heavyarmour,
					/datum/crafting_recipe/tribalwar/bone/garb,
					/datum/crafting_recipe/tribalwar/bone/helmet
					)

			if("Ex Tribal Traditions")
				traitname = "Ex Tribal"
				granted_trait = TRAIT_FORMER_TRIBAL
				crafting_recipe_types = list(
					///datum/crafting_recipe/tribal/bonetalisman,
					/datum/crafting_recipe/spearfisher,
					/datum/crafting_recipe/bitterdrink,
					/datum/crafting_recipe/bitterdrink5,
					/datum/crafting_recipe/healpoultice,
					/datum/crafting_recipe/healpoultice5,
					//datum/crafting_recipe/redpotion,
					//datum/crafting_recipe/bluepotion,
					//datum/crafting_recipe/greenpotion,
					/datum/crafting_recipe/food/pemmican,
					/datum/crafting_recipe/tribal/bonebag
					)

	if(HAS_TRAIT(user, granted_trait))
		to_chat(user, "<span class ='notice'>You already have all the insight you need about [traitname].")
		granted_trait = null
		return FALSE

	return ..()

/obj/item/book/granter/crafting_recipe/tribal/whitelegs
	name = "White Legs traditions"
	crafting_recipe_types = list(/datum/crafting_recipe/tribalwar/whitelegs/lightarmour, /datum/crafting_recipe/tribalwar/whitelegs/armour, /datum/crafting_recipe/tribalwar/whitelegs/garb,
								/datum/crafting_recipe/tribalwar/whitelegs/femalegarb, /datum/crafting_recipe/tribalwar/whitelegs/heavyarmour)

/obj/item/book/granter/crafting_recipe/tribal/deadhorses
	name = "Dead Horses traditions"
	crafting_recipe_types = list(/datum/crafting_recipe/tribalwar/deadhorses/lightarmour, /datum/crafting_recipe/tribalwar/deadhorses/armour, /datum/crafting_recipe/tribalwar/deadhorses/garb,
								/datum/crafting_recipe/tribalwar/deadhorses/femalegarb, /datum/crafting_recipe/tribalwar/deadhorses/heavyarmour)

/obj/item/book/granter/crafting_recipe/tribal/rustwalkers
	name = "Rustwalkers traditions"
	crafting_recipe_types = list(/datum/crafting_recipe/tribalwar/rustwalkers/lightarmour, /datum/crafting_recipe/tribalwar/rustwalkers/armour, /datum/crafting_recipe/tribalwar/rustwalkers/garb,
								/datum/crafting_recipe/tribalwar/rustwalkers/femalegarb, /datum/crafting_recipe/tribalwar/rustwalkers/heavyarmour)

/obj/item/book/granter/crafting_recipe/tribal/eighties
	name = "Eighties traditions"
	crafting_recipe_types = list(/datum/crafting_recipe/tribalwar/eighties/lightarmour, /datum/crafting_recipe/tribalwar/eighties/armour, /datum/crafting_recipe/tribalwar/eighties/garb,
								/datum/crafting_recipe/tribalwar/eighties/femalegarb, /datum/crafting_recipe/tribalwar/eighties/heavyarmour)

/obj/item/book/granter/crafting_recipe/tribal/sorrows
	name = "Sorrows traditions"
	crafting_recipe_types = list(/datum/crafting_recipe/tribalwar/sorrows/armour, /datum/crafting_recipe/tribalwar/sorrows/garb, /datum/crafting_recipe/tribalwar/sorrows/femalegarb,
								/datum/crafting_recipe/tribalwar/sorrows/yaoguaigauntlet)

/obj/item/book/granter/crafting_recipe/tribal/wayfarer
	name = "Wayfarer traditions"
	crafting_recipe_types = list(/datum/crafting_recipe/tribalwar/lighttribe, /datum/crafting_recipe/tribalwar/heavytribe, /datum/crafting_recipe/warmace)

/obj/item/book/granter/crafting_recipe/tribal/bone
	name = "Bone Dancer traditions"
	crafting_recipe_types = list(/datum/crafting_recipe/tribalwar/bone/lightarmour,/datum/crafting_recipe/tribalwar/bone/armour, /datum/crafting_recipe/tribalwar/bone/heavyarmour,
								/datum/crafting_recipe/tribalwar/bone/garb,/datum/crafting_recipe/tribalwar/bone/helmet)

/obj/item/book/granter/crafting_recipe/bitters
	name = "Healing techniques of the midwestern tribes"
	desc = "An old book written by a missionary studying the postwar tribes of the midwest."
	remarks = list("Grind into a fine paste...", "Dilute in just enough water...", "Filter out the fibers...", "Do not boil for too long...")
	crafting_recipe_types = list(
		/datum/crafting_recipe/bitterdrink,
		/datum/crafting_recipe/bitterdrink5,
		/datum/crafting_recipe/healpoultice,
		/datum/crafting_recipe/healpoultice5)

/obj/item/book/granter/crafting_recipe/poultice
	name = "On the subject of healing poultice"
	desc = "An old book written by a missionary studying the postwar tribes of the midwest."
	remarks = list("Grind into a fine paste...", "Dilute in just enough water...", "Filter out the fibers...", "Do not boil for too long...")
	crafting_recipe_types = list(
		/datum/crafting_recipe/healpoultice,
		/datum/crafting_recipe/healpoultice5)
