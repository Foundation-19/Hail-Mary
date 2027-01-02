/datum/gang/tribe
	name = "tribe"
	kind = "tribe"
	color = "#28D780" //Change this later
	boss_items = list() //Populate this later

/datum/gang/tribe/add_leader(mob/living/carbon/new_leader)
	leader = new_leader

	remove_verb(new_leader,/mob/living/proc/assume_tribe_leader)

	add_verb(new_leader,/mob/living/proc/invite_tribe)
	add_verb(new_leader,/mob/living/proc/remove_tribe)
	add_verb(new_leader,/mob/living/proc/transfer_tribe_leader)
	add_verb(new_leader,/mob/living/proc/set_tribe_welcome)
	if(!round_start)
		add_verb(new_leader,/mob/living/proc/set_tribe_color)
	to_chat(new_leader, span_notice("You have become a new leader of the [name]! You can now invite and remove members at will."))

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

/datum/gang/tribe/remove_leader(mob/living/carbon/old_leader)
	leader = null
	remove_verb(old_leader,/mob/living/proc/invite_tribe)
	remove_verb(old_leader,/mob/living/proc/remove_tribe)
	remove_verb(old_leader,/mob/living/proc/transfer_tribe_leader)
	remove_verb(old_leader,/mob/living/proc/set_tribe_welcome)
	if(!round_start)
		remove_verb(old_leader,/mob/living/proc/set_tribe_color)
	add_verb(old_leader,/mob/living/proc/assume_tribe_leader)
	to_chat(old_leader, span_warning("You are no longer the leader of the [name]!"))

/datum/gang/tribe/add_member(mob/living/carbon/new_member)
	members |= new_member
	new_member.faction |= "[name]-gang"
	remove_verb(new_member,/mob/living/proc/create_tribe)

	add_verb(new_member,/mob/living/proc/leave_tribe)

	add_verb(new_member,/mob/living/proc/assume_tribe_leader)
	to_chat(new_member, span_notice("You are now a member of the [name]! Everyone can recognize your tribe."))
	if(welcome_text)
		to_chat(new_member, "<span class='notice'>Welcome text: </span><span class='purple'>[welcome_text]</span>")

/datum/gang/tribe/remove_member(mob/living/carbon/member)
	members -= member
	member.gang = null
	member.faction -= "[name]-gang"
	add_verb(member,/mob/living/proc/create_tribe)
	remove_verb(member,/mob/living/proc/leave_tribe)
	remove_verb(member,/mob/living/proc/assume_tribe_leader)
	to_chat(member, span_warning("You are no longer a member of the [name]!"))

	if(!members.len && !round_start)
		GLOB.gang_names -= lowertext(name)
		GLOB.all_gangs -= src
		qdel(src)

/mob/living/proc/invite_tribe()
	set name = "Invite To Tribe"
	set desc = "Invite others to your tribe. Only independent wasters and tribals in view can be offered to join!"
	set category = "Tribe"

	invitegang()

/mob/living/proc/create_tribe()
	set name = "Create Tribe"
	set category = "Tribe"

	if(f13_open(src, "gang"))
		return
	var/new_name = f13_ask_text(src, "Enter the name of your new tribe!", "Tribe name", max = 29)
	if(new_name)
		found_gang(new_name, /datum/gang/tribe)

/mob/living/proc/leave_tribe()
	set name = "Leave Tribe"
	set category = "Tribe"

	leavegang()

/mob/living/proc/assume_tribe_leader()
	set name = "Assume Leadership"
	set desc = "Become a new tribe leader if the old one is missing or dead."
	set category = "Tribe"

	claim_gang()

/mob/living/proc/transfer_tribe_leader()
	set name = "Transfer Leadership"
	set desc = "Transfer your leader position to a different tribe member in view."
	set category = "Tribe"

	transferleader()

/mob/living/proc/remove_tribe()
	set name = "Remove Member"
	set desc = "Remove an alive tribe member from the tribe in view."
	set category = "Tribe"

	removemember()

/mob/living/proc/set_tribe_welcome()
	set name = "Set Welcome Text"
	set desc = "Set a welcome text that will show to all new members of the tribe upon joining."
	set category = "Tribe"

	setwelcome()

/mob/living/proc/set_tribe_color()
	set name = "Choose Tribe Color"
	set desc = "Set a color of your tribe that will be visible on the tribe members upon examine."
	set category = "Tribe"

	setcolor()
