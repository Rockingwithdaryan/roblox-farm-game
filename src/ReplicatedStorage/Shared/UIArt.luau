-- The interface art: the picture sheets, and where each piece sits on them.
-- name, sheet, x, y, width, height, then the stretch corners (left, top) of pieces that can stretch.
local UI = {}
UI.SHEETS = {
	f = "rbxassetid://135147469432730", i = "rbxassetid://111259392114977", e = "rbxassetid://93276085203118", l = "rbxassetid://75321754630201",
	b = "rbxassetid://134558900145212", s = "rbxassetid://116018892393244", g = "rbxassetid://124222575149917", c = "rbxassetid://138263991956081",
	p = "rbxassetid://118336058380897", t = "rbxassetid://139620890206946", w = "rbxassetid://82639059960961",
}
local LIST = [[
panel f 4 4 320 320 84 84;hud_plate f 716 524 128 96 30 30;card f 452 524 128 96 28 28;card_selected f 584 524 128 96 28 28;choice_card f 328 4 224 256 64 64;title_bar f 4 640 384 88 92 32;btn_amber f 392 640 192 80 26 26;btn_green f 784 640 192 80 26 26;btn_red f 200 732 192 80 26 26;btn_blue f 588 640 192 80 26 26;btn_purple f 4 732 192 80 26 26;btn_slate f 396 732 192 80 26 26;slot f 884 328 112 112 34 34;slot_selected f 236 524 112 112 34 34;slot_rarity f 120 524 112 112 34 34;slot_prismatic f 4 524 112 112 34 34;bar_track f 680 816 160 36 16 16;bar_fill f 844 816 160 24 10 10;key_badge f 592 732 72 72 24 24;count_badge f 496 816 48 48 22 22;pill f 548 816 128 44 20 20;tab_on f 4 816 144 60 26 24;toggle_on f 276 816 96 56;tab_off f 736 732 144 60 26 24;toggle_off f 176 816 96 56;note f 524 328 240 144 52 42;tut_arrow f 352 524 96 112;focus_ring f 768 328 112 112 36 36;scroll_thumb f 152 816 20 60 8 12;fx_rays e 4 4 480 480;fx_glow e 4 488 224 224;fx_pow e 232 488 224 224;wheel_rim e 488 4 480 480;wheel_pointer e 860 716 72 96;wheel_hub e 744 716 112 112;btn_play f 200 328 320 168 50 50;portrait_frame f 720 4 192 192;touch_button f 4 328 192 192;prize_card f 556 4 160 200 46 46;check_empty f 436 816 56 56;check_done f 376 816 56 56;crosshair f 668 732 64 64;
icon_quests i 294 586 144 144;icon_story i 440 732 144 144;icon_shop i 2 732 144 144;icon_sell i 732 586 144 144;icon_seeds i 586 586 144 144;icon_mix i 732 440 144 144;icon_workshop i 878 878 144 144;icon_map i 586 440 144 144;icon_pin i 2 586 144 144;icon_house i 2 440 144 144;icon_town i 878 732 144 144;icon_lock i 440 440 144 144;icon_check i 878 2 144 144;icon_close i 148 148 144 144;icon_star i 294 732 144 144;icon_skull i 148 732 144 144;icon_water i 440 878 144 144;icon_gear i 294 294 144 144;icon_info i 148 440 144 144;icon_ammo i 2 2 144 144;icon_target i 732 732 144 144;icon_bolt i 586 2 144 144;icon_clock i 2 148 144 144;icon_gift i 440 294 144 144;icon_shield i 878 586 144 144;icon_friends i 148 294 144 144;icon_hand i 586 294 144 144;icon_arrow i 148 2 144 144;icon_plus i 148 586 144 144;icon_trophy i 148 878 144 144;icon_hoe i 878 294 144 144;icon_watering_can i 586 878 144 144;icon_basket i 440 2 144 144;icon_rare_seed i 440 586 144 144;icon_cauldron i 732 2 144 144;icon_bed e 460 488 144 144;icon_scrap e 300 716 144 144;icon_petal e 608 488 144 144;icon_reload e 4 716 144 144;icon_swap e 448 716 144 144;icon_run e 152 716 144 144;icon_turn e 596 716 144 144;icon_play e 756 488 144 144;icon_coin i 294 148 144 144;icon_bag i 294 2 144 144;icon_sun i 586 732 144 144;icon_moon i 878 440 144 144;icon_heart i 732 294 144 144;icon_tree i 2 878 144 144;icon_crate_common i 440 148 144 144;icon_crate_uncommon i 2 294 144 144;icon_crate_rare i 878 148 144 144;icon_crate_epic i 586 148 144 144;icon_crate_legendary i 732 148 144 144;icon_key i 294 440 144 144;icon_turret i 294 878 144 144;icon_weapon i 732 878 144 144;
bay_sign_open b 4 564 504 192;bay_sign_filling b 4 368 504 192;bay_sign_leaving b 512 368 504 192;sign_supply_shop s 4 621 896 193;sign_crate_vault s 4 818 896 192;sign_wardrobe s 4 423 896 194;sign_daily_gift s 4 216 896 203;sign_join_a_group s 4 4 896 208;banner_stay_inside b 4 760 700 120;party_panel b 412 4 320 280 80 80;party_emblem b 708 760 140 74;party_slot_empty b 4 4 200 360;party_slot_filled b 208 4 200 357;leader_crown g 120 666 96 96;ready_tick g 612 666 80 80;countdown_ring g 228 4 256 256;speech_panel g 4 298 400 200 207 54;tutorial_card g 4 4 220 290 50 50;checklist_paper g 488 4 300 240 76 104;reward_ribbon g 592 502 420 120;step_dot_off g 860 666 48 48;step_dot_on g 912 666 48 48;arrow_marker g 712 298 192 192;map_marker g 4 502 128 160;quest_marker g 136 502 128 128;next_chevron g 4 666 112 96;distance_tag g 696 666 160 56 30 27;speech_bubble g 408 298 300 200 126 67;btn_gold g 220 666 192 80 26 26;btn_pink g 416 666 192 80 26 26;ribbon_white g 268 502 320 121;charge_ring_empty c 748 4 256 256;charge_ring_full c 4 488 256 256;lock_on c 264 488 192 192;beat_ring c 488 4 256 256;fuel_gauge c 4 896 440 80 63 36;target_circle c 4 4 480 480;icon_group c 4 748 144 144;icon_friends_only c 756 488 144 144;icon_door_leave c 608 488 144 144;icon_bus c 460 488 144 144;icon_lobby c 152 748 144 144;icon_minus c 300 748 144 144;icon_turret_pea c 744 748 144 144;icon_radio c 448 748 144 144;icon_signpost c 596 748 144 144;pic_explore p 4 4 440 330;pic_plant p 448 338 440 330;pic_sell p 4 672 440 330;pic_turret p 448 672 440 330;pic_mix p 4 338 440 330;pic_home p 448 4 440 330;logo l 0 0 0 0;travel t 0 0 0 0;barrier w 0 0 0 0]]
-- pieces whose stretch area is not even on both sides: right and bottom edges
local EDGE = { hud_plate = { 98, 66 }, title_bar = { 292, 56 }, note = { 188, 114 }, choice_card = { 160, 192 }, tab_on = { 118, 50 }, tab_off = { 118, 50 }, key_badge = { 48, 44 }, scroll_thumb = { 12, 48 }, speech_panel = { 346, 146 }, checklist_paper = { 224, 198 }, speech_bubble = { 233, 103 } }
UI.ITEMS = {}
-- The owner's farm icons: four sheets of 4 by 4 pictures. S_ seed packets, C_ crops, E_ Essences, T_ and TR_ turrets, B_ Wildbloom, TIER_ 1 to 5.
for sheet, names in {
	["rbxassetid://115756320400419"] = "S_CARROT S_LETTUCE S_CABBAGE S_TOMATO S_CORN S_CHILI S_SUNFLOWER S_PUMPKIN C_CARROT C_LETTUCE C_CABBAGE C_TOMATO C_CORN C_CHILI C_SUNFLOWER C_PUMPKIN",
	["rbxassetid://121089427056776"] = "E_CARROT E_LETTUCE E_CABBAGE E_TOMATO E_CORN E_CHILI E_SUNFLOWER E_PUMPKIN",
	["rbxassetid://87364270686947"] = "T_CARROT T_LETTUCE T_CABBAGE T_TOMATO T_CORN T_CHILI T_SUNFLOWER T_PUMPKIN",
	["rbxassetid://79315381854781"] = "TR_DRAGONFRUIT TR_FROSTLOTUS TR_THUNDERORCHID TR_SOLARBLOOM TR_VOIDROSE B_Brassbloom B_Haymaker B_Snapjaw B_Briarlock B_Pyrodrake B_Tempest B_Rimebell B_Eclipse",
	["rbxassetid://71623560960638"] = "TIER_1 TIER_2 TIER_3 TIER_4 TIER_5",
} do
	for i, name in names:split(" ") do
		UI.ITEMS[name] = { sheet = sheet, at = Vector2.new((i - 1) % 4 * 256, (i - 1) // 4 * 256), size = Vector2.new(256, 256) }
		-- a mixed turret shows its crop's turret, and a badge for its tier beside it
		if name:sub(1, 2) == "T_" then UI.ITEMS["TR_" .. name:sub(3)] = UI.ITEMS[name] end
	end
end
for piece in LIST:gmatch("[^;\n]+") do
	local q = piece:split(" ")
	local w, h, a, b = tonumber(q[5]), tonumber(q[6]), tonumber(q[7]), tonumber(q[8])
	local far = EDGE[q[1]] or a and { w - a, h - b }
	UI.ITEMS[q[1]] = { sheet = UI.SHEETS[q[2]], at = Vector2.new(tonumber(q[3]), tonumber(q[4])), size = Vector2.new(w, h), slice = a and Rect.new(a, b, far[1], far[2]) }
end
-- Dresses an ImageLabel or ImageButton in one piece. n is how big the corners are drawn.
function UI.apply(image, name: string, n: number?)
	local e = assert(UI.ITEMS[name], "no interface art named " .. tostring(name))
	image.BackgroundTransparency, image.Image, image.ImageRectOffset, image.ImageRectSize = 1, e.sheet, e.at, e.size
	if e.slice then image.ScaleType, image.SliceCenter, image.SliceScale = Enum.ScaleType.Slice, e.slice, n or 0.5
	else image.ScaleType = Enum.ScaleType.Fit end
	return image
end
return UI
