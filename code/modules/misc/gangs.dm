// Fallout Gangs

// Names that serve as a blacklist to prevent inappropiate or duplicit gang names
GLOBAL_LIST_INIT(gang_names, list ( \
"raider", \
"raiders", \
"great khan", \
"great khans", \
"den mob", \
"gang", \
"gangs", \
))

//Which social factions are allowed to join gangs?
GLOBAL_LIST_INIT(allowed_gang_factions, list (FACTION_RAIDERS, FACTION_TRIBE, FACTION_MERCENARY,FACTION_WASTELAND))

// List of all existing gangs
GLOBAL_LIST_EMPTY(all_gangs)

//Great Khans
GLOBAL_DATUM_INIT(greatkhans, /datum/gang/greatkhans, new)

GLOBAL_DATUM_INIT(denmob, /datum/gang/denmob, new)

/datum/gang
	var/name = "gang"
	var/kind = "gang" //What its members call it
	var/welcome_text = null //Shown text upon gang joining
	var/color = "#ff0000" //Red is a default gang color
	var/leader = null //Leader of this gang
	var/list/members = list()
	var/obj/item/device/gangtool/assigned_tool //Unique gangtool that the gang is using
	var/influence = 0 //Currency in the gangtool
	var/round_start = FALSE //Is this gang a round-start gang?
	var/boss_item_list
	var/list/boss_items = list(
		/datum/gang_item/equipment/spraycan,
		/datum/gang_item/equipment/emp,
		/datum/gang_item/equipment/necklace,

		/datum/gang_item/weapon/switchblade,
		/datum/gang_item/weapon/slugger,
		/datum/gang_item/weapon/type17,
		/datum/gang_item/weapon/uzi,
		/datum/gang_item/equipment/stinger,
		/datum/gang_item/equipment/he,
		/datum/gang_item/equipment/jammer,

		/datum/gang_item/clothing/prostitute_dress,
		/datum/gang_item/clothing/hat,
		/datum/gang_item/clothing/glasses/sunglasses,

		/datum/gang_item/clothing/raider_uniform,
		/datum/gang_item/clothing/jester_uniform,
		/datum/gang_item/clothing/soviet_uniform,
		/datum/gang_item/clothing/biker_uniform,
		/datum/gang_item/clothing/chairmen_uniform,
		
		/datum/gang_item/equipment/bundleelguapo,
		/datum/gang_item/equipment/bundleanarchist,
		/datum/gang_item/equipment/bundlegunner,
		/datum/gang_item/equipment/bundledenboss,
	)

//Round-start gangs
/datum/gang/greatkhans
	name = "Great Khans"
	color = "#b07f43"
	round_start = TRUE
	boss_items = list(
		/datum/gang_item/weapon/spikedbaseball,
		/datum/gang_item/weapon/greasegun,
		/datum/gang_item/weapon/uzi,
		/datum/gang_item/weapon/brass,

		/datum/gang_item/equipment/emp,
		/datum/gang_item/equipment/stinger,
		/datum/gang_item/equipment/he,

		/datum/gang_item/equipment/necklace,
		/datum/gang_item/clothing/prostitute_dress,
		/datum/gang_item/clothing/hat,
		/datum/gang_item/clothing/glasses/sunglasses
	)
/datum/gang/denmob
	name = "Den Mob"
	color = "#fcfdaa"
	round_start = TRUE
	boss_items = list(
		/datum/gang_item/equipment/spraycan,
		/datum/gang_item/equipment/mentats,
		/datum/gang_item/equipment/fixer,
		/datum/gang_item/equipment/emp,
		/datum/gang_item/equipment/necklace,

		/datum/gang_item/weapon/switchblade,
		/datum/gang_item/weapon/greasegun,
		/datum/gang_item/clothing/glasses/sunglasses,
		/datum/gang_item/weapon/type17
	)

/datum/gang/New(starting_members, starting_leader)
	. = ..()
	if(starting_leader)
		add_leader(starting_leader)
	if(starting_members)
		if(islist(starting_members))
			for(var/mob/living/L in starting_members)
				add_member(L)
		else
			add_member(starting_members)

/datum/gang/proc/is_solo()
	return members.len == 1

