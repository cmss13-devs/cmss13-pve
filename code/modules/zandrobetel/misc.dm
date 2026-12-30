/obj/item/storage/pill_bottle/packet/paracetamol
	name = "Paracetamol pill packet"
	icon_state = "pill_packet"
	desc = "This packet contains paracetamol pills. Weak painkiller. Once you take them out, they don't go back in."
	pill_type_to_fill = /obj/item/reagent_container/pill/paracetamol

/obj/item/tool/weldpack/minitank/microtank
	name = "MT-5 Microtank fuel canister"
	desc = "Produced by Washington Electric, this miniature fuel canister allows to refuel your welding tools on the go. Widely used in civilian and commerical sectors."
	icon = 'code/modules/zandrobetel/icons/items.dmi'
	icon_state = "welderpackmicro"
	w_class = SIZE_SMALL
	max_fuel = 10

/obj/item/storage/belt/medical/full/rebel/fill_preset_inventory()
	new /obj/item/storage/pill_bottle/packet/bicaridine(src)
	new /obj/item/storage/pill_bottle/packet/bicaridine(src)
	new /obj/item/storage/pill_bottle/packet/kelotane(src)
	new /obj/item/storage/pill_bottle/packet/kelotane(src)
	new /obj/item/storage/pill_bottle/packet/oxycodone(src)
	new /obj/item/storage/pill_bottle/tramadol(src)
	new /obj/item/storage/pill_bottle/tricord(src)
	new /obj/item/stack/medical/bruise_pack(src)
	new /obj/item/stack/medical/bruise_pack(src)
	new /obj/item/stack/medical/ointment(src)
	new /obj/item/stack/medical/splint(src)
	new /obj/item/stack/medical/splint(src)
	new /obj/item/device/healthanalyzer/soul(src)