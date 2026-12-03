--!strict

-- Mapa id de personaje -> imagen de Roblox (Decal) y su tamano real.
-- Las imagenes se subieron sin recorte para que el meme se vea completo.
export type MemeImage = {
	image: string,
	width: number,
	height: number,
}

local images: { [string]: MemeImage } = {
	["meme_solg_logo"] = { image = "rbxthumb://type=Asset&id=113739346758265&w=700&h=700", width = 700, height = 700 },
	["meme_gucci_duo"] = { image = "rbxthumb://type=Asset&id=119461710205757&w=700&h=700", width = 700, height = 700 },
	["meme_red_shirt_dev"] = { image = "rbxthumb://type=Asset&id=94035964463528&w=700&h=700", width = 700, height = 700 },
	["meme_sad_fox"] = { image = "rbxthumb://type=Asset&id=70675088352329&w=700&h=700", width = 700, height = 700 },
	["meme_overwatch_arrows"] = { image = "rbxthumb://type=Asset&id=122461467248361&w=700&h=700", width = 700, height = 700 },
	["meme_singing_bird"] = { image = "rbxthumb://type=Asset&id=123654954232572&w=700&h=700", width = 700, height = 700 },
	["meme_rainbow_lollipop"] = { image = "rbxthumb://type=Asset&id=121455701821668&w=700&h=700", width = 700, height = 700 },
	["meme_eagle_catch"] = { image = "rbxthumb://type=Asset&id=90300309562130&w=700&h=700", width = 700, height = 700 },
	["meme_war_soldier"] = { image = "rbxthumb://type=Asset&id=74662654170650&w=700&h=700", width = 700, height = 700 },
	["meme_flashlight_phone"] = { image = "rbxthumb://type=Asset&id=134984799681491&w=700&h=700", width = 700, height = 700 },
	["meme_serious_dog"] = { image = "rbxthumb://type=Asset&id=75003381683290&w=700&h=700", width = 700, height = 700 },
	["meme_smiling_angel"] = { image = "rbxthumb://type=Asset&id=96021455445749&w=700&h=700", width = 700, height = 700 },
	["meme_glowing_lamp"] = { image = "rbxthumb://type=Asset&id=87472829260849&w=700&h=700", width = 700, height = 700 },
	["meme_sand_scream"] = { image = "rbxthumb://type=Asset&id=90607462837440&w=700&h=700", width = 700, height = 700 },
	["meme_minion_hoverboard"] = { image = "rbxthumb://type=Asset&id=105247879077074&w=700&h=700", width = 700, height = 700 },
	["meme_wooden_spoon"] = { image = "rbxthumb://type=Asset&id=125765823394630&w=700&h=700", width = 700, height = 700 },
	["meme_bank_tunnel"] = { image = "rbxthumb://type=Asset&id=126090288818102&w=700&h=700", width = 700, height = 700 },
	["meme_moon_dunk"] = { image = "rbxthumb://type=Asset&id=137868461702219&w=700&h=700", width = 700, height = 700 },
	["meme_headphones_smile"] = { image = "rbxthumb://type=Asset&id=71901610084950&w=700&h=700", width = 700, height = 700 },
	["meme_homer_shovel"] = { image = "rbxthumb://type=Asset&id=86975094466553&w=700&h=700", width = 700, height = 700 },
	["meme_angry_patrick"] = { image = "rbxthumb://type=Asset&id=96853787363548&w=700&h=700", width = 700, height = 700 },
	["meme_einstein_tesla"] = { image = "rbxthumb://type=Asset&id=114219875181499&w=700&h=700", width = 700, height = 700 },
	["meme_trollface"] = { image = "rbxthumb://type=Asset&id=136742389276816&w=700&h=700", width = 700, height = 700 },
	["meme_spiderman_point"] = { image = "rbxthumb://type=Asset&id=109216677763204&w=700&h=700", width = 700, height = 700 },
	["meme_brain_battery"] = { image = "rbxthumb://type=Asset&id=119848790793684&w=700&h=700", width = 700, height = 700 },
	["meme_dino_toilet"] = { image = "rbxthumb://type=Asset&id=139516704821900&w=700&h=700", width = 700, height = 700 },
	["meme_truth_meter"] = { image = "rbxthumb://type=Asset&id=104791943145293&w=700&h=700", width = 700, height = 700 },
	["meme_shadow_dunk"] = { image = "rbxthumb://type=Asset&id=106666071952093&w=700&h=700", width = 700, height = 700 },
	["meme_peter_cry"] = { image = "rbxthumb://type=Asset&id=79853342617946&w=700&h=700", width = 700, height = 700 },
	["meme_gigachad_classic"] = { image = "rbxthumb://type=Asset&id=115274672437401&w=700&h=700", width = 700, height = 700 },
	["meme_bart_mouse"] = { image = "rbxthumb://type=Asset&id=96929240254387&w=700&h=700", width = 700, height = 700 },
	["meme_hooded_throne"] = { image = "rbxthumb://type=Asset&id=79894077592098&w=700&h=700", width = 700, height = 700 },
	["meme_fire_creature"] = { image = "rbxthumb://type=Asset&id=114113759917485&w=700&h=700", width = 700, height = 700 },
	["meme_camera_smile"] = { image = "rbxthumb://type=Asset&id=80449695251403&w=700&h=700", width = 700, height = 700 },
	["meme_crocodile_dunk"] = { image = "rbxthumb://type=Asset&id=125445430121142&w=700&h=700", width = 700, height = 700 },
	["meme_stonks"] = { image = "rbxthumb://type=Asset&id=105665689880835&w=700&h=700", width = 700, height = 700 },
	["meme_trash_duel"] = { image = "rbxthumb://type=Asset&id=109609305390919&w=700&h=700", width = 700, height = 700 },
	["meme_john_pork"] = { image = "rbxthumb://type=Asset&id=98462531694461&w=700&h=700", width = 700, height = 700 },
	["meme_city_boy"] = { image = "rbxthumb://type=Asset&id=98252563168623&w=700&h=700", width = 700, height = 700 },
	["meme_chill_guy"] = { image = "rbxthumb://type=Asset&id=130281030380414&w=700&h=700", width = 700, height = 700 },
	["meme_distracted_boyfriend"] = { image = "rbxthumb://type=Asset&id=101504517871599&w=700&h=700", width = 700, height = 700 },
	["meme_japan_lights"] = { image = "rbxthumb://type=Asset&id=90982103554637&w=700&h=700", width = 700, height = 700 },
	["meme_sunset_duo"] = { image = "rbxthumb://type=Asset&id=79979708771186&w=700&h=700", width = 700, height = 700 },
	["meme_bus_views"] = { image = "rbxthumb://type=Asset&id=137043860613287&w=700&h=700", width = 700, height = 700 },
	["meme_squirrel_scream"] = { image = "rbxthumb://type=Asset&id=124199717497370&w=700&h=700", width = 700, height = 700 },
	["meme_cheems"] = { image = "rbxthumb://type=Asset&id=70639607390124&w=700&h=700", width = 700, height = 700 },
	["meme_puffed_cheeks"] = { image = "rbxthumb://type=Asset&id=77077535862234&w=700&h=700", width = 700, height = 700 },
	["meme_gato_enojado"] = { image = "rbxthumb://type=Asset&id=105562698763827&w=700&h=700", width = 700, height = 700 },
	["meme_cafe"] = { image = "rbxthumb://type=Asset&id=97663269666656&w=700&h=700", width = 700, height = 700 },
	["meme_loot_dorado"] = { image = "rbxthumb://type=Asset&id=118817707346772&w=700&h=700", width = 700, height = 700 },
	["meme_manzana"] = { image = "rbxthumb://type=Asset&id=76007504993377&w=700&h=700", width = 700, height = 700 },
	["meme_messi_humilde"] = { image = "rbxthumb://type=Asset&id=123866659860910&w=700&h=700", width = 700, height = 700 },
	["meme_admin"] = { image = "rbxthumb://type=Asset&id=117600351835928&w=700&h=700", width = 700, height = 700 },
	["meme_los_papus"] = { image = "rbxthumb://type=Asset&id=113836679101446&w=700&h=700", width = 700, height = 700 },
	["meme_nasa"] = { image = "rbxthumb://type=Asset&id=71881203375355&w=700&h=700", width = 700, height = 700 },
	["meme_tyson"] = { image = "rbxthumb://type=Asset&id=104352789556365&w=700&h=700", width = 700, height = 700 },
}

local MemeImages = {}

function MemeImages.get(characterId: string): MemeImage?
	return images[characterId]
end

-- Todas las miniaturas, para precargarlas antes de que salga en la carta.
function MemeImages.urls(): { string }
	local list: { string } = {}
	for _, entry in images do
		table.insert(list, entry.image)
	end
	return list
end

return table.freeze(MemeImages)