/datum/gang/proc/add_leader(mob/living/carbon/new_leader)
	leader = new_leader

	remove_verb(new_leader,/mob/living/proc/assumeleader)

	add_verb(new_leader,/mob/living/proc/invitegang)
	add_verb(new_leader,/mob/living/proc/removemember)
	add_verb(new_leader,/mob/living/proc/transferleader)
	add_verb(new_leader,/mob/living/proc/setwelcome)
	if(!round_start)
		add_verb(new_leader,/mob/living/proc/setcolor)
	add_verb(new_leader,/mob/living/proc/leavegang)
	to_chat(new_leader, span_notice("You have become a new leader of the [name]! You can now invite and remove members at will. You have also received a Gangtool device that allows you to buy a special gear for you and your gang."))

	var/obj/item/device/gangtool/gangtool = new(new_leader)
	gangtool.gang = new_leader.gang
	assigned_tool = gangtool

	var/list/slots = list (
		"backpack" = SLOT_IN_BACKPACK,
		"left pocket" = SLOT_L_STORE,
		"right pocket" = SLOT_R_STORE
	)

	var/where = new_leader.equip_in_one_of_slots(gangtool, slots, FALSE)
	if(!where)
		gangtool.forceMove(get_turf(new_leader))

	if(assigned_tool)
		var/obj/item/device/gangtool/tool = assigned_tool
		tool.name = "[initial(tool.name)] - [name]"

/datum/gang/proc/remove_leader(mob/living/carbon/old_leader)
	leader = null
	remove_verb(old_leader,/mob/living/proc/invitegang)
	remove_verb(old_leader,/mob/living/proc/removemember)
	remove_verb(old_leader,/mob/living/proc/transferleader)
	remove_verb(old_leader,/mob/living/proc/setwelcome)
	if(!round_start)
		remove_verb(old_leader,/mob/living/proc/setcolor)
	add_verb(old_leader,/mob/living/proc/assumeleader)
	to_chat(old_leader, span_warning("You are no longer the leader of the [name]!"))
	if(assigned_tool)
		assigned_tool.audible_message(span_warning("With a change of the [name] leadership, [assigned_tool] ceases to function and self-destructs!"))
		qdel(assigned_tool)

/datum/gang/proc/add_member(mob/living/carbon/new_member)
	members |= new_member
	new_member.faction |= "[name]-gang"
	remove_verb(new_member,/mob/living/proc/creategang)

	add_verb(new_member,/mob/living/proc/leavegang)

	add_verb(new_member,/mob/living/proc/assumeleader)
	to_chat(new_member, span_notice("You are now a member of the [name]! Everyone can recognize your gang membership now."))
	if(welcome_text)
		to_chat(new_member, "<span class='notice'>Welcome text: </span><span class='purple'>[welcome_text]</span>")

/datum/gang/proc/remove_member(mob/living/carbon/member)
	members -= member
	member.gang = null
	member.faction -= "[name]-gang"
	add_verb(member,/mob/living/proc/creategang)
	remove_verb(member,/mob/living/proc/leavegang)
	remove_verb(member,/mob/living/proc/assumeleader)
	to_chat(member, span_warning("You are no longer a member of the [name]!"))

	if(!members.len && !round_start)
		GLOB.gang_names -= lowertext(name)
		GLOB.all_gangs -= src
		qdel(src)

// Gangs and tribes only differ in what they are called and which verbs they give, so all of those verbs come down to these.

/// People in view: the ones who can be asked to join our gang, or the ones who are in it
/mob/living/proc/gang_targets(joining)
	. = list()
	for(var/mob/living/carbon/target in oview(src))
		if(!joining)
			if(gang && target.gang == gang && target.stat != DEAD)
				. += target
		else if(!target.stat && target.mind && target.client && !target.gang && (target.social_faction in GLOB.allowed_gang_factions))
			. += target

/mob/living/proc/leads_gang()
	var/datum/gang/G = gang
	return istype(G) && G.leader == src

/mob/living/proc/found_gang(new_name, path = /datum/gang)
	if(gang)
		to_chat(src, span_warning("You have to leave the one you are in first!"))
		return
	new_name = sanitize(trim(copytext_char(new_name, 1, 30)))
	if(!length(new_name))
		return
	if(lowertext(new_name) in GLOB.gang_names)
		to_chat(src, span_notice("This name is already taken!"))
		return
	GLOB.gang_names |= lowertext(new_name)
	var/datum/gang/G = new path
	G.name = new_name
	GLOB.all_gangs |= G
	gang = G
	to_chat(src, span_notice("You have created [G.name]!"))
	G.add_member(src)
	G.add_leader(src)

/mob/living/proc/invite_to_gang(mob/living/carbon/C)
	if(!leads_gang() || !(C in gang_targets(TRUE)))
		return
	var/datum/gang/G = gang
	C.invite("gang", "[src] invites you to join the [G.name].", CALLBACK(C, PROC_REF(join_gang), G), CALLBACK(C, PROC_REF(refuse_gang), G))
	to_chat(src, span_notice("You invite [C] to the [G.name]."))

/mob/living/proc/join_gang(datum/gang/G)
	if(QDELETED(G) || gang)
		return
	visible_message(span_notice("[src] accepted an offer to join the [G.name]!"), span_notice("You agree to join the [G.name]!"))
	G.add_member(src)
	gang = G

/mob/living/proc/refuse_gang(datum/gang/G)
	if(!QDELETED(G))
		visible_message(span_warning("[src] refused an offer to join the [G.name]!"), span_warning("You refused to join the [G.name]!"))

/mob/living/proc/quit_gang()
	var/datum/gang/G = gang
	if(!istype(G))
		return
	if(G.leader == src)
		G.remove_leader(src)
	G.remove_member(src)

/// Whether the place of the leader is free to take
/datum/gang/proc/needs_leader()
	var/mob/living/L = leader
	return !istype(L) || L.stat == DEAD || !L.client

/mob/living/proc/claim_gang()
	var/datum/gang/G = gang
	if(!istype(G) || G.leader == src)
		return
	if(!G.needs_leader())
		to_chat(src, span_warning("The leader is still alive and well!"))
		return
	if(G.leader)
		G.remove_leader(G.leader)
	G.add_leader(src)

/mob/living/proc/hand_over_gang(mob/living/H)
	if(!leads_gang() || !(H in gang_targets()) || H.stat || !H.mind || !H.client)
		return
	var/datum/gang/G = gang
	to_chat(src, span_notice("You have transferred the leadership of the [G.name] to [H.real_name]!"))
	to_chat(H, span_notice("You have received the leadership of the [G.name] from [real_name]!"))
	G.remove_leader(src)
	G.add_leader(H)

/mob/living/proc/kick_from_gang(mob/living/H)
	if(!leads_gang() || H == src || !(H in gang_targets()))
		return
	var/datum/gang/G = gang
	to_chat(src, span_notice("You have removed [H.real_name] from the [G.name]!"))
	to_chat(H, span_warning("You have been kicked from the [G.name] by [real_name]!"))
	G.remove_member(H)

/mob/living/proc/set_gang_welcome(text)
	if(!leads_gang())
		return
	var/datum/gang/G = gang
	G.welcome_text = sanitize(copytext_char(text, 1, 301))
	to_chat(src, span_notice("New members of the [G.name] will read that from now on."))

/mob/living/proc/set_gang_color(new_color)
	var/datum/gang/G = gang
	if(!leads_gang() || G.round_start)
		return
	G.color = sanitize_color(new_color)
	to_chat(src, span_notice("The [G.name] has a new color!"))

/mob/living/proc/invitegang()
	set name = "Invite To Gang"
	set desc = "Invite others to your gang. Only independent raiders in view can be offered to join!"
	set category = "Gang"

	invite_to_gang(f13_ask_list(src, "Who do you want to invite?", "Invite", gang_targets(TRUE)))

/mob/living/proc/creategang()
	set name = "Create Gang"
	set category = "Gang"

	if(f13_open(src, "gang"))
		return
	var/new_name = f13_ask_text(src, "Enter the name of your new gang!", "Gang name", max = 29)
	if(new_name)
		found_gang(new_name)

/mob/living/proc/leavegang()
	set name = "Leave Gang"
	set category = "Gang"

	if(!gang || f13_open(src, "gang"))
		return
	if(f13_confirm(src, "Are you sure you want to leave?", "Leave gang"))
		quit_gang()

/mob/living/proc/assumeleader()
	set name = "Assume Leadership"
	set desc = "Become a new gang leader if the old one is missing or dead."
	set category = "Gang"

	claim_gang()

/mob/living/proc/transferleader()
	set name = "Transfer Leadership"
	set desc = "Transfer your leader position to a different gang member in view."
	set category = "Gang"

	hand_over_gang(f13_ask_list(src, "Who will lead from now on?", "New leader", gang_targets()))

/mob/living/proc/removemember()
	set name = "Remove Member"
	set desc = "Remove an alive gang member from the gang in view."
	set category = "Gang"

	kick_from_gang(f13_ask_list(src, "Who do you want to remove?", "Remove", gang_targets()))

/mob/living/proc/setwelcome()
	set name = "Set Welcome Text"
	set desc = "Set a welcome text that will show to all new members of the gang upon joining."
	set category = "Gang"

	var/datum/gang/G = gang
	if(!leads_gang())
		return
	var/text = f13_ask_text(src, "What should new members read when they join?", "Welcome text", html_decode(G.welcome_text), 300)
	if(text)
		set_gang_welcome(text)

/mob/living/proc/setcolor()
	set name = "Choose Gang Color"
	set desc = "Set a color of your gang that will be visible on the gang members upon examine."
	set category = "Gang"

	var/datum/gang/G = gang
	if(!leads_gang())
		return
	var/new_color = f13_ask_color(src, "Members have this color when examined.", "Gang color", G.color)
	if(new_color)
		set_gang_color(new_color)
