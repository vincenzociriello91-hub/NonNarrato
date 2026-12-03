extends SceneTree
# Strumento di lavoro: costruisce il "manichino" del protagonista (0.1.38: corpo Quaternius, proporzioni vere).
#
# - Scheletro e vestiti: Quaternius (Modular Character Outfits - Fantasy, Universal Base Characters), CC0,
#   tutti sullo stesso scheletro: busti, braccia, gambe, cappucci e capelli si scambiano.
# - Armi, scudi, elmi e cappelli: i pezzi rigidi KayKit di prima, attaccati alle ossa Quaternius
#   (stessa direzione nel mondo, rimpiccioliti: i KayKit hanno testa e armi grandi).
# - Mantelli: generati qui (stoffa e cuoio di ambientCG), legati a schiena, bacino e cosce.
# - Animazioni: quelle della Universal Animation Library di Quaternius (UAL.glb) e quelle KayKit di prima,
#   adattate allo scheletro nuovo (prefisso "KK_"), più le composte (arrampicata, appeso, issata).
#
# Uso: godot --headless --path . -s res://strumenti/crea_manichino.gd
# Scrive: res://modelli/manichino.scn (lo carica script/figura_viva.gd)

const USCITA := "res://modelli/manichino.scn"
const FIGURA := "res://arte/figure/protagonista.json"
const FOGLI := "res://strumenti/render_sprite.json"
const Q := "res://sorgenti3d/quaternius/"
const SCHELETRO_BASE := Q + "Male_Ranger.gltf"
const ANIMAZIONI_UAL := Q + "UAL.glb"
const ANIMAZIONI_KK := "res://sorgenti3d/personaggi/Rogue_Hooded.glb"
const PREFISSO_KK := "KK_"
# Mesh2Motion (CC0, stesso scheletro del manichino): una clip "M2M_<nome>" nei fogli o nella figura prende <nome> da qui.
# Il file lo prepara strumenti/scarica_mesh2motion.sh.
const ANIMAZIONI_M2M := "res://sorgenti3d/mesh2motion/human.glb"
const PREFISSO_M2M := "M2M_"
const LATO_TEXTURE := 512

# Vestiti e corpo (pezzi morbidi, legati allo scheletro): file -> [prefisso, {nome della mesh: nome del pezzo}]
const VESTITI := {
	Q + "Male_Ranger.gltf": ["Viandante", {
		"Male_Ranger_Head_Hood": "Cappuccio", "Male_Ranger_Body": "Giubba", "Male_Ranger_Body_Belt_1": "Cinta",
		"Male_Ranger_Body_Belt_2": "Cinta2", "Male_Ranger_Arms": "Maniche", "Male_Ranger_Arms_Bracer": "Bracciale",
		"Male_Ranger_Legs": "Brache", "Male_Ranger_Feet_Boots": "Stivali", "Male_Ranger_Acc_Pauldron": "Spallaccio"}],
	Q + "Male_Peasant.gltf": ["Contadino", {
		"Male_Peasant_Body": "Veste", "Male_Peasant_Arms": "Maniche", "Male_Peasant_Legs": "Brache",
		"Male_Peasant_Feet": "Scarpe"}],
	Q + "Superhero_Male_FullBody.gltf": ["Corpo", {"SuperHero_Male": "Testa", "Eyes": "Occhi", "Eyebrows": "Sopracciglia"}],
	Q + "Hair_SimpleParted.gltf": ["Capelli", {"Hair_SimpleParted": "Corti"}],
	Q + "Hair_Buzzed.gltf": ["Capelli", {"Hair_Buzzed": "Rasati"}],
	Q + "Hair_Long.gltf": ["Capelli", {"Hair_Long": "Lunghi"}],
	Q + "Hair_Beard.gltf": ["Capelli", {"Hair_Beard": "Barba"}],
}
# Del corpo base si tiene solo la testa (testa e collo): il resto lo coprono i vestiti.
const SOLO_TESTA := ["Corpo__Testa"]
const OSSA_TESTA := ["neck_01", "Head"]
const CORPO_INTERO := "Intero"

# Pezzi rigidi KayKit (armi, scudi, elmi): file -> [prefisso, texture cupa]. Solo quelli attaccati a un osso.
const RIGIDI_KK := {
	"res://sorgenti3d/personaggi/Rogue_Hooded.glb": ["Viandante", "protagonista_texture"],
	"res://sorgenti3d/personaggi/Rogue.glb": ["Ladro", "rogue_cupo"],
	"res://sorgenti3d/personaggi/Knight.glb": ["Cavaliere", "knight_cupo"],
	"res://sorgenti3d/personaggi/Barbarian.glb": ["Barbaro", "barbarian_cupo"],
	"res://sorgenti3d/personaggi/Mage.glb": ["Mago", "mage_cupo"],
	"res://sorgenti3d/personaggi/Skeleton_Warrior.glb": ["Sepolto", "skeleton_cupo"],
	"res://sorgenti3d/personaggi/Skeleton_Rogue.glb": ["SepoltoLadro", "skeleton_cupo"],
	"res://sorgenti3d/personaggi/Skeleton_Mage.glb": ["SepoltoMago", "skeleton_cupo"],
}
# Armi singole (file gltf con un solo oggetto) da mettere nella mano destra.
const ARMI_SFUSE := {
	"res://sorgenti3d/oggetti/sword_1handed.gltf": ["Viandante", "Spada"],
	"res://sorgenti3d/oggetti/Skeleton_Blade.gltf": ["Sepolto", "Lama"],
	"res://sorgenti3d/oggetti/Skeleton_Axe.gltf": ["Sepolto", "Ascia"],
	"res://sorgenti3d/oggetti/Skeleton_Staff.gltf": ["Sepolto", "Bastone"],
	# Riga 51: l'arco nella mano sinistra. Il file è solo un segnaposto per creare il pezzo: la forma la dà SOSTITUZIONI.
	"res://sorgenti3d/oggetti/sword_1handed.gltf#arco": ["Viandante", "Arco", "handslot.l"],
}
# Osso KayKit -> [osso Quaternius, scala, punto d'attacco Quaternius nello spazio del modello a riposo]
# Il punto KayKit è l'origine del suo osso. Testa e armi KayKit sono grandi: si rimpiccioliscono.
const ATTACCHI := {
	"head": ["Head", 0.27, Vector3(0.0, 1.585, -0.01)],
	"handslot.r": ["hand_r", 0.6, Vector3(-0.765, 1.43, -0.06)],
	"handslot.l": ["hand_l", 0.6, Vector3(0.765, 1.43, -0.06)],
}

# Armi, scudi ed elmi CC0 nello stile nuovo (0.1.40, sorgenti3d/armi): prendono il posto dei pezzi KayKit con lo stesso
# nome (i salvataggi e i nemici restano validi). Il pezzo KayKit dice solo dove sta (impugnatura, centro, direzione).
# "arma": "punta" = asse del modello verso la punta ("+z", "-y"...), scritto guardando il modello disteso; la mano
#   stringe a "presa" (frazione dal manico); "lungo" = lunghezza vera in metri.
# "centro": scudi, libri, elmi: stesso centro e stessa grandezza del pezzo di prima ("grande" = quanto più grande),
#   "faccia" = scudi e libri (il lato più sottile guarda dove guardava quello di prima), "giro" in gradi attorno all'alto.
const ARMI_NUOVE := "res://sorgenti3d/armi/"
const SOSTITUZIONI := {
	"Viandante__Spada": ["spada", "arma", {"punta": "+z", "presa": 0.09, "lungo": 0.95}],
	"Cavaliere__1H_Sword": ["stocco", "arma", {"punta": "+y", "presa": 0.08, "lungo": 1.0}],
	"Cavaliere__1H_Sword_Offhand": ["spada_bronzo", "arma", {"punta": "+y", "presa": 0.09, "lungo": 0.9}],
	# Revisione 62 (00 C-A7): "liscia" = texture ridotta a N pixel e rigrandita (la lama non sembra più una catena).
	"Cavaliere__2H_Sword": ["spadone", "arma", {"punta": "+z", "presa": 0.1, "lungo": 1.35, "liscia": 24}],
	"Barbaro__1H_Axe": ["ascia", "arma", {"punta": "+z", "presa": 0.15, "lungo": 0.7}],
	"Barbaro__1H_Axe_Offhand": ["ascia_bronzo", "arma", {"punta": "+y", "presa": 0.15, "lungo": 0.65}],
	"Barbaro__2H_Axe": ["bipenne", "arma", {"punta": "+z", "presa": 0.12, "lungo": 1.2}],
	# Revisione 62 (00 C-A4, C-A5): pugnale e bacchetta più spessi ("spesso" = i due assi corti), altrimenti a densità 2
	# restano righe di uno o due pixel; il pugnale un po' più lungo (sempre un pugnale: LUNGHEZZE_ARMI nella prova).
	"Viandante__Knife": ["pugnale", "arma", {"punta": "+z", "presa": 0.15, "lungo": 0.48, "luce": 1.45, "spesso": 1.6}],
	"Viandante__Knife_Offhand": ["pugnale", "arma", {"punta": "+z", "presa": 0.15, "lungo": 0.48, "luce": 1.45, "spesso": 1.6}],
	"Ladro__Knife": ["pugnale", "arma", {"punta": "+z", "presa": 0.15, "lungo": 0.48, "luce": 1.45, "spesso": 1.6}],
	"Ladro__Knife_Offhand": ["pugnale", "arma", {"punta": "+z", "presa": 0.15, "lungo": 0.48, "luce": 1.45, "spesso": 1.6}],
	"Mago__2H_Staff": ["bastone", "arma", {"punta": "+z", "presa": 0.35, "lungo": 1.7, "verde_in": "#7a2a3a"}],
	"Mago__1H_Wand": ["bacchetta", "arma", {"punta": "+z", "presa": 0.2, "lungo": 0.45, "luce": 1.6, "spesso": 2.4}],
	"Sepolto__Lama": ["spada_bronzo", "arma", {"punta": "+y", "presa": 0.09, "lungo": 0.9}],
	"Sepolto__Ascia": ["ascia_bronzo", "arma", {"punta": "+y", "presa": 0.15, "lungo": 0.75}],
	"Sepolto__Bastone": ["bastone_sepolti", "arma", {"punta": "+y", "presa": 0.35, "lungo": 1.6, "colore": "#a89c88"}],
	"Viandante__1H_Crossbow": ["balestra", "centro", {"faccia": true, "grande": 1.0, "giro_asse": 40}],
	"Viandante__Arco": ["arco", "arma", {"punta": "+z", "presa": 0.5, "lungo": 1.25, "giro_asse": 180, "giro_mano": 90}],
	"Ladro__1H_Crossbow": ["balestra", "centro", {"faccia": true, "grande": 1.0}],
	"Mago__Spellbook": ["grimorio", "centro", {"faccia": true, "grande": 0.9, "tinta": "#8a7262"}],
	# Revisione 62 (00 C-A1): il tondo non ha texture: "anelli" = colori dal centro al bordo (umbone di ferro, assi, orlo).
	"Cavaliere__Round_Shield": ["scudo_tondo", "centro", {"faccia": true, "grande": 1.0, "colore": "#ffffff",
		"anelli": [[0.17, "#9a96a0"], [0.24, "#3a3538"], [0.84, "#6a5442"], [0.9, "#2c2a2c"], [1.0, "#5e5a62"]]}],
	"Cavaliere__Badge_Shield": ["scudo_goccia", "centro", {"faccia": true, "grande": 1.15}],
	"Cavaliere__Rectangle_Shield": ["scudo_torre", "centro", {"faccia": true, "grande": 1.1}],
	# Revisione 62 (00 C-A1, C-A2): colori per materiale (ferro e legno, non un grigio piatto); "giro_asse" 90: come gli
	# altri scudi, di tre quarti da fermo e di faccia in parata.
	"Cavaliere__Spike_Shield": ["scudo_chiodato", "centro", {"faccia": true, "grande": 1.0, "giro_asse": -90,
		"colore": {"Metal_Corrugated_Shiny": "#7a7680", "Wood_Veneer_02": "#5e4636", "Wood_Veneer_01": "#4c382a", "material": "#5a5660"}}],
	"Barbaro__Barbarian_Round_Shield": ["scudo_legno", "centro", {"faccia": true, "grande": 1.0}],
	"Cavaliere__Knight_Helmet": ["elmo_chiuso", "centro", {"grande": 1.0, "tinta": "#8e8c96"}],
	"Barbaro__Barbarian_Hat": ["elmo_corna", "centro", {"grande": 1.0, "colore": {"metal": "#5e5a5c", "horn": "#8a7a60"}}],
	"Mago__Mage_Hat": ["cappello_tesa", "centro", {"grande": 1.0, "colore": "#4a3c32"}],
	"Sepolto__Skeleton_Warrior_Helmet": ["elmo_tondo", "centro", {"grande": 1.0, "tinta": "#8e8a84"}],
	"SepoltoLadro__Skeleton_Rogue_Hood": ["maschera_teschio", "centro", {"grande": 0.8, "colore": "#c8c0b0"}],
	"SepoltoMago__Skeleton_Mage_Hat": ["cappello_punta", "centro", {"grande": 1.0, "colore": "#3c3048"}],
}

# Mantelli generati: nome -> [texture, lunghezza (0-1, 1 = fino ai polpacci), larghezza in basso]
const MANTELLI := {
	"Viandante": ["mantello_viandante", 0.82, 0.30],
	"Cavaliere": ["mantello_cavaliere", 1.0, 0.33],
	"Barbaro": ["mantello_barbaro", 0.55, 0.36],
	"Eremita": ["mantello_eremita", 0.95, 0.31],
	"Sepolti": ["mantello_sepolti", 0.9, 0.32],
}

# Ossa KayKit -> ossa Quaternius per adattare le animazioni KayKit (le ossa non elencate restano a riposo).
const MAPPA_KK := {
	"hips": "pelvis", "spine": "spine_01", "chest": "spine_03", "head": "Head",
	"upperarm.l": "upperarm_l", "lowerarm.l": "lowerarm_l", "hand.l": "hand_l",
	"upperarm.r": "upperarm_r", "lowerarm.r": "lowerarm_r", "hand.r": "hand_r",
	"upperleg.l": "thigh_l", "lowerleg.l": "calf_l", "foot.l": "foot_l", "toes.l": "ball_l",
	"upperleg.r": "thigh_r", "lowerleg.r": "calf_r", "foot.r": "foot_r", "toes.r": "ball_r",
}
# Le mani KayKit non hanno dita: nelle clip adattate le dita stringono come in questa clip UAL.
const DITA_DA := "Sword_Idle"
const FPS_ADATTAMENTO := 30.0

# Clip composte (sullo scheletro KayKit, poi adattate come le altre). Vedi 0.1.33 e 0.1.35 in CLAUDE.md.
const LAMA_RIPOSO := Vector3(0, 0, 1)   # verso della lama impugnata nel manichino a riposo (mano destra)
const COMPOSTE := {
	"Arrampica": {"durata": 1.0, "mirata": true, "chiavi": [
		{"t": 0.0, "ossa": {
			"spine": [0, 1, 0.12], "chest": [0, 1, 0.1], "head": [0.05, 1, 0.0],
			"upperarm.l": [0.1, 0.92, 0.38], "lowerarm.l": [0.05, 0.95, 0.3],
			"upperarm.r": [-0.25, -0.2, 0.95], "lowerarm.r": [-0.05, 0.6, 0.8],
			"upperleg.r": [-0.05, -0.15, 1.0], "lowerleg.r": [0, -1, 0.15],
			"upperleg.l": [0.05, -1, 0.12], "lowerleg.l": [0, -1, 0.05]}},
		{"t": 0.25, "ossa": {
			"spine": [0, 1, 0.2], "chest": [0, 1, 0.18], "head": [0, 1, 0.05],
			"upperarm.l": [0.2, -0.1, 0.97], "lowerarm.l": [0, 0.6, 0.8],
			"upperarm.r": [-0.2, -0.8, 0.55], "lowerarm.r": [0, -0.2, 1.0],
			"upperleg.r": [-0.05, -0.85, 0.5], "lowerleg.r": [0, -1, 0.0],
			"upperleg.l": [0.05, -0.6, 0.8], "lowerleg.l": [0, -1, 0.1]}},
		{"t": 0.5, "specchio": 0.0},
		{"t": 0.75, "specchio": 0.25},
	]},
	"Appeso": {"durata": 1.0, "chiavi": [
		{"t": 0.0, "corpo": ["Jump_Idle", 0.0], "anche": ["Idle", 0.0], "braccio_l": ["Cheer", 0.83], "braccio_r": ["Cheer", 0.83],
			"gamba_l": ["Jump_Idle", 0.0], "gamba_r": ["Jump_Idle", 0.0]},
		{"t": 0.5, "corpo": ["Jump_Idle", 0.53], "anche": ["Idle", 0.0], "braccio_l": ["Cheer", 0.83], "braccio_r": ["Cheer", 0.83],
			"gamba_l": ["Jump_Idle", 0.53], "gamba_r": ["Jump_Idle", 0.53]},
	]},
	# Sepolto (0.1.61): pose su misura, di profilo (+Z avanti, +Y su, +X a sinistra del personaggio), gamba destra avanti.
	# Bestione (0.1.62, boia con ascia e scudo): colpo dall'alto, guardia, carica di spalla, colpo di scudo, mazzata a terra.
	# Lo scudo sta nella mano lontana e si disegna con la profondità vera ("con_profondita" nella voce del foglio).
	# Faccia dello scudo a riposo: +Y (misurata: asse più sottile del pezzo). "hand.l": {"riposo": [0, 1, 0], "lama": [0.12, y, 1]}
	# = tre quarti stretto nel foglio girato di 68 gradi (provati: [0.37, 0, 0.93] di taglio, [0.93, 0, -0.37] di faccia).
	# Scudo rotondo di legno (quello chiodato di taglio sembrava un'ala): basso al fianco da fermo, al petto in guardia.
	# Controllo da capo (Vincenzo, 01/12): accanto a un personaggio amico la spada si abbassa (punta a terra davanti),
	# non resta puntata contro di lui. Respiro lento: petto e bacino.
	"Riposo_Arma": {"durata": 2.4, "mirata": true, "chiavi": [
		{"t": 0.0, "bacino": [0, -0.02, 0], "ossa": {"spine": [0, 1, 0.03], "chest": [0, 1, 0.03], "head": [0, 1, 0.06], "upperarm.r": [-0.15, -0.98, 0.05], "lowerarm.r": [-0.05, -0.85, 0.5], "hand.r": {"lama": [0, -0.8, 0.6]}, "upperarm.l": [0.15, -0.98, 0.0], "lowerarm.l": [0.05, -0.95, 0.15], "hand.l": {"riposo": [0, 1, 0], "lama": [0.12, 0, 1]}, "upperleg.r": [-0.05, -1, 0.06], "lowerleg.r": [0, -1, 0.02], "upperleg.l": [0.05, -1, -0.04], "lowerleg.l": [0, -1, -0.02]}},
		{"t": 1.2, "bacino": [0, -0.035, 0], "ossa": {"spine": [0, 1, 0.01], "chest": [0, 1, -0.01], "head": [0, 1, 0.04], "upperarm.r": [-0.15, -0.98, 0.05], "lowerarm.r": [-0.05, -0.85, 0.5], "hand.r": {"lama": [0, -0.8, 0.6]}, "upperarm.l": [0.15, -0.98, 0.0], "lowerarm.l": [0.05, -0.95, 0.15], "hand.l": {"riposo": [0, 1, 0], "lama": [0.12, 0, 1]}, "upperleg.r": [-0.05, -1, 0.06], "lowerleg.r": [0, -1, 0.02], "upperleg.l": [0.05, -1, -0.04], "lowerleg.l": [0, -1, -0.02]}},
	]},
	# Controllo da capo (revisione del 02/12): la Velata in attesa tiene il bastone piantato a terra al suo fianco (la
	# posa del mago lo puntava contro chi arrivava). Capo appena chino, respiro lento.
	"Bastone_Piantato": {"durata": 2.6, "mirata": true, "chiavi": [
		{"t": 0.0, "bacino": [0, -0.02, 0], "ossa": {"spine": [0, 1, 0.03], "chest": [0, 1, 0.03], "head": [0, 1, 0.14], "upperarm.r": [-0.22, -0.94, 0.26], "lowerarm.r": [-0.08, 0.02, 1.0], "hand.r": {"lama": [0, 1, 0.06]}, "upperarm.l": [0.12, -0.98, 0.1], "lowerarm.l": [0.04, -0.75, 0.6], "hand.l": {"riposo": [0, 1, 0], "lama": [0.12, 0, 1]}, "upperleg.r": [-0.04, -1, 0.04], "lowerleg.r": [0, -1, 0.02], "upperleg.l": [0.04, -1, -0.03], "lowerleg.l": [0, -1, -0.02]}},
		{"t": 1.3, "bacino": [0, -0.03, 0], "ossa": {"spine": [0, 1, 0.01], "chest": [0, 1, 0.0], "head": [0, 1, 0.11], "upperarm.r": [-0.22, -0.94, 0.26], "lowerarm.r": [-0.08, 0.02, 1.0], "hand.r": {"lama": [0, 1, 0.06]}, "upperarm.l": [0.12, -0.98, 0.1], "lowerarm.l": [0.04, -0.75, 0.6], "hand.l": {"riposo": [0, 1, 0], "lama": [0.12, 0, 1]}, "upperleg.r": [-0.04, -1, 0.04], "lowerleg.r": [0, -1, 0.02], "upperleg.l": [0.04, -1, -0.03], "lowerleg.l": [0, -1, -0.02]}},
	]},
	"Guardia_Ferma": {"durata": 1.2, "mirata": true, "chiavi": [
		{"t": 0.0, "bacino": [0, -0.05, 0], "ossa": {"spine": [0, 1, 0.08], "chest": [0, 1, 0.05], "head": [0, 1, 0.05], "upperarm.r": [-0.3, -0.85, 0.4], "lowerarm.r": [-0.1, -0.5, 0.85], "hand.r": {"lama": [0, 0.1, 1]}, "upperleg.r": [-0.05, -0.95, 0.3], "lowerleg.r": [0, -1, 0.05], "upperleg.l": [0.05, -0.95, -0.28], "lowerleg.l": [0, -1, -0.18], "upperarm.l": [0.3, -0.92, 0.25], "lowerarm.l": [0.1, -0.85, 0.5], "hand.l": {"riposo": [0, 1, 0], "lama": [0.12, 0, 1]}}},
		{"t": 0.6, "bacino": [0, -0.08, 0], "ossa": {"spine": [0, 1, 0.13], "chest": [0, 1, 0.1], "head": [0, 1, 0.1], "upperarm.r": [-0.3, -0.74, 0.56], "lowerarm.r": [-0.1, -0.05, 1], "hand.r": {"lama": [0, 0.22, 0.97]}, "upperleg.r": [-0.05, -0.95, 0.3], "lowerleg.r": [0, -1, 0.05], "upperleg.l": [0.05, -0.95, -0.28], "lowerleg.l": [0, -1, -0.18], "upperarm.l": [0.3, -0.94, 0.2], "lowerarm.l": [0.05, -0.4, 0.9], "hand.l": {"riposo": [0, 1, 0], "lama": [0.12, 0, 1]}}},
	]},
	"Raspa": {"durata": 0.3, "mirata": true, "chiavi": [
		{"t": 0.0, "bacino": [0, -0.14, 0.02], "ossa": {"spine": [0, 0.9, 0.42], "chest": [0, 0.88, 0.46], "upperarm.r": [-0.3, -0.9, -0.3], "lowerarm.r": [-0.05, -0.6, -0.8], "hand.r": {"lama": [0, 0.3, -0.95]}, "upperleg.l": [0.05, -0.8, 0.55], "lowerleg.l": [0, -1, -0.2], "upperarm.l": [0.3, -0.9, 0.3], "lowerarm.l": [0.05, -0.4, 0.9], "hand.l": {"riposo": [0, 1, 0], "lama": [0.12, 0, 1]}, "head": [0, 0.75, 0.65], "upperleg.r": [-0.05, -0.9, 0.42], "lowerleg.r": [0, -1, 0.1]}},
		{"t": 0.15, "bacino": [0, -0.12, 0.02], "ossa": {"spine": [0, 0.9, 0.42], "chest": [0, 0.88, 0.46], "upperarm.r": [-0.3, -0.9, -0.3], "lowerarm.r": [-0.05, -0.6, -0.8], "hand.r": {"lama": [0, 0.3, -0.95]}, "upperleg.l": [0.05, -0.8, 0.55], "lowerleg.l": [0, -1, -0.2], "upperarm.l": [0.3, -0.9, 0.3], "lowerarm.l": [0.05, -0.4, 0.9], "hand.l": {"riposo": [0, 1, 0], "lama": [0.12, 0, 1]}, "head": [0, 0.95, 0.3], "upperleg.r": [-0.05, -0.9, -0.42], "lowerleg.r": [0, -1, -0.15]}},
	]},
	"Ascia_Bestione": {"durata": 0.79, "mirata": true, "ciclo": false, "chiavi": [
		{"t": 0.0, "bacino": [0, -0.1, -0.03], "ossa": {"spine": [0, 1, -0.15], "chest": [0, 1, -0.12], "head": [0, 1, 0.1], "upperarm.r": [-0.25, 0.85, -0.45], "lowerarm.r": [-0.05, 0.4, -0.9], "hand.r": {"lama": [0, 0.3, -0.95]}, "upperleg.r": [-0.05, -0.85, 0.5], "lowerleg.r": [0, -1, -0.05], "upperleg.l": [0.05, -0.9, -0.42], "lowerleg.l": [0, -1, -0.25], "upperarm.l": [0.3, -0.6, 0.75], "lowerarm.l": [-0.1, 0.15, 0.98], "hand.l": {"riposo": [0, 1, 0], "lama": [0.12, 0, 1]}}},
		{"t": 0.12, "bacino": [0, -0.1, 0], "ossa": {"spine": [0, 1, 0], "chest": [0, 1, 0], "head": [0, 1, 0.05], "upperarm.r": [-0.2, 0.95, 0.1], "lowerarm.r": [0, 0.95, 0.2], "hand.r": {"lama": [0, 1, 0.15]}, "upperleg.r": [-0.05, -0.85, 0.5], "lowerleg.r": [0, -1, -0.05], "upperleg.l": [0.05, -0.9, -0.42], "lowerleg.l": [0, -1, -0.25], "upperarm.l": [0.3, -0.6, 0.75], "lowerarm.l": [-0.1, 0.15, 0.98], "hand.l": {"riposo": [0, 1, 0], "lama": [0.12, 0, 1]}}},
		{"t": 0.22, "bacino": [0, -0.14, 0.03], "ossa": {"spine": [0, 1, 0.28], "chest": [0, 1, 0.22], "head": [0, 1, 0.05], "upperarm.r": [-0.15, 0.5, 0.85], "lowerarm.r": [0, 0.2, 1], "hand.r": {"lama": [0, 0.3, 0.95]}, "upperleg.r": [-0.05, -0.7, 0.7], "lowerleg.r": [0, -1, 0.03], "upperleg.l": [0.05, -0.75, -0.65], "lowerleg.l": [0, -0.75, -0.65], "upperarm.l": [0.3, -0.6, 0.75], "lowerarm.l": [-0.1, 0.15, 0.98], "hand.l": {"riposo": [0, 1, 0], "lama": [0.12, 0, 1]}}},
		{"t": 0.3, "bacino": [0, -0.2, 0.07], "ossa": {"spine": [0, 1, 0.5], "chest": [0, 1, 0.42], "head": [0, 1, 0.32], "upperarm.r": [-0.15, -0.45, 0.9], "lowerarm.r": [0, -0.75, 0.66], "hand.r": {"lama": [0, -0.85, 0.5]}, "upperleg.r": [-0.05, -0.7, 0.7], "lowerleg.r": [0, -1, 0.03], "upperleg.l": [0.05, -0.75, -0.65], "lowerleg.l": [0, -0.75, -0.65], "upperarm.l": [0.3, -0.6, 0.75], "lowerarm.l": [-0.1, 0.15, 0.98], "hand.l": {"riposo": [0, 1, 0], "lama": [0.12, 0, 1]}}},
		{"t": 0.48, "bacino": [0, -0.19, 0.07], "ossa": {"spine": [0, 1, 0.46], "chest": [0, 1, 0.38], "head": [0, 1, 0.3], "upperarm.r": [-0.15, -0.5, 0.86], "lowerarm.r": [0, -0.8, 0.6], "hand.r": {"lama": [0, -0.9, 0.4]}, "upperleg.r": [-0.05, -0.7, 0.7], "lowerleg.r": [0, -1, 0.03], "upperleg.l": [0.05, -0.75, -0.65], "lowerleg.l": [0, -0.75, -0.65], "upperarm.l": [0.3, -0.6, 0.75], "lowerarm.l": [-0.1, 0.15, 0.98], "hand.l": {"riposo": [0, 1, 0], "lama": [0.12, 0, 1]}}},
		{"t": 0.79, "bacino": [0, -0.05, 0.02], "ossa": {"spine": [0, 1, 0.08], "chest": [0, 1, 0.05], "head": [0, 1, 0.05], "upperarm.r": [-0.3, -0.7, 0.6], "lowerarm.r": [-0.1, -0.05, 1], "hand.r": {"lama": [0, 0.3, 0.95]}, "upperleg.r": [-0.05, -0.95, 0.3], "lowerleg.r": [0, -1, 0.05], "upperleg.l": [0.05, -0.95, -0.28], "lowerleg.l": [0, -1, -0.18], "upperarm.l": [0.3, -0.9, 0.3], "lowerarm.l": [0.05, -0.4, 0.9], "hand.l": {"riposo": [0, 1, 0], "lama": [0.12, 0, 1]}}},
	]},
	"Guardia_Scudo": {"durata": 0.25, "mirata": true, "ciclo": false, "chiavi": [
		{"t": 0.0, "bacino": [0, -0.05, 0], "ossa": {"spine": [0, 1, 0.08], "chest": [0, 1, 0.05], "head": [0, 1, 0.05], "upperarm.r": [-0.3, -0.7, 0.6], "lowerarm.r": [-0.1, -0.05, 1], "hand.r": {"lama": [0, 0.3, 0.95]}, "upperleg.r": [-0.05, -0.95, 0.3], "lowerleg.r": [0, -1, 0.05], "upperleg.l": [0.05, -0.95, -0.28], "lowerleg.l": [0, -1, -0.18], "upperarm.l": [0.3, -0.9, 0.3], "lowerarm.l": [0.05, -0.4, 0.9], "hand.l": {"riposo": [0, 1, 0], "lama": [0.12, 0, 1]}}},
		{"t": 0.25, "bacino": [0, -0.17, -0.07], "ossa": {"spine": [0, 1, -0.12], "chest": [0, 1, -0.1], "head": [0, 1, 0.15], "upperarm.r": [-0.3, -0.85, -0.3], "lowerarm.r": [-0.1, -0.5, 0.85], "hand.r": {"lama": [0, 0.1, 1]}, "upperleg.r": [-0.05, -0.85, 0.5], "lowerleg.r": [0, -1, -0.15], "upperleg.l": [0.05, -0.9, -0.42], "lowerleg.l": [0, -1, -0.35], "upperarm.l": [0.25, -0.45, 0.85], "lowerarm.l": [-0.1, 0.25, 0.96], "hand.l": {"riposo": [0, 1, 0], "lama": [0.12, 0, 1]}}},
	]},
	"Spallata": {"durata": 0.5, "mirata": true, "chiavi": [
		{"t": 0.0, "bacino": [0, -0.15, 0.05], "ossa": {"spine": [0, 0.85, 0.52], "chest": [0, 0.8, 0.6], "head": [0, 0.95, 0.3], "upperarm.l": [0.25, -0.45, 0.86], "lowerarm.l": [-0.15, 0.15, 0.98], "hand.l": {"riposo": [0, 1, 0], "lama": [0.12, 0, 1]}, "upperarm.r": [-0.3, -0.85, -0.4], "lowerarm.r": [-0.05, -0.5, -0.85], "hand.r": {"lama": [0, 0.3, -0.95]}, "upperleg.r": [-0.05, -0.5, 0.85], "lowerleg.r": [0, -1, -0.2], "upperleg.l": [0.05, -0.75, -0.65], "lowerleg.l": [0, -0.4, -0.9]}},
		{"t": 0.125, "bacino": [0, -0.1, 0.05], "ossa": {"spine": [0, 0.8, 0.6], "chest": [0, 0.75, 0.66], "head": [0, 0.95, 0.3], "upperarm.l": [0.25, -0.45, 0.86], "lowerarm.l": [-0.15, 0.15, 0.98], "hand.l": {"riposo": [0, 1, 0], "lama": [0.12, 0, 1]}, "upperarm.r": [-0.3, -0.8, -0.5], "lowerarm.r": [-0.05, -0.4, -0.9], "hand.r": {"lama": [0, 0.3, -0.95]}, "upperleg.r": [-0.1, -0.85, 0.45], "lowerleg.r": [0, -1, -0.1], "upperleg.l": [0.1, -0.8, -0.4], "lowerleg.l": [0, -0.6, -0.8]}},
		{"t": 0.25, "bacino": [0, -0.15, 0.05], "ossa": {"spine": [0, 0.85, 0.52], "chest": [0, 0.8, 0.6], "head": [0, 0.95, 0.3], "upperarm.l": [0.25, -0.45, 0.86], "lowerarm.l": [-0.15, 0.15, 0.98], "hand.l": {"riposo": [0, 1, 0], "lama": [0.12, 0, 1]}, "upperarm.r": [-0.3, -0.85, -0.4], "lowerarm.r": [-0.05, -0.5, -0.85], "hand.r": {"lama": [0, 0.3, -0.95]}, "upperleg.l": [0.05, -0.5, 0.85], "lowerleg.l": [0, -1, -0.2], "upperleg.r": [-0.05, -0.75, -0.65], "lowerleg.r": [0, -0.4, -0.9]}},
		{"t": 0.375, "bacino": [0, -0.1, 0.05], "ossa": {"spine": [0, 0.8, 0.6], "chest": [0, 0.75, 0.66], "head": [0, 0.95, 0.3], "upperarm.l": [0.25, -0.45, 0.86], "lowerarm.l": [-0.15, 0.15, 0.98], "hand.l": {"riposo": [0, 1, 0], "lama": [0.12, 0, 1]}, "upperarm.r": [-0.3, -0.8, -0.5], "lowerarm.r": [-0.05, -0.4, -0.9], "hand.r": {"lama": [0, 0.3, -0.95]}, "upperleg.l": [0.1, -0.85, 0.45], "lowerleg.l": [0, -1, -0.1], "upperleg.r": [-0.1, -0.8, -0.4], "lowerleg.r": [0, -0.6, -0.8]}},
	]},
	# Riga 18: colpo da aggrappati (guarda la parete, +Z): la mano sinistra resta sulla presa, il busto si gira
	# verso fuori e la destra cala la lama di lato e in basso, dove arriva chi sale o chi vola accanto.
	"Colpo_Parete": {"durata": 0.42, "mirata": true, "ciclo": false, "chiavi": [
		{"t": 0.0, "ossa": {"spine": [0, 1, 0.1], "chest": [0, 1, 0.1], "head": [0.05, 1, 0.0], "upperarm.l": [0.1, 0.92, 0.38], "lowerarm.l": [0.05, 0.95, 0.3], "upperarm.r": [-0.25, -0.2, 0.95], "lowerarm.r": [-0.05, 0.6, 0.8], "hand.r": {"lama": [0, 0.3, 0.95]}, "upperleg.r": [-0.05, -0.15, 1.0], "lowerleg.r": [0, -1, 0.15], "upperleg.l": [0.05, -1, 0.12], "lowerleg.l": [0, -1, 0.05]}},
		{"t": 0.1, "ossa": {"spine": [0, 1, 0.1], "chest": [-0.15, 1, -0.15], "head": [-0.25, 0.9, -0.35], "upperarm.l": [0.1, 0.92, 0.38], "lowerarm.l": [0.05, 0.95, 0.3], "upperarm.r": [-0.55, 0.6, -0.58], "lowerarm.r": [-0.25, 0.9, -0.35], "hand.r": {"lama": [-0.15, 0.75, -0.65]}, "upperleg.r": [-0.05, -0.15, 1.0], "lowerleg.r": [0, -1, 0.15], "upperleg.l": [0.05, -1, 0.12], "lowerleg.l": [0, -1, 0.05]}},
		{"t": 0.2, "ossa": {"spine": [0, 1, 0.1], "chest": [-0.2, 1, -0.2], "head": [-0.25, 0.75, -0.6], "upperarm.l": [0.1, 0.92, 0.38], "lowerarm.l": [0.05, 0.95, 0.3], "upperarm.r": [-0.6, -0.1, -0.8], "lowerarm.r": [-0.35, -0.3, -0.88], "hand.r": {"lama": [-0.2, -0.45, -0.87]}, "upperleg.r": [-0.05, -0.15, 1.0], "lowerleg.r": [0, -1, 0.15], "upperleg.l": [0.05, -1, 0.12], "lowerleg.l": [0, -1, 0.05]}},
		{"t": 0.28, "ossa": {"spine": [0, 1, 0.1], "chest": [-0.15, 1, -0.15], "head": [-0.2, 0.7, -0.68], "upperarm.l": [0.1, 0.92, 0.38], "lowerarm.l": [0.05, 0.95, 0.3], "upperarm.r": [-0.4, -0.72, -0.57], "lowerarm.r": [-0.2, -0.92, -0.35], "hand.r": {"lama": [-0.1, -0.95, -0.3]}, "upperleg.r": [-0.05, -0.15, 1.0], "lowerleg.r": [0, -1, 0.15], "upperleg.l": [0.05, -1, 0.12], "lowerleg.l": [0, -1, 0.05]}},
		{"t": 0.42, "ossa": {"spine": [0, 1, 0.1], "chest": [0, 1, 0.1], "head": [0.05, 1, 0.0], "upperarm.l": [0.1, 0.92, 0.38], "lowerarm.l": [0.05, 0.95, 0.3], "upperarm.r": [-0.25, -0.2, 0.95], "lowerarm.r": [-0.05, 0.6, 0.8], "hand.r": {"lama": [0, 0.3, 0.95]}, "upperleg.r": [-0.05, -0.15, 1.0], "lowerleg.r": [0, -1, 0.15], "upperleg.l": [0.05, -1, 0.12], "lowerleg.l": [0, -1, 0.05]}},
	]},
	# Riga 18: affondo nuotando. Nel gioco la figura si inclina di 75 gradi ("inclina" in protagonista.json): l'alto
	# del modello diventa l'avanti. Braccio raccolto al petto, poi disteso sopra la testa (= avanti), gambe a forbice.
	"Colpo_Nuoto": {"durata": 0.42, "mirata": true, "ciclo": false, "chiavi": [
		{"t": 0.0, "ossa": {"spine": [0, 1, 0.05], "chest": [0, 1, 0.05], "head": [0, 0.5, -0.85], "upperarm.r": [-0.3, -0.75, 0.6], "lowerarm.r": [-0.1, 0.65, 0.75], "hand.r": {"lama": [0, 1, 0.1]}, "upperarm.l": [0.25, -0.95, 0.12], "lowerarm.l": [0.1, -1, 0.05], "upperleg.r": [-0.05, -1, 0.25], "lowerleg.r": [0, -1, -0.3], "upperleg.l": [0.05, -1, -0.2], "lowerleg.l": [0, -1, 0.1]}},
		{"t": 0.11, "ossa": {"spine": [0, 1, 0.05], "chest": [0, 1, 0.05], "head": [0, 0.5, -0.85], "upperarm.r": [-0.35, -0.85, 0.4], "lowerarm.r": [-0.15, 0.4, 0.9], "hand.r": {"lama": [0, 0.95, 0.3]}, "upperarm.l": [0.25, -0.95, 0.12], "lowerarm.l": [0.1, -1, 0.05], "upperleg.r": [-0.05, -1, 0.25], "lowerleg.r": [0, -1, -0.3], "upperleg.l": [0.05, -1, -0.2], "lowerleg.l": [0, -1, 0.1]}},
		{"t": 0.2, "ossa": {"spine": [0, 1, 0.05], "chest": [0, 1, 0.05], "head": [0, 0.5, -0.85], "upperarm.r": [-0.15, 0.95, 0.25], "lowerarm.r": [-0.05, 1, 0.08], "hand.r": {"lama": [0, 1, 0.02]}, "upperarm.l": [0.25, -0.95, 0.12], "lowerarm.l": [0.1, -1, 0.05], "upperleg.r": [-0.05, -1, -0.2], "lowerleg.r": [0, -1, 0.1], "upperleg.l": [0.05, -1, 0.25], "lowerleg.l": [0, -1, -0.3]}},
		{"t": 0.28, "ossa": {"spine": [0, 1, 0.05], "chest": [0, 1, 0.05], "head": [0, 0.5, -0.85], "upperarm.r": [-0.15, 0.95, 0.25], "lowerarm.r": [-0.05, 1, 0.08], "hand.r": {"lama": [0, 1, 0.02]}, "upperarm.l": [0.25, -0.95, 0.12], "lowerarm.l": [0.1, -1, 0.05], "upperleg.r": [-0.05, -1, -0.2], "lowerleg.r": [0, -1, 0.1], "upperleg.l": [0.05, -1, 0.25], "lowerleg.l": [0, -1, -0.3]}},
		{"t": 0.42, "ossa": {"spine": [0, 1, 0.05], "chest": [0, 1, 0.05], "head": [0, 0.5, -0.85], "upperarm.r": [-0.3, -0.75, 0.6], "lowerarm.r": [-0.1, 0.65, 0.75], "hand.r": {"lama": [0, 1, 0.1]}, "upperarm.l": [0.25, -0.95, 0.12], "lowerarm.l": [0.1, -1, 0.05], "upperleg.r": [-0.05, -1, 0.25], "lowerleg.r": [0, -1, -0.3], "upperleg.l": [0.05, -1, -0.2], "lowerleg.l": [0, -1, 0.1]}},
	]},
	"Colpo_Scudo": {"durata": 0.57, "mirata": true, "ciclo": false, "chiavi": [
		{"t": 0.0, "bacino": [0, -0.05, 0], "ossa": {"spine": [0, 1, 0.08], "chest": [0, 1, 0.05], "head": [0, 1, 0.05], "upperarm.r": [-0.3, -0.9, 0.2], "lowerarm.r": [-0.05, -0.6, 0.8], "hand.r": {"lama": [0, -0.3, 0.95]}, "upperleg.r": [-0.05, -0.95, 0.3], "lowerleg.r": [0, -1, 0.05], "upperleg.l": [0.05, -0.95, -0.28], "lowerleg.l": [0, -1, -0.18], "upperarm.l": [0.3, -0.6, 0.75], "lowerarm.l": [-0.1, 0.15, 0.98], "hand.l": {"riposo": [0, 1, 0], "lama": [0.12, 0, 1]}}},
		{"t": 0.14, "bacino": [0, -0.1, -0.04], "ossa": {"spine": [0, 1, -0.12], "chest": [0, 1, -0.1], "head": [0, 1, 0.05], "upperarm.r": [-0.3, -0.9, 0.2], "lowerarm.r": [-0.05, -0.6, 0.8], "hand.r": {"lama": [0, -0.3, 0.95]}, "upperleg.r": [-0.05, -0.85, 0.5], "lowerleg.r": [0, -1, -0.05], "upperleg.l": [0.05, -0.9, -0.42], "lowerleg.l": [0, -1, -0.25], "upperarm.l": [0.35, -0.6, -0.3], "lowerarm.l": [0, 0.1, 0.99], "hand.l": {"riposo": [0, 1, 0], "lama": [0.12, 0, 1]}}},
		{"t": 0.22, "bacino": [0, -0.12, 0.08], "ossa": {"spine": [0, 1, 0.35], "chest": [0, 1, 0.3], "head": [0, 1, 0.25], "upperarm.r": [-0.3, -0.9, 0.2], "lowerarm.r": [-0.05, -0.6, 0.8], "hand.r": {"lama": [0, -0.3, 0.95]}, "upperleg.r": [-0.05, -0.7, 0.7], "lowerleg.r": [0, -1, 0.03], "upperleg.l": [0.05, -0.75, -0.65], "lowerleg.l": [0, -0.75, -0.65], "upperarm.l": [0.15, -0.1, 1], "lowerarm.l": [0, 0.0, 1], "hand.l": {"riposo": [0, 1, 0], "lama": [0.12, 0, 1]}}},
		{"t": 0.36, "bacino": [0, -0.12, 0.07], "ossa": {"spine": [0, 1, 0.3], "chest": [0, 1, 0.26], "head": [0, 1, 0.22], "upperarm.r": [-0.3, -0.9, 0.2], "lowerarm.r": [-0.05, -0.6, 0.8], "hand.r": {"lama": [0, -0.3, 0.95]}, "upperleg.r": [-0.05, -0.7, 0.7], "lowerleg.r": [0, -1, 0.03], "upperleg.l": [0.05, -0.75, -0.65], "lowerleg.l": [0, -0.75, -0.65], "upperarm.l": [0.15, -0.1, 1], "lowerarm.l": [0, 0.0, 1], "hand.l": {"riposo": [0, 1, 0], "lama": [0.12, 0, 1]}}},
		{"t": 0.47, "bacino": [0, -0.08, 0.04], "ossa": {"spine": [0, 1, 0.08], "chest": [0, 1, 0.05], "head": [0, 1, 0.05], "upperarm.r": [-0.3, -0.9, 0.2], "lowerarm.r": [-0.05, -0.6, 0.8], "hand.r": {"lama": [0, -0.3, 0.95]}, "upperleg.r": [-0.05, -0.85, 0.5], "lowerleg.r": [0, -1, -0.05], "upperleg.l": [0.05, -0.9, -0.42], "lowerleg.l": [0, -1, -0.25], "upperarm.l": [0.3, -0.6, 0.75], "lowerarm.l": [-0.1, 0.15, 0.98], "hand.l": {"riposo": [0, 1, 0], "lama": [0.12, 0, 1]}}},
		{"t": 0.57, "bacino": [0, -0.05, 0.02], "ossa": {"spine": [0, 1, 0.08], "chest": [0, 1, 0.05], "head": [0, 1, 0.05], "upperarm.r": [-0.3, -0.9, 0.2], "lowerarm.r": [-0.05, -0.6, 0.8], "hand.r": {"lama": [0, -0.3, 0.95]}, "upperleg.r": [-0.05, -0.95, 0.3], "lowerleg.r": [0, -1, 0.05], "upperleg.l": [0.05, -0.95, -0.28], "lowerleg.l": [0, -1, -0.18], "upperarm.l": [0.3, -0.9, 0.3], "lowerarm.l": [0.05, -0.4, 0.9], "hand.l": {"riposo": [0, 1, 0], "lama": [0.12, 0, 1]}}},
	]},
	"Mazzata": {"durata": 0.93, "mirata": true, "ciclo": false, "chiavi": [
		{"t": 0.0, "bacino": [0, -0.13, -0.06], "ossa": {"spine": [0, 1, -0.35], "chest": [0, 1, -0.3], "head": [0, 1, 0.12], "upperarm.r": [-0.15, 0.95, -0.35], "lowerarm.r": [0, 0.55, -0.85], "hand.r": {"lama": [0, 0.05, -1]}, "upperleg.r": [-0.05, -0.85, 0.5], "lowerleg.r": [0, -1, -0.15], "upperleg.l": [0.05, -0.9, -0.42], "lowerleg.l": [0, -1, -0.35], "upperarm.l": [0.3, -0.6, 0.75], "lowerarm.l": [0.1, -0.4, 0.9], "hand.l": {"riposo": [0, 1, 0], "lama": [0.12, 0, 1]}}},
		{"t": 0.1, "bacino": [0, -0.12, 0], "ossa": {"spine": [0, 1, -0.05], "chest": [0, 1, -0.05], "head": [0, 1, 0.05], "upperarm.r": [-0.15, 1, 0.05], "lowerarm.r": [0, 1, 0.2], "hand.r": {"lama": [0, 1, 0.15]}, "upperleg.r": [-0.05, -0.85, 0.5], "lowerleg.r": [0, -1, -0.05], "upperleg.l": [0.05, -0.9, -0.42], "lowerleg.l": [0, -1, -0.25], "upperarm.l": [0.3, -0.75, 0.5], "lowerarm.l": [0.1, -0.6, 0.75], "hand.l": {"riposo": [0, 1, 0], "lama": [0.12, 0, 1]}}},
		{"t": 0.16, "bacino": [0, -0.18, 0.03], "ossa": {"spine": [0, 0.95, 0.3], "chest": [0, 0.95, 0.3], "head": [0, 1, 0.25], "upperarm.r": [-0.15, 0.75, 0.65], "lowerarm.r": [0, 0.5, 0.86], "hand.r": {"lama": [0, 0.6, 0.8]}, "upperleg.r": [-0.05, -0.85, 0.5], "lowerleg.r": [0, -1, -0.05], "upperleg.l": [0.05, -0.9, -0.42], "lowerleg.l": [0, -1, -0.25], "upperarm.l": [0.3, -0.85, 0.1], "lowerarm.l": [0.15, -0.7, 0.3], "hand.l": {"riposo": [0, 1, 0], "lama": [0.12, 0, 1]}}},
		{"t": 0.21, "bacino": [0, -0.26, 0.06], "ossa": {"spine": [0, 0.8, 0.6], "chest": [0, 0.78, 0.62], "head": [0, 0.95, 0.4], "upperarm.r": [-0.12, 0.0, 1], "lowerarm.r": [0, -0.5, 0.86], "hand.r": {"lama": [0, -0.5, 0.86]}, "upperleg.r": [-0.05, -0.55, 0.83], "lowerleg.r": [0, -1, -0.15], "upperleg.l": [0.05, -0.6, -0.8], "lowerleg.l": [0, -0.65, -0.75], "upperarm.l": [0.35, -0.7, -0.4], "lowerarm.l": [0.15, -0.6, -0.5], "hand.l": {"riposo": [0, 1, 0], "lama": [0.12, 0, 1]}}},
		{"t": 0.25, "bacino": [0, -0.36, 0.1], "ossa": {"spine": [0, 0.65, 0.75], "chest": [0, 0.6, 0.8], "head": [0, 0.8, 0.55], "upperarm.r": [-0.1, -0.5, 0.86], "lowerarm.r": [0, -0.85, 0.52], "hand.r": {"lama": [0, -0.97, 0.25]}, "upperleg.r": [-0.05, -0.45, 0.89], "lowerleg.r": [0, -1, -0.2], "upperleg.l": [0.05, -0.6, -0.8], "lowerleg.l": [0, -0.65, -0.75], "upperarm.l": [0.35, -0.5, -0.8], "lowerarm.l": [0.15, -0.4, -0.9], "hand.l": {"riposo": [0, 1, 0], "lama": [0.12, 0, 1]}}},
		{"t": 0.55, "bacino": [0, -0.35, 0.1], "ossa": {"spine": [0, 0.68, 0.73], "chest": [0, 0.63, 0.77], "head": [0, 0.82, 0.52], "upperarm.r": [-0.1, -0.5, 0.86], "lowerarm.r": [0, -0.85, 0.52], "hand.r": {"lama": [0, -0.97, 0.22]}, "upperleg.r": [-0.05, -0.45, 0.89], "lowerleg.r": [0, -1, -0.2], "upperleg.l": [0.05, -0.6, -0.8], "lowerleg.l": [0, -0.65, -0.75], "upperarm.l": [0.35, -0.5, -0.8], "lowerarm.l": [0.15, -0.4, -0.9], "hand.l": {"riposo": [0, 1, 0], "lama": [0.12, 0, 1]}}},
		{"t": 0.75, "bacino": [0, -0.15, 0.05], "ossa": {"spine": [0, 1, 0.3], "chest": [0, 1, 0.25], "head": [0, 1, 0.05], "upperarm.r": [-0.2, -0.95, 0.2], "lowerarm.r": [-0.05, -0.8, 0.6], "hand.r": {"lama": [0, -0.5, 0.86]}, "upperleg.r": [-0.05, -0.85, 0.5], "lowerleg.r": [0, -1, -0.05], "upperleg.l": [0.05, -0.9, -0.42], "lowerleg.l": [0, -1, -0.25], "upperarm.l": [0.3, -0.9, 0.3], "lowerarm.l": [0.05, -0.4, 0.9], "hand.l": {"riposo": [0, 1, 0], "lama": [0.12, 0, 1]}}},
		{"t": 0.93, "bacino": [0, -0.05, 0.02], "ossa": {"spine": [0, 1, 0.08], "chest": [0, 1, 0.05], "head": [0, 1, 0.05], "upperarm.r": [-0.3, -0.7, 0.6], "lowerarm.r": [-0.1, -0.05, 1], "hand.r": {"lama": [0, 0.3, 0.95]}, "upperleg.r": [-0.05, -0.95, 0.3], "lowerleg.r": [0, -1, 0.05], "upperleg.l": [0.05, -0.95, -0.28], "lowerleg.l": [0, -1, -0.18], "upperarm.l": [0.3, -0.9, 0.3], "lowerarm.l": [0.05, -0.4, 0.9], "hand.l": {"riposo": [0, 1, 0], "lama": [0.12, 0, 1]}}},
	]},
	# Gigante (0.1.70, riga 11c, a mani nude): pugno (il pugno destro caricato dietro la spalla per tutto il segnale, peso
	# sul piede dietro, poi l'affondo col busto in avanti) e schianto (le due mani unite sopra la testa, poi le nocche a
	# terra con le ginocchia piegate: l'onda nasce da lì).
	"Pugno_Gigante": {"durata": 1.0, "mirata": true, "ciclo": false, "chiavi": [
		{"t": 0.0, "bacino": [0, -0.08, -0.08], "ossa": {"spine": [0, 1, 0.05], "chest": [0, 1, -0.05], "head": [0, 1, 0.25], "upperarm.r": [-0.3, -0.1, -0.95], "lowerarm.r": [-0.05, 0.55, -0.83], "upperarm.l": [0.3, -0.75, 0.55], "lowerarm.l": [0.05, 0.2, 0.98], "upperleg.r": [-0.05, -0.9, 0.42], "lowerleg.r": [0, -1, 0.05], "upperleg.l": [0.05, -0.8, -0.6], "lowerleg.l": [0, -0.85, -0.5]}},
		{"t": 0.38, "bacino": [0, -0.1, -0.1], "ossa": {"spine": [0, 1, 0.0], "chest": [0, 1, -0.1], "head": [0, 1, 0.25], "upperarm.r": [-0.3, -0.05, -0.95], "lowerarm.r": [-0.05, 0.6, -0.8], "upperarm.l": [0.3, -0.75, 0.55], "lowerarm.l": [0.05, 0.2, 0.98], "upperleg.r": [-0.05, -0.9, 0.42], "lowerleg.r": [0, -1, 0.05], "upperleg.l": [0.05, -0.8, -0.6], "lowerleg.l": [0, -0.85, -0.5]}},
		{"t": 0.5, "bacino": [0, -0.14, 0.12], "ossa": {"spine": [0, 0.92, 0.4], "chest": [0, 0.9, 0.45], "head": [0, 0.95, 0.35], "upperarm.r": [-0.15, 0.05, 1], "lowerarm.r": [0, 0.08, 1], "upperarm.l": [0.3, -0.75, 0.55], "lowerarm.l": [0.05, 0.2, 0.98], "upperleg.r": [-0.05, -0.7, 0.72], "lowerleg.r": [0, -1, -0.1], "upperleg.l": [0.05, -0.85, -0.52], "lowerleg.l": [0, -0.95, -0.3]}},
		{"t": 0.7, "bacino": [0, -0.14, 0.12], "ossa": {"spine": [0, 0.92, 0.42], "chest": [0, 0.9, 0.46], "head": [0, 0.95, 0.35], "upperarm.r": [-0.15, 0.0, 1], "lowerarm.r": [0, 0.02, 1], "upperarm.l": [0.3, -0.75, 0.55], "lowerarm.l": [0.05, 0.2, 0.98], "upperleg.r": [-0.05, -0.7, 0.72], "lowerleg.r": [0, -1, -0.1], "upperleg.l": [0.05, -0.85, -0.52], "lowerleg.l": [0, -0.95, -0.3]}},
		{"t": 1.0, "bacino": [0, -0.08, 0.0], "ossa": {"spine": [0, 1, 0.2], "chest": [0, 1, 0.15], "head": [0, 1, 0.25], "upperarm.r": [-0.3, -0.8, 0.5], "lowerarm.r": [-0.1, -0.3, 0.95], "upperarm.l": [0.3, -0.75, 0.55], "lowerarm.l": [0.05, 0.2, 0.98], "upperleg.r": [-0.05, -0.85, 0.5], "lowerleg.r": [0, -1, -0.05], "upperleg.l": [0.05, -0.9, -0.42], "lowerleg.l": [0, -1, -0.25]}},
	]},
	"Schianto_Gigante": {"durata": 1.3, "mirata": true, "ciclo": false, "chiavi": [
		{"t": 0.0, "bacino": [0, -0.04, -0.06], "ossa": {"spine": [0, 1, -0.22], "chest": [0, 1, -0.28], "head": [0, 1, 0.0], "upperarm.r": [-0.2, 0.95, -0.15], "lowerarm.r": [0.35, 0.9, 0.2], "upperarm.l": [0.2, 0.95, -0.15], "lowerarm.l": [-0.35, 0.9, 0.2], "upperleg.r": [-0.05, -0.85, 0.5], "lowerleg.r": [0, -1, -0.05], "upperleg.l": [0.05, -0.9, -0.42], "lowerleg.l": [0, -1, -0.25]}},
		{"t": 0.55, "bacino": [0, -0.04, -0.08], "ossa": {"spine": [0, 1, -0.28], "chest": [0, 1, -0.34], "head": [0, 1, -0.05], "upperarm.r": [-0.2, 0.97, -0.2], "lowerarm.r": [0.35, 0.9, 0.15], "upperarm.l": [0.2, 0.97, -0.2], "lowerarm.l": [-0.35, 0.9, 0.15], "upperleg.r": [-0.05, -0.85, 0.5], "lowerleg.r": [0, -1, -0.05], "upperleg.l": [0.05, -0.9, -0.42], "lowerleg.l": [0, -1, -0.25]}},
		{"t": 0.66, "bacino": [0, -0.22, 0.06], "ossa": {"spine": [0, 0.75, 0.66], "chest": [0, 0.7, 0.72], "head": [0, 0.8, 0.6], "upperarm.r": [-0.12, 0.2, 0.97], "lowerarm.r": [0.05, -0.4, 0.92], "upperarm.l": [0.12, 0.2, 0.97], "lowerarm.l": [-0.05, -0.4, 0.92], "upperleg.r": [-0.1, -0.6, 0.8], "lowerleg.r": [0, -1, -0.1], "upperleg.l": [0.1, -0.7, -0.6], "lowerleg.l": [0, -0.8, -0.6]}},
		{"t": 0.74, "bacino": [0, -0.46, 0.14], "ossa": {"spine": [0, 0.3, 0.95], "chest": [0, 0.22, 0.97], "head": [0, 0.85, 0.52], "upperarm.r": [-0.1, -0.72, 0.68], "lowerarm.r": [-0.02, -1, 0.05], "upperarm.l": [0.1, -0.72, 0.68], "lowerarm.l": [0.02, -1, 0.05], "upperleg.r": [-0.1, -0.45, 0.89], "lowerleg.r": [0, -1, -0.15], "upperleg.l": [0.1, -0.55, -0.7], "lowerleg.l": [0, -0.6, -0.8]}},
		{"t": 1.0, "bacino": [0, -0.45, 0.14], "ossa": {"spine": [0, 0.32, 0.95], "chest": [0, 0.24, 0.97], "head": [0, 0.86, 0.5], "upperarm.r": [-0.1, -0.72, 0.68], "lowerarm.r": [-0.02, -1, 0.05], "upperarm.l": [0.1, -0.72, 0.68], "lowerarm.l": [0.02, -1, 0.05], "upperleg.r": [-0.1, -0.45, 0.89], "lowerleg.r": [0, -1, -0.15], "upperleg.l": [0.1, -0.55, -0.7], "lowerleg.l": [0, -0.6, -0.8]}},
		{"t": 1.3, "bacino": [0, -0.08, 0.0], "ossa": {"spine": [0, 1, 0.2], "chest": [0, 1, 0.15], "head": [0, 1, 0.25], "upperarm.r": [-0.3, -0.8, 0.5], "lowerarm.r": [-0.1, -0.3, 0.95], "upperarm.l": [0.3, -0.75, 0.55], "lowerarm.l": [0.05, 0.2, 0.98], "upperleg.r": [-0.05, -0.85, 0.5], "lowerleg.r": [0, -1, -0.05], "upperleg.l": [0.05, -0.9, -0.42], "lowerleg.l": [0, -1, -0.25]}},
	]},
	# Mago (0.1.63, eremita col bastone nella mano destra): evoca (colonna di luce: bastone alto sopra la testa, poi
	# piantato avanti), svanisce (passo d'ombra: si raccoglie nel mantello e si accuccia), richiamo (sfera che insegue:
	# raccoglie la luce al petto e la spinge col bastone).
	# Mago (0.1.63, eremita col bastone nella mano destra): evoca (colonna di luce: bastone in orizzontale sopra la testa
	# con le due mani e schiena inarcata, poi piantato a terra davanti), svanisce (passo d'ombra: si raccoglie nel mantello
	# e resta accucciato), richiamo (sfera che insegue: bastone tirato indietro in orizzontale, poi spinto avanti).
	"Evoca": {"durata": 1.6, "mirata": true, "ciclo": false, "chiavi": [
		{"t": 0.0, "bacino": [0, -0.04, 0], "ossa": {"spine": [0, 1, 0.05], "chest": [0, 1, 0.03], "head": [0, 1, 0.08], "upperarm.r": [-0.3, -0.85, 0.4], "lowerarm.r": [-0.1, -0.2, 1], "hand.r": {"lama": [0, 1, 0.1]}, "upperarm.l": [0.3, -0.92, 0.2], "lowerarm.l": [0.1, -0.7, 0.7], "upperleg.r": [-0.05, -0.95, 0.3], "lowerleg.r": [0, -1, 0.05], "upperleg.l": [0.05, -0.95, -0.28], "lowerleg.l": [0, -1, -0.18]}},
		{"t": 0.3, "bacino": [0, -0.02, -0.04], "ossa": {"spine": [0, 1, -0.12], "chest": [0, 1, -0.17], "head": [0, 1, -0.19], "upperarm.r": [-0.25, 0.80, 0.4], "lowerarm.r": [-0.05, 0.75, -0.5], "hand.r": {"lama": [0, 0.12, 1]}, "upperarm.l": [0.25, 0.70, 0.6], "lowerarm.l": [-0.05, 0.8, 0.45], "upperleg.r": [-0.05, -0.95, 0.3], "lowerleg.r": [0, -1, 0.05], "upperleg.l": [0.05, -0.95, -0.28], "lowerleg.l": [0, -1, -0.18]}},
		{"t": 0.7, "bacino": [0, -0.02, -0.05], "ossa": {"spine": [0, 1, -0.20], "chest": [0, 1, -0.28], "head": [0, 1, -0.32], "upperarm.r": [-0.25, 0.85, 0.4], "lowerarm.r": [-0.05, 0.75, -0.5], "hand.r": {"lama": [0, 0.12, 1]}, "upperarm.l": [0.25, 0.75, 0.6], "lowerarm.l": [-0.05, 0.8, 0.45], "upperleg.r": [-0.05, -0.95, 0.3], "lowerleg.r": [0, -1, 0.05], "upperleg.l": [0.05, -0.95, -0.28], "lowerleg.l": [0, -1, -0.18]}},
		{"t": 1.05, "bacino": [0, -0.02, -0.06], "ossa": {"spine": [0, 1, -0.26], "chest": [0, 1, -0.36], "head": [0, 1, -0.42], "upperarm.r": [-0.25, 0.88, 0.4], "lowerarm.r": [-0.05, 0.75, -0.5], "hand.r": {"lama": [0, 0.12, 1]}, "upperarm.l": [0.25, 0.78, 0.6], "lowerarm.l": [-0.05, 0.8, 0.45], "upperleg.r": [-0.05, -0.95, 0.3], "lowerleg.r": [0, -1, 0.05], "upperleg.l": [0.05, -0.95, -0.28], "lowerleg.l": [0, -1, -0.18]}},
		{"t": 1.18, "bacino": [0, -0.16, 0.06], "ossa": {"spine": [0, 0.9, 0.42], "chest": [0, 0.88, 0.46], "head": [0, 0.95, 0.3], "upperarm.r": [-0.2, -0.45, 0.87], "lowerarm.r": [-0.05, -0.35, 0.94], "hand.r": {"lama": [0, 1, 0.12]}, "upperarm.l": [0.3, -0.25, 0.92], "lowerarm.l": [-0.1, 0.1, 1], "upperleg.r": [-0.05, -0.75, 0.66], "lowerleg.r": [0, -1, -0.05], "upperleg.l": [0.05, -0.9, -0.42], "lowerleg.l": [0, -0.95, -0.3]}},
		{"t": 1.4, "bacino": [0, -0.14, 0.05], "ossa": {"spine": [0, 0.92, 0.38], "chest": [0, 0.9, 0.42], "head": [0, 0.97, 0.25], "upperarm.r": [-0.2, -0.45, 0.87], "lowerarm.r": [-0.05, -0.3, 0.95], "hand.r": {"lama": [0, 1, 0.1]}, "upperarm.l": [0.3, -0.25, 0.92], "lowerarm.l": [-0.1, 0.1, 1], "upperleg.r": [-0.05, -0.75, 0.66], "lowerleg.r": [0, -1, -0.05], "upperleg.l": [0.05, -0.9, -0.42], "lowerleg.l": [0, -0.95, -0.3]}},
		{"t": 1.6, "bacino": [0, -0.04, 0], "ossa": {"spine": [0, 1, 0.05], "chest": [0, 1, 0.03], "head": [0, 1, 0.08], "upperarm.r": [-0.3, -0.85, 0.4], "lowerarm.r": [-0.1, -0.2, 1], "hand.r": {"lama": [0, 1, 0.1]}, "upperarm.l": [0.3, -0.92, 0.2], "lowerarm.l": [0.1, -0.7, 0.7], "upperleg.r": [-0.05, -0.95, 0.3], "lowerleg.r": [0, -1, 0.05], "upperleg.l": [0.05, -0.95, -0.28], "lowerleg.l": [0, -1, -0.18]}},
	]},
	"Svanisce": {"durata": 0.36, "mirata": true, "ciclo": false, "chiavi": [
		{"t": 0.0, "bacino": [0, -0.04, 0], "ossa": {"spine": [0, 1, 0.05], "chest": [0, 1, 0.03], "head": [0, 1, 0.08], "upperarm.r": [-0.3, -0.85, 0.4], "lowerarm.r": [-0.1, -0.2, 1], "hand.r": {"lama": [0, 1, 0.1]}, "upperarm.l": [0.3, -0.92, 0.2], "lowerarm.l": [0.1, -0.7, 0.7], "upperleg.r": [-0.05, -0.95, 0.3], "lowerleg.r": [0, -1, 0.05], "upperleg.l": [0.05, -0.95, -0.28], "lowerleg.l": [0, -1, -0.18]}},
		{"t": 0.18, "bacino": [0, -0.34, -0.02], "ossa": {"spine": [0, 0.75, 0.66], "chest": [0, 0.7, 0.72], "head": [0, 0.5, 0.86], "upperarm.r": [-0.15, -0.55, 0.82], "lowerarm.r": [0.35, 0.5, 0.8], "hand.r": {"lama": [0, 1, 0.15]}, "upperarm.l": [0.2, -0.5, 0.84], "lowerarm.l": [-0.45, 0.25, 0.85], "upperleg.r": [-0.05, -0.5, 0.86], "lowerleg.r": [0, -1, -0.12], "upperleg.l": [0.05, -0.6, 0.6], "lowerleg.l": [0, -0.95, -0.32]}},
		{"t": 0.36, "bacino": [0, -0.36, -0.02], "ossa": {"spine": [0, 0.72, 0.69], "chest": [0, 0.67, 0.74], "head": [0, 0.45, 0.89], "upperarm.r": [-0.15, -0.55, 0.82], "lowerarm.r": [0.35, 0.5, 0.8], "hand.r": {"lama": [0, 1, 0.15]}, "upperarm.l": [0.2, -0.5, 0.84], "lowerarm.l": [-0.45, 0.25, 0.85], "upperleg.r": [-0.05, -0.48, 0.88], "lowerleg.r": [0, -1, -0.12], "upperleg.l": [0.05, -0.58, 0.62], "lowerleg.l": [0, -0.95, -0.32]}},
	]},
	"Richiamo": {"durata": 1.1, "mirata": true, "ciclo": false, "chiavi": [
		{"t": 0.0, "bacino": [0, -0.04, 0], "ossa": {"spine": [0, 1, 0.05], "chest": [0, 1, 0.03], "head": [0, 1, 0.08], "upperarm.r": [-0.3, -0.85, 0.4], "lowerarm.r": [-0.1, -0.2, 1], "hand.r": {"lama": [0, 1, 0.1]}, "upperarm.l": [0.3, -0.92, 0.2], "lowerarm.l": [0.1, -0.7, 0.7], "upperleg.r": [-0.05, -0.95, 0.3], "lowerleg.r": [0, -1, 0.05], "upperleg.l": [0.05, -0.95, -0.28], "lowerleg.l": [0, -1, -0.18]}},
		{"t": 0.28, "bacino": [0, -0.08, -0.05], "ossa": {"spine": [0, 1, -0.12], "chest": [0, 1, -0.16], "head": [0, 1, 0.08], "upperarm.r": [-0.3, -0.75, -0.6], "lowerarm.r": [-0.1, -0.2, -0.98], "hand.r": {"lama": [0, 0.08, -1]}, "upperarm.l": [0.25, -0.75, 0.6], "lowerarm.l": [-0.5, 0.55, 0.65], "upperleg.r": [-0.05, -0.92, 0.38], "lowerleg.r": [0, -1, 0.05], "upperleg.l": [0.05, -0.9, -0.42], "lowerleg.l": [0, -1, -0.2]}},
		{"t": 0.45, "bacino": [0, -0.1, 0.06], "ossa": {"spine": [0, 0.95, 0.3], "chest": [0, 0.93, 0.36], "head": [0, 1, 0.2], "upperarm.r": [-0.2, 0.05, 1], "lowerarm.r": [-0.05, 0.2, 1], "hand.r": {"lama": [0, 0.35, 0.94]}, "upperarm.l": [0.3, -0.15, 0.95], "lowerarm.l": [0.1, 0.05, 1], "upperleg.r": [-0.05, -0.75, 0.66], "lowerleg.r": [0, -1, -0.05], "upperleg.l": [0.05, -0.9, -0.42], "lowerleg.l": [0, -0.95, -0.3]}},
		{"t": 0.72, "bacino": [0, -0.1, 0.06], "ossa": {"spine": [0, 0.95, 0.3], "chest": [0, 0.93, 0.36], "head": [0, 1, 0.2], "upperarm.r": [-0.2, 0.05, 1], "lowerarm.r": [-0.05, 0.2, 1], "hand.r": {"lama": [0, 0.35, 0.94]}, "upperarm.l": [0.3, -0.15, 0.95], "lowerarm.l": [0.1, 0.05, 1], "upperleg.r": [-0.05, -0.75, 0.66], "lowerleg.r": [0, -1, -0.05], "upperleg.l": [0.05, -0.9, -0.42], "lowerleg.l": [0, -0.95, -0.3]}},
		{"t": 0.8, "bacino": [0, -0.1, 0.06], "ossa": {"spine": [0, 0.95, 0.3], "chest": [0, 0.93, 0.36], "head": [0, 1, 0.2], "upperarm.r": [-0.2, 0.0, 1], "lowerarm.r": [-0.05, 0.2, 1], "hand.r": {"lama": [0, 0.25, 0.97]}, "upperarm.l": [0.3, -0.15, 0.95], "lowerarm.l": [0.1, 0.05, 1], "upperleg.r": [-0.05, -0.75, 0.66], "lowerleg.r": [0, -1, -0.05], "upperleg.l": [0.05, -0.9, -0.42], "lowerleg.l": [0, -0.95, -0.3]}},
		{"t": 1.1, "bacino": [0, -0.04, 0], "ossa": {"spine": [0, 1, 0.05], "chest": [0, 1, 0.03], "head": [0, 1, 0.08], "upperarm.r": [-0.3, -0.85, 0.4], "lowerarm.r": [-0.1, -0.2, 1], "hand.r": {"lama": [0, 1, 0.1]}, "upperarm.l": [0.3, -0.92, 0.2], "lowerarm.l": [0.1, -0.7, 0.7], "upperleg.r": [-0.05, -0.95, 0.3], "lowerleg.r": [0, -1, 0.05], "upperleg.l": [0.05, -0.95, -0.28], "lowerleg.l": [0, -1, -0.18]}},
	]},
	# Ghoul (0.1.65, riga 10e, a mani nude): artigli (due fendenti di artiglio, destro poi sinistro), scava (si rannicchia e
	# raspa la terra per sparire sotto), ulula (testa all'indietro, petto in fuori, braccia larghe: il segnale della frenesia).
	"Artigli": {"durata": 0.7, "mirata": true, "ciclo": false, "chiavi": [
		{"t": 0.0, "bacino": [0, -0.22, 0.02], "ossa": {"spine": [0, 0.85, 0.52], "chest": [0, 0.82, 0.57], "head": [0, 0.9, 0.42], "upperarm.r": [-0.3, -0.7, 0.6], "lowerarm.r": [-0.1, -0.3, 0.95], "upperarm.l": [0.3, -0.7, 0.6], "lowerarm.l": [0.1, -0.3, 0.95], "upperleg.r": [-0.05, -0.6, 0.8], "lowerleg.r": [0, -1, -0.2], "upperleg.l": [0.05, -0.75, -0.45], "lowerleg.l": [0, -0.85, -0.5]}},
		{"t": 0.24, "bacino": [0, -0.18, -0.04], "ossa": {"spine": [0, 0.95, 0.2], "chest": [0, 0.95, 0.1], "head": [0, 0.95, 0.3], "upperarm.r": [-0.35, 0.75, -0.55], "lowerarm.r": [-0.1, 0.9, 0.4], "upperarm.l": [0.35, -0.5, 0.75], "lowerarm.l": [0.1, -0.1, 1], "upperleg.r": [-0.05, -0.6, 0.8], "lowerleg.r": [0, -1, -0.2], "upperleg.l": [0.05, -0.75, -0.45], "lowerleg.l": [0, -0.85, -0.5]}},
		{"t": 0.34, "bacino": [0, -0.24, 0.08], "ossa": {"spine": [0, 0.8, 0.6], "chest": [0, 0.75, 0.66], "head": [0, 0.85, 0.5], "upperarm.r": [-0.25, -0.3, 0.92], "lowerarm.r": [-0.05, -0.75, 0.66], "upperarm.l": [0.35, 0.6, -0.7], "lowerarm.l": [0.1, 0.9, 0.4], "upperleg.r": [-0.05, -0.6, 0.8], "lowerleg.r": [0, -1, -0.2], "upperleg.l": [0.05, -0.75, -0.45], "lowerleg.l": [0, -0.85, -0.5]}},
		{"t": 0.44, "bacino": [0, -0.2, 0.04], "ossa": {"spine": [0, 0.88, 0.45], "chest": [0, 0.85, 0.5], "head": [0, 0.9, 0.4], "upperarm.r": [-0.3, -0.75, 0.55], "lowerarm.r": [-0.1, -0.5, 0.85], "upperarm.l": [0.35, 0.75, -0.55], "lowerarm.l": [0.1, 0.9, 0.4], "upperleg.r": [-0.05, -0.6, 0.8], "lowerleg.r": [0, -1, -0.2], "upperleg.l": [0.05, -0.75, -0.45], "lowerleg.l": [0, -0.85, -0.5]}},
		{"t": 0.55, "bacino": [0, -0.24, 0.08], "ossa": {"spine": [0, 0.8, 0.6], "chest": [0, 0.75, 0.66], "head": [0, 0.85, 0.5], "upperarm.r": [-0.3, -0.75, 0.55], "lowerarm.r": [-0.1, -0.5, 0.85], "upperarm.l": [0.25, -0.3, 0.92], "lowerarm.l": [0.05, -0.75, 0.66], "upperleg.r": [-0.05, -0.6, 0.8], "lowerleg.r": [0, -1, -0.2], "upperleg.l": [0.05, -0.75, -0.45], "lowerleg.l": [0, -0.85, -0.5]}},
		{"t": 0.7, "bacino": [0, -0.22, 0.02], "ossa": {"spine": [0, 0.85, 0.52], "chest": [0, 0.82, 0.57], "head": [0, 0.9, 0.42], "upperarm.r": [-0.3, -0.7, 0.6], "lowerarm.r": [-0.1, -0.3, 0.95], "upperarm.l": [0.3, -0.7, 0.6], "lowerarm.l": [0.1, -0.3, 0.95], "upperleg.r": [-0.05, -0.6, 0.8], "lowerleg.r": [0, -1, -0.2], "upperleg.l": [0.05, -0.75, -0.45], "lowerleg.l": [0, -0.85, -0.5]}},
	]},
	"Scava": {"durata": 0.4, "mirata": true, "ciclo": false, "chiavi": [
		{"t": 0.0, "bacino": [0, -0.22, 0.02], "ossa": {"spine": [0, 0.85, 0.52], "chest": [0, 0.82, 0.57], "head": [0, 0.9, 0.42], "upperarm.r": [-0.3, -0.7, 0.6], "lowerarm.r": [-0.1, -0.3, 0.95], "upperarm.l": [0.3, -0.7, 0.6], "lowerarm.l": [0.1, -0.3, 0.95], "upperleg.r": [-0.05, -0.6, 0.8], "lowerleg.r": [0, -1, -0.2], "upperleg.l": [0.05, -0.75, -0.45], "lowerleg.l": [0, -0.85, -0.5]}},
		{"t": 0.2, "bacino": [0, -0.42, 0.06], "ossa": {"spine": [0, 0.55, 0.83], "chest": [0, 0.45, 0.9], "head": [0, 0.3, 0.95], "upperarm.r": [-0.25, -0.85, 0.45], "lowerarm.r": [-0.05, -0.95, -0.2], "upperarm.l": [0.25, -0.75, 0.6], "lowerarm.l": [0.05, -0.9, 0.4], "upperleg.r": [-0.1, -0.35, 0.93], "lowerleg.r": [0, -1, -0.15], "upperleg.l": [0.1, -0.45, 0.89], "lowerleg.l": [0, -0.95, -0.3]}},
		{"t": 0.4, "bacino": [0, -0.46, 0.06], "ossa": {"spine": [0, 0.5, 0.86], "chest": [0, 0.4, 0.92], "head": [0, 0.25, 0.97], "upperarm.r": [-0.25, -0.75, 0.6], "lowerarm.r": [-0.05, -0.9, 0.4], "upperarm.l": [0.25, -0.85, 0.45], "lowerarm.l": [0.05, -0.95, -0.2], "upperleg.r": [-0.1, -0.33, 0.94], "lowerleg.r": [0, -1, -0.15], "upperleg.l": [0.1, -0.43, 0.9], "lowerleg.l": [0, -0.95, -0.3]}},
	]},
	"Ulula": {"durata": 0.6, "mirata": true, "ciclo": false, "chiavi": [
		{"t": 0.0, "bacino": [0, -0.22, 0.02], "ossa": {"spine": [0, 0.85, 0.52], "chest": [0, 0.82, 0.57], "head": [0, 0.9, 0.42], "upperarm.r": [-0.3, -0.7, 0.6], "lowerarm.r": [-0.1, -0.3, 0.95], "upperarm.l": [0.3, -0.7, 0.6], "lowerarm.l": [0.1, -0.3, 0.95], "upperleg.r": [-0.05, -0.6, 0.8], "lowerleg.r": [0, -1, -0.2], "upperleg.l": [0.05, -0.75, -0.45], "lowerleg.l": [0, -0.85, -0.5]}},
		{"t": 0.25, "bacino": [0, -0.1, -0.06], "ossa": {"spine": [0, 0.92, -0.4], "chest": [0, 0.8, -0.6], "head": [0, 0.2, -0.98], "upperarm.r": [-0.7, 0.6, -0.4], "lowerarm.r": [-0.3, 0.9, 0.3], "upperarm.l": [0.7, 0.6, -0.4], "lowerarm.l": [0.3, 0.9, 0.3], "upperleg.r": [-0.15, -0.9, 0.4], "lowerleg.r": [0, -1, 0.0], "upperleg.l": [0.15, -0.9, -0.4], "lowerleg.l": [0, -1, -0.1]}},
		{"t": 0.5, "bacino": [0, -0.1, -0.06], "ossa": {"spine": [0, 0.9, -0.44], "chest": [0, 0.78, -0.63], "head": [0, 0.15, -0.99], "upperarm.r": [-0.72, 0.62, -0.32], "lowerarm.r": [-0.3, 0.92, 0.25], "upperarm.l": [0.72, 0.62, -0.32], "lowerarm.l": [0.3, 0.92, 0.25], "upperleg.r": [-0.15, -0.9, 0.4], "lowerleg.r": [0, -1, 0.0], "upperleg.l": [0.15, -0.9, -0.4], "lowerleg.l": [0, -1, -0.1]}},
		{"t": 0.6, "bacino": [0, -0.22, 0.02], "ossa": {"spine": [0, 0.85, 0.52], "chest": [0, 0.82, 0.57], "head": [0, 0.9, 0.42], "upperarm.r": [-0.3, -0.7, 0.6], "lowerarm.r": [-0.1, -0.3, 0.95], "upperarm.l": [0.3, -0.7, 0.6], "lowerarm.l": [0.1, -0.3, 0.95], "upperleg.r": [-0.05, -0.6, 0.8], "lowerleg.r": [0, -1, -0.2], "upperleg.l": [0.05, -0.75, -0.45], "lowerleg.l": [0, -0.85, -0.5]}},
	]},
	# Ghoul: assalto (il balzo: si carica basso, poi vola disteso verso chi gioca con le braccia avanti, gambe dietro) ed
	# erompe (esce da terra: rannicchiato, poi sbuca dritto con le braccia in alto, poi si getta avanti a mordere).
	"Assalto": {"durata": 0.86, "mirata": true, "ciclo": false, "chiavi": [
		{"t": 0.0, "bacino": [0, -0.3, 0.02], "ossa": {"spine": [0, 0.7, 0.71], "chest": [0, 0.65, 0.76], "head": [0, 0.75, 0.66], "upperarm.r": [-0.3, -0.75, 0.6], "lowerarm.r": [-0.1, -0.4, 0.9], "upperarm.l": [0.3, -0.75, 0.6], "lowerarm.l": [0.1, -0.4, 0.9], "upperleg.r": [-0.05, -0.45, 0.89], "lowerleg.r": [0, -1, -0.15], "upperleg.l": [0.05, -0.6, 0.6], "lowerleg.l": [0, -0.95, -0.3]}},
		{"t": 0.2, "bacino": [0, -0.3, 0.02], "ossa": {"spine": [0, 0.7, 0.71], "chest": [0, 0.65, 0.76], "head": [0, 0.75, 0.66], "upperarm.r": [-0.3, -0.75, 0.6], "lowerarm.r": [-0.1, -0.4, 0.9], "upperarm.l": [0.3, -0.75, 0.6], "lowerarm.l": [0.1, -0.4, 0.9], "upperleg.r": [-0.05, -0.45, 0.89], "lowerleg.r": [0, -1, -0.15], "upperleg.l": [0.05, -0.6, 0.6], "lowerleg.l": [0, -0.95, -0.3]}},
		{"t": 0.3, "bacino": [0, -0.05, 0.1], "ossa": {"spine": [0, 0.35, 0.94], "chest": [0, 0.25, 0.97], "head": [0, 0.45, 0.89], "upperarm.r": [-0.3, 0.15, 0.94], "lowerarm.r": [-0.15, 0.05, 0.99], "upperarm.l": [0.3, 0.25, 0.92], "lowerarm.l": [0.15, 0.1, 0.98], "upperleg.r": [-0.05, -0.75, -0.66], "lowerleg.r": [0, -0.6, -0.8], "upperleg.l": [0.05, -0.55, -0.83], "lowerleg.l": [0, -0.75, -0.66]}},
		{"t": 0.65, "bacino": [0, -0.05, 0.1], "ossa": {"spine": [0, 0.35, 0.94], "chest": [0, 0.25, 0.97], "head": [0, 0.45, 0.89], "upperarm.r": [-0.3, 0.15, 0.94], "lowerarm.r": [-0.15, 0.05, 0.99], "upperarm.l": [0.3, 0.25, 0.92], "lowerarm.l": [0.15, 0.1, 0.98], "upperleg.r": [-0.05, -0.75, -0.66], "lowerleg.r": [0, -0.6, -0.8], "upperleg.l": [0.05, -0.55, -0.83], "lowerleg.l": [0, -0.75, -0.66]}},
		{"t": 0.76, "bacino": [0, -0.3, 0.02], "ossa": {"spine": [0, 0.7, 0.71], "chest": [0, 0.65, 0.76], "head": [0, 0.75, 0.66], "upperarm.r": [-0.3, -0.75, 0.6], "lowerarm.r": [-0.1, -0.4, 0.9], "upperarm.l": [0.3, -0.75, 0.6], "lowerarm.l": [0.1, -0.4, 0.9], "upperleg.r": [-0.05, -0.45, 0.89], "lowerleg.r": [0, -1, -0.15], "upperleg.l": [0.05, -0.6, 0.6], "lowerleg.l": [0, -0.95, -0.3]}},
		{"t": 0.86, "bacino": [0, -0.3, 0.02], "ossa": {"spine": [0, 0.7, 0.71], "chest": [0, 0.65, 0.76], "head": [0, 0.75, 0.66], "upperarm.r": [-0.3, -0.75, 0.6], "lowerarm.r": [-0.1, -0.4, 0.9], "upperarm.l": [0.3, -0.75, 0.6], "lowerarm.l": [0.1, -0.4, 0.9], "upperleg.r": [-0.05, -0.45, 0.89], "lowerleg.r": [0, -1, -0.15], "upperleg.l": [0.05, -0.6, 0.6], "lowerleg.l": [0, -0.95, -0.3]}},
	]},
	"Erompe": {"durata": 0.5, "mirata": true, "ciclo": false, "chiavi": [
		{"t": 0.0, "bacino": [0, -0.45, 0.0], "ossa": {"spine": [0, 0.5, 0.86], "chest": [0, 0.4, 0.92], "head": [0, 0.3, 0.95], "upperarm.r": [-0.3, -0.8, 0.5], "lowerarm.r": [-0.1, -0.9, 0.3], "upperarm.l": [0.3, -0.8, 0.5], "lowerarm.l": [0.1, -0.9, 0.3], "upperleg.r": [-0.1, -0.35, 0.93], "lowerleg.r": [0, -1, -0.15], "upperleg.l": [0.1, -0.45, 0.89], "lowerleg.l": [0, -0.95, -0.3]}},
		{"t": 0.15, "bacino": [0, 0.05, 0.02], "ossa": {"spine": [0, 1, 0.05], "chest": [0, 1, -0.05], "head": [0, 0.85, 0.52], "upperarm.r": [-0.45, 0.85, 0.25], "lowerarm.r": [-0.2, 0.75, 0.62], "upperarm.l": [0.45, 0.85, 0.25], "lowerarm.l": [0.2, 0.75, 0.62], "upperleg.r": [-0.08, -0.95, 0.3], "lowerleg.r": [0, -1, 0.05], "upperleg.l": [0.08, -0.95, -0.3], "lowerleg.l": [0, -1, -0.2]}},
		{"t": 0.3, "bacino": [0, -0.05, 0.06], "ossa": {"spine": [0, 0.9, 0.42], "chest": [0, 0.85, 0.5], "head": [0, 0.7, 0.71], "upperarm.r": [-0.35, 0.2, 0.92], "lowerarm.r": [-0.1, -0.4, 0.9], "upperarm.l": [0.35, 0.2, 0.92], "lowerarm.l": [0.1, -0.4, 0.9], "upperleg.r": [-0.05, -0.85, 0.5], "lowerleg.r": [0, -1, -0.05], "upperleg.l": [0.05, -0.9, -0.42], "lowerleg.l": [0, -1, -0.2]}},
		{"t": 0.5, "bacino": [0, -0.3, 0.02], "ossa": {"spine": [0, 0.7, 0.71], "chest": [0, 0.65, 0.76], "head": [0, 0.75, 0.66], "upperarm.r": [-0.3, -0.75, 0.6], "lowerarm.r": [-0.1, -0.4, 0.9], "upperarm.l": [0.3, -0.75, 0.6], "lowerarm.l": [0.1, -0.4, 0.9], "upperleg.r": [-0.05, -0.45, 0.89], "lowerleg.r": [0, -1, -0.15], "upperleg.l": [0.05, -0.6, 0.6], "lowerleg.l": [0, -0.95, -0.3]}},
	]},
	"Colpo_Sepolto": {"durata": 0.64, "mirata": true, "ciclo": false, "chiavi": [
		{"t": 0.0, "bacino": [0, -0.14, -0.04], "ossa": {
			"spine": [0, 0.95, 0.25], "chest": [0, 0.95, 0.2], "head": [0, 1, 0.2],
			"upperarm.r": [-0.3, -0.75, -0.6], "lowerarm.r": [-0.1, -0.55, -0.8], "hand.r": {"lama": [0, -0.45, -0.9]},
			"upperarm.l": [0.3, -0.1, 0.95], "lowerarm.l": [0.1, 0.1, 1],
			"upperleg.r": [-0.05, -0.8, 0.6], "lowerleg.r": [0, -1, -0.1], "upperleg.l": [0.05, -0.85, -0.5], "lowerleg.l": [0, -1, -0.3]}},
		{"t": 0.1, "bacino": [0, -0.14, 0.02], "ossa": {
			"spine": [0, 0.95, 0.3], "chest": [0, 0.95, 0.25], "head": [0, 1, 0.2],
			"upperarm.r": [-0.2, -0.95, 0.25], "lowerarm.r": [-0.05, -0.7, 0.7], "hand.r": {"lama": [0, -0.6, 0.8]},
			"upperarm.l": [0.35, -0.3, 0.6], "lowerarm.l": [0.2, -0.3, 0.8],
			"upperleg.r": [-0.05, -0.7, 0.7], "lowerleg.r": [0, -1, -0.05], "upperleg.l": [0.05, -0.8, -0.6], "lowerleg.l": [0, -0.85, -0.5]}},
		{"t": 0.16, "bacino": [0, -0.1, 0.05], "ossa": {
			"spine": [0, 1, 0.12], "chest": [0, 1, 0.05], "head": [0, 1, 0.12],
			"upperarm.r": [-0.15, -0.3, 0.95], "lowerarm.r": [0, 0.15, 1], "hand.r": {"lama": [0, 0.25, 1]},
			"upperarm.l": [0.4, -0.5, -0.3], "lowerarm.l": [0.2, -0.6, -0.3],
			"upperleg.r": [-0.05, -0.75, 0.65], "lowerleg.r": [0, -1, 0], "upperleg.l": [0.05, -0.8, -0.55], "lowerleg.l": [0, -0.85, -0.5]}},
		{"t": 0.22, "bacino": [0, -0.04, 0.06], "ossa": {
			"spine": [0, 1, -0.12], "chest": [0, 1, -0.15], "head": [0, 1, 0.05],
			"upperarm.r": [-0.15, 0.35, 0.93], "lowerarm.r": [0, 0.5, 0.86], "hand.r": {"lama": [0, 0.7, 0.72]},
			"upperarm.l": [0.4, -0.6, -0.5], "lowerarm.l": [0.2, -0.7, -0.4],
			"upperleg.r": [-0.05, -0.85, 0.5], "lowerleg.r": [0, -1, 0], "upperleg.l": [0.05, -0.9, -0.42], "lowerleg.l": [0, -0.95, -0.3]}},
		{"t": 0.36, "bacino": [0, -0.05, 0.05], "ossa": {
			"spine": [0, 1, -0.08], "chest": [0, 1, -0.1], "head": [0, 1, 0.06],
			"upperarm.r": [-0.15, 0.3, 0.95], "lowerarm.r": [0, 0.45, 0.89], "hand.r": {"lama": [0, 0.65, 0.76]},
			"upperarm.l": [0.4, -0.65, -0.45], "lowerarm.l": [0.2, -0.75, -0.35],
			"upperleg.r": [-0.05, -0.85, 0.5], "lowerleg.r": [0, -1, 0], "upperleg.l": [0.05, -0.9, -0.42], "lowerleg.l": [0, -0.95, -0.3]}},
		{"t": 0.64, "bacino": [0, -0.05, 0.02], "ossa": {
			"spine": [0, 1, 0.15], "chest": [0, 1, 0.1], "head": [0, 1, 0.08],
			"upperarm.r": [-0.3, -0.6, 0.7], "lowerarm.r": [-0.1, 0.1, 1], "hand.r": {"lama": [0, 0.4, 0.9]},
			"upperarm.l": [0.3, -0.9, 0.2], "lowerarm.l": [0.2, -0.6, 0.6],
			"upperleg.r": [-0.05, -0.85, 0.5], "lowerleg.r": [0, -1, 0.05], "upperleg.l": [0.05, -0.9, -0.4], "lowerleg.l": [0, -1, -0.25]}},
	]},
	"Fendente": {"durata": 0.71, "mirata": true, "ciclo": false, "chiavi": [
		{"t": 0.0, "bacino": [0, -0.04, 0], "ossa": {
			"spine": [0, 1, 0.1], "chest": [0, 1, 0.05], "head": [0, 1, 0.05],
			"upperarm.r": [-0.3, -0.6, 0.7], "lowerarm.r": [-0.1, 0.2, 1], "hand.r": {"lama": [0, 0.5, 0.85]},
			"upperarm.l": [0.3, -0.9, 0.2], "lowerarm.l": [0.2, -0.6, 0.6],
			"upperleg.r": [-0.05, -1, 0.25], "lowerleg.r": [0, -1, 0.05], "upperleg.l": [0.05, -1, -0.2], "lowerleg.l": [0, -1, -0.15]}},
		{"t": 0.12, "bacino": [0, -0.05, 0], "ossa": {
			"spine": [0, 1, -0.05], "chest": [0, 1, -0.05], "head": [0, 1, 0.08],
			"upperarm.r": [-0.25, 0.6, 0.4], "lowerarm.r": [-0.05, 0.9, 0.1], "hand.r": {"lama": [0, 1, 0.1]},
			"upperarm.l": [0.3, -0.5, 0.6], "lowerarm.l": [0.15, -0.3, 0.9],
			"upperleg.r": [-0.05, -0.97, 0.28], "lowerleg.r": [0, -1, 0.02], "upperleg.l": [0.05, -0.97, -0.25], "lowerleg.l": [0, -1, -0.18]}},
		{"t": 0.26, "bacino": [0, -0.07, -0.02], "ossa": {
			"spine": [0, 1, -0.18], "chest": [0, 1, -0.15], "head": [0, 1, 0.1],
			"upperarm.r": [-0.2, 0.9, -0.2], "lowerarm.r": [0, 0.6, -0.8], "hand.r": {"lama": [0, 0.45, -0.9]},
			"upperarm.l": [0.3, -0.1, 0.95], "lowerarm.l": [0.1, 0.05, 1],
			"upperleg.r": [-0.05, -0.95, 0.3], "lowerleg.r": [0, -1, 0], "upperleg.l": [0.05, -0.95, -0.3], "lowerleg.l": [0, -1, -0.2]}},
		{"t": 0.33, "bacino": [0, -0.09, 0.03], "ossa": {
			"spine": [0, 1, 0.12], "chest": [0, 1, 0.1], "head": [0, 1, 0.15],
			"upperarm.r": [-0.15, 0.95, 0.2], "lowerarm.r": [0, 0.9, 0.4], "hand.r": {"lama": [0, 1, 0.2]},
			"upperarm.l": [0.35, -0.3, 0.7], "lowerarm.l": [0.2, -0.3, 0.8],
			"upperleg.r": [-0.05, -0.85, 0.5], "lowerleg.r": [0, -1, 0], "upperleg.l": [0.05, -0.9, -0.42], "lowerleg.l": [0, -0.95, -0.32]}},
		{"t": 0.38, "bacino": [0, -0.11, 0.05], "ossa": {
			"spine": [0, 1, 0.3], "chest": [0, 1, 0.25], "head": [0, 1, 0.22],
			"upperarm.r": [-0.15, 0.5, 0.85], "lowerarm.r": [0, 0.3, 1], "hand.r": {"lama": [0, 0.35, 0.95]},
			"upperarm.l": [0.4, -0.45, 0.1], "lowerarm.l": [0.2, -0.5, 0.0],
			"upperleg.r": [-0.05, -0.78, 0.6], "lowerleg.r": [0, -1, 0.03], "upperleg.l": [0.05, -0.85, -0.5], "lowerleg.l": [0, -0.85, -0.5]}},
		{"t": 0.44, "bacino": [0, -0.13, 0.06], "ossa": {
			"spine": [0, 1, 0.45], "chest": [0, 1, 0.35], "head": [0, 1, 0.3],
			"upperarm.r": [-0.15, -0.2, 1], "lowerarm.r": [0, -0.35, 1], "hand.r": {"lama": [0, -0.55, 0.85]},
			"upperarm.l": [0.4, -0.5, -0.5], "lowerarm.l": [0.2, -0.6, -0.4],
			"upperleg.r": [-0.05, -0.75, 0.65], "lowerleg.r": [0, -1, 0.05], "upperleg.l": [0.05, -0.8, -0.55], "lowerleg.l": [0, -0.8, -0.55]}},
		{"t": 0.55, "bacino": [0, -0.12, 0.05], "ossa": {
			"spine": [0, 1, 0.4], "chest": [0, 1, 0.3], "head": [0, 1, 0.25],
			"upperarm.r": [-0.15, -0.4, 0.9], "lowerarm.r": [0, -0.5, 0.9], "hand.r": {"lama": [0, -0.6, 0.8]},
			"upperarm.l": [0.4, -0.6, -0.4], "lowerarm.l": [0.2, -0.7, -0.3],
			"upperleg.r": [-0.05, -0.75, 0.65], "lowerleg.r": [0, -1, 0.05], "upperleg.l": [0.05, -0.8, -0.55], "lowerleg.l": [0, -0.8, -0.55]}},
		{"t": 0.71, "bacino": [0, -0.05, 0.02], "ossa": {
			"spine": [0, 1, 0.15], "chest": [0, 1, 0.1], "head": [0, 1, 0.08],
			"upperarm.r": [-0.3, -0.6, 0.7], "lowerarm.r": [-0.1, 0.1, 1], "hand.r": {"lama": [0, 0.4, 0.9]},
			"upperarm.l": [0.3, -0.9, 0.2], "lowerarm.l": [0.2, -0.6, 0.6],
			"upperleg.r": [-0.05, -0.85, 0.5], "lowerleg.r": [0, -1, 0.05], "upperleg.l": [0.05, -0.9, -0.4], "lowerleg.l": [0, -1, -0.25]}},
	]},
	"Affondo": {"durata": 0.86, "mirata": true, "ciclo": false, "chiavi": [
		{"t": 0.0, "bacino": [0, -0.15, -0.06], "ossa": {
			"spine": [0, 1, -0.2], "chest": [0, 1, -0.2], "head": [0, 1, 0.15],
			"upperarm.r": [-0.35, 0.45, -0.82], "lowerarm.r": [-0.1, 0.55, 0.83], "hand.r": {"lama": [0, -0.2, 0.98]},
			"upperarm.l": [0.35, -0.6, 0.7], "lowerarm.l": [0.15, -0.2, 0.95],
			"upperleg.r": [-0.05, -0.8, 0.55], "lowerleg.r": [0, -1, -0.1], "upperleg.l": [0.05, -0.85, -0.5], "lowerleg.l": [0, -1, -0.3]}},
		{"t": 0.08, "bacino": [0, -0.25, 0.05], "ossa": {
			"spine": [0, 0.9, 0.42], "chest": [0, 0.9, 0.4], "head": [0, 1, 0.3],
			"upperarm.r": [-0.15, -0.2, 1], "lowerarm.r": [0, -0.08, 1], "hand.r": {"lama": [0, -0.08, 1]},
			"upperarm.l": [0.3, 0.0, -0.95], "lowerarm.l": [0.1, -0.3, -0.95],
			"upperleg.r": [-0.05, -0.55, 0.85], "lowerleg.r": [0, -1, -0.1], "upperleg.l": [0.05, -0.65, -0.75], "lowerleg.l": [0, -0.6, -0.8]}},
		{"t": 0.18, "bacino": [0, -0.32, 0.12], "ossa": {
			"spine": [0, 0.8, 0.6], "chest": [0, 0.75, 0.65], "head": [0, 0.95, 0.4],
			"upperarm.r": [-0.05, 0.05, 1], "lowerarm.r": [0, 0.03, 1], "hand.r": {"lama": [0, 0.02, 1]},
			"upperarm.l": [0.3, -0.35, -0.9], "lowerarm.l": [0.1, -0.5, -0.8],
			"upperleg.r": [-0.05, -0.45, 0.9], "lowerleg.r": [0, -1, -0.1], "upperleg.l": [0.05, -0.6, -0.8], "lowerleg.l": [0, -0.6, -0.8]}},
		{"t": 0.5, "bacino": [0, -0.28, 0.1], "ossa": {
			"spine": [0, 0.85, 0.52], "chest": [0, 0.8, 0.55], "head": [0, 0.95, 0.35],
			"upperarm.r": [-0.05, 0.0, 1], "lowerarm.r": [0, 0.0, 1], "hand.r": {"lama": [0, -0.03, 1]},
			"upperarm.l": [0.3, -0.45, -0.85], "lowerarm.l": [0.1, -0.6, -0.75],
			"upperleg.r": [-0.05, -0.5, 0.86], "lowerleg.r": [0, -1, -0.05], "upperleg.l": [0.05, -0.62, -0.78], "lowerleg.l": [0, -0.62, -0.78]}},
		{"t": 0.86, "bacino": [0, -0.06, 0.03], "ossa": {
			"spine": [0, 1, 0.15], "chest": [0, 1, 0.1], "head": [0, 1, 0.08],
			"upperarm.r": [-0.3, -0.6, 0.7], "lowerarm.r": [-0.1, 0.1, 1], "hand.r": {"lama": [0, 0.4, 0.9]},
			"upperarm.l": [0.3, -0.9, 0.2], "lowerarm.l": [0.2, -0.6, 0.6],
			"upperleg.r": [-0.05, -0.9, 0.4], "lowerleg.r": [0, -1, 0.05], "upperleg.l": [0.05, -0.95, -0.3], "lowerleg.l": [0, -1, -0.2]}},
	]},
	# Riga 51 (revisione): tendere l'arco. Le clip pronte di Mesh2Motion tengono il braccio destro teso all'indietro, a T:
	# il tiro non si leggeva. Braccio sinistro teso verso il bersaglio (l'arco in verticale), gomito destro alto e mano alla
	# guancia; al 50% la corda è tesa (lì la posa si ferma mentre si carica), poi la mano scatta indietro: la freccia parte.
	"Tendi_Arco": {"durata": 0.5, "mirata": true, "ciclo": false, "chiavi": [
		{"t": 0.0, "ossa": {
			"spine": [0, 1, 0.05], "chest": [0, 1, 0.05], "head": [0, 1, 0.1],
			"upperarm.l": [0.15, -0.55, 0.82], "lowerarm.l": [0.05, -0.3, 0.95], "hand.l": {"lama": [-1, 0, 0]},
			"upperarm.r": [-0.2, -0.5, 0.84], "lowerarm.r": [0.25, -0.2, 0.95],
			"upperleg.r": [-0.08, -1, 0.12], "lowerleg.r": [0, -1, 0], "upperleg.l": [0.08, -1, -0.12], "lowerleg.l": [0, -1, -0.05]}},
		{"t": 0.12, "ossa": {
			"spine": [0, 1, 0.02], "chest": [0, 1, 0.02], "head": [0, 1, 0.12],
			"upperarm.l": [0.1, 0.05, 1], "lowerarm.l": [0.02, 0.05, 1], "hand.l": {"lama": [-1, 0, 0]},
			"upperarm.r": [-0.35, 0.05, 0.94], "lowerarm.r": [0.5, 0.0, 0.86],
			"upperleg.r": [-0.08, -1, 0.12], "lowerleg.r": [0, -1, 0], "upperleg.l": [0.08, -1, -0.12], "lowerleg.l": [0, -1, -0.05]}},
		{"t": 0.25, "ossa": {
			"spine": [0, 1, -0.03], "chest": [0, 1, -0.05], "head": [0, 1, 0.12],
			"upperarm.l": [0.08, 0.1, 1], "lowerarm.l": [0.0, 0.1, 1], "hand.l": {"lama": [-1, 0, 0]},
			"upperarm.r": [-0.85, 0.15, -0.5], "lowerarm.r": [0.83, 0.05, 0.55],
			"upperleg.r": [-0.08, -1, 0.12], "lowerleg.r": [0, -1, 0], "upperleg.l": [0.08, -1, -0.12], "lowerleg.l": [0, -1, -0.05]}},
		{"t": 0.36, "ossa": {
			"spine": [0, 1, -0.03], "chest": [0, 1, -0.05], "head": [0, 1, 0.12],
			"upperarm.l": [0.08, 0.1, 1], "lowerarm.l": [0.0, 0.1, 1], "hand.l": {"lama": [-1, 0, 0]},
			"upperarm.r": [-0.85, 0.15, -0.5], "lowerarm.r": [0.83, 0.05, 0.55],
			"upperleg.r": [-0.08, -1, 0.12], "lowerleg.r": [0, -1, 0], "upperleg.l": [0.08, -1, -0.12], "lowerleg.l": [0, -1, -0.05]}},
		{"t": 0.42, "ossa": {
			"spine": [0, 1, -0.05], "chest": [0, 1, -0.08], "head": [0, 1, 0.1],
			"upperarm.l": [0.08, 0.12, 1], "lowerarm.l": [0.0, 0.15, 1], "hand.l": {"lama": [-1, 0, 0]},
			"upperarm.r": [-0.85, 0.2, -0.5], "lowerarm.r": [-0.3, 0.2, -0.93],
			"upperleg.r": [-0.08, -1, 0.12], "lowerleg.r": [0, -1, 0], "upperleg.l": [0.08, -1, -0.12], "lowerleg.l": [0, -1, -0.05]}},
		{"t": 0.5, "ossa": {
			"spine": [0, 1, 0.0], "chest": [0, 1, 0.0], "head": [0, 1, 0.1],
			"upperarm.l": [0.12, -0.2, 0.97], "lowerarm.l": [0.03, -0.1, 1], "hand.l": {"lama": [-1, 0, 0]},
			"upperarm.r": [-0.4, -0.6, -0.68], "lowerarm.r": [-0.2, -0.7, -0.68],
			"upperleg.r": [-0.08, -1, 0.12], "lowerleg.r": [0, -1, 0], "upperleg.l": [0.08, -1, -0.12], "lowerleg.l": [0, -1, -0.05]}},
	]},
	"Scatto_Basso": {"durata": 0.4, "mirata": true, "ciclo": false, "chiavi": [
		{"t": 0.0, "bacino": [0, -0.3, 0], "ossa": {
			"spine": [0, 0.65, 0.75], "chest": [0, 0.55, 0.85], "head": [0, 0.8, 0.6],
			"upperarm.r": [-0.35, -0.6, -0.7], "lowerarm.r": [-0.1, -0.2, -1], "hand.r": {"lama": [0, 0.35, -0.95]},
			"upperarm.l": [0.2, -0.6, 0.8], "lowerarm.l": [0.1, -0.3, 0.9],
			"upperleg.r": [-0.05, -0.55, 0.85], "lowerleg.r": [0, -1, -0.3], "upperleg.l": [0.05, -0.6, -0.8], "lowerleg.l": [0, -0.5, -0.85]}},
		{"t": 0.13, "bacino": [0, -0.42, 0], "ossa": {
			"spine": [0, 0.45, 0.9], "chest": [0, 0.35, 0.95], "head": [0, 0.6, 0.8],
			"upperarm.r": [-0.35, -0.45, -0.8], "lowerarm.r": [-0.1, -0.1, -1], "hand.r": {"lama": [0, 0.3, -0.95]},
			"upperarm.l": [0.2, -0.45, 0.9], "lowerarm.l": [0.1, -0.2, 1],
			"upperleg.r": [-0.05, -0.75, -0.6], "lowerleg.r": [0, -0.4, -0.9], "upperleg.l": [0.05, -0.3, 0.95], "lowerleg.l": [0, -1, -0.1]}},
		{"t": 0.27, "bacino": [0, -0.42, 0], "ossa": {
			"spine": [0, 0.45, 0.9], "chest": [0, 0.35, 0.95], "head": [0, 0.6, 0.8],
			"upperarm.r": [-0.35, -0.45, -0.8], "lowerarm.r": [-0.1, -0.1, -1], "hand.r": {"lama": [0, 0.3, -0.95]},
			"upperarm.l": [0.2, -0.45, 0.9], "lowerarm.l": [0.1, -0.2, 1],
			"upperleg.r": [-0.05, -0.3, 0.95], "lowerleg.r": [0, -1, -0.1], "upperleg.l": [0.05, -0.75, -0.6], "lowerleg.l": [0, -0.4, -0.9]}},
		{"t": 0.4, "bacino": [0, -0.25, 0], "ossa": {
			"spine": [0, 0.75, 0.6], "chest": [0, 0.7, 0.65], "head": [0, 0.9, 0.45],
			"upperarm.r": [-0.35, -0.7, -0.5], "lowerarm.r": [-0.1, -0.3, -0.95], "hand.r": {"lama": [0, 0.5, -0.85]},
			"upperarm.l": [0.25, -0.7, 0.6], "lowerarm.l": [0.1, -0.4, 0.9],
			"upperleg.r": [-0.05, -0.7, 0.7], "lowerleg.r": [0, -1, -0.2], "upperleg.l": [0.05, -0.75, -0.6], "lowerleg.l": [0, -0.7, -0.7]}},
	]},
	"Balzo_Lungo": {"durata": 0.33, "mirata": true, "ciclo": false, "chiavi": [
		{"t": 0.0, "bacino": [0, -0.18, 0], "ossa": {
			"spine": [0, 1, 0.12], "chest": [0, 1, 0.08], "head": [0, 1, 0.1],
			"upperarm.r": [-0.3, -0.3, 0.9], "lowerarm.r": [-0.05, 0.3, 0.95], "hand.r": {"lama": [0, 0.6, 0.8]},
			"upperarm.l": [0.35, -0.7, 0.4], "lowerarm.l": [0.15, -0.4, 0.9],
			"upperleg.r": [-0.05, -0.7, 0.7], "lowerleg.r": [0, -1, -0.3], "upperleg.l": [0.05, -0.75, 0.4], "lowerleg.l": [0, -1, -0.45]}},
		{"t": 0.1, "bacino": [0, -0.04, 0], "ossa": {
			"spine": [0, 1, -0.22], "chest": [0, 1, -0.2], "head": [0, 1, 0.05],
			"upperarm.r": [-0.3, -0.1, 0.95], "lowerarm.r": [-0.05, 0.4, 0.9], "hand.r": {"lama": [0, 0.65, 0.75]},
			"upperarm.l": [0.4, -0.3, -0.7], "lowerarm.l": [0.2, -0.4, -0.6],
			"upperleg.r": [-0.05, -0.15, 1], "lowerleg.r": [0, -1, -0.25], "upperleg.l": [0.05, -0.35, 0.95], "lowerleg.l": [0, -1, -0.35]}},
		{"t": 0.22, "bacino": [0, 0, 0], "ossa": {
			"spine": [0, 1, -0.18], "chest": [0, 1, -0.16], "head": [0, 1, 0.05],
			"upperarm.r": [-0.3, -0.1, 0.95], "lowerarm.r": [-0.05, 0.4, 0.9], "hand.r": {"lama": [0, 0.65, 0.75]},
			"upperarm.l": [0.4, -0.4, -0.6], "lowerarm.l": [0.2, -0.5, -0.5],
			"upperleg.r": [-0.05, -0.3, 0.95], "lowerleg.r": [0, -1, -0.1], "upperleg.l": [0.05, -0.55, 0.8], "lowerleg.l": [0, -1, -0.2]}},
		{"t": 0.33, "bacino": [0, -0.2, 0], "ossa": {
			"spine": [0, 1, 0.1], "chest": [0, 1, 0.06], "head": [0, 1, 0.1],
			"upperarm.r": [-0.3, -0.3, 0.9], "lowerarm.r": [-0.05, 0.3, 0.95], "hand.r": {"lama": [0, 0.6, 0.8]},
			"upperarm.l": [0.35, -0.7, 0.3], "lowerarm.l": [0.15, -0.5, 0.8],
			"upperleg.r": [-0.05, -0.65, 0.75], "lowerleg.r": [0, -1, -0.3], "upperleg.l": [0.05, -0.75, 0.45], "lowerleg.l": [0, -1, -0.4]}},
	]},
	# Nemici (0.1.61, Sepolto): guardia con la lama alzata davanti al busto e balzo all'indietro con spinta e atterraggio.
	"Guardia": {"durata": 0.4, "mirata": true, "ciclo": false, "chiavi": [
		{"t": 0.0, "bacino": [0, -0.04, 0], "ossa": {
			"spine": [0, 1, 0.1], "chest": [0, 1, 0.05], "head": [0, 1, 0.05],
			"upperarm.r": [-0.3, -0.6, 0.7], "lowerarm.r": [-0.1, 0.2, 1], "hand.r": {"lama": [0, 0.5, 0.85]},
			"upperarm.l": [0.3, -0.9, 0.2], "lowerarm.l": [0.2, -0.6, 0.6],
			"upperleg.r": [-0.05, -1, 0.25], "lowerleg.r": [0, -1, 0.05], "upperleg.l": [0.05, -1, -0.2], "lowerleg.l": [0, -1, -0.15]}},
		{"t": 0.12, "bacino": [0, -0.14, -0.07], "ossa": {
			"spine": [0, 1, -0.2], "chest": [0, 1, -0.18], "head": [0, 1, 0.08],
			"upperarm.r": [-0.3, -0.6, 0.75], "lowerarm.r": [-0.15, 0.6, 0.78], "hand.r": {"lama": [0, 1, 0.1]},
			"upperarm.l": [0.2, -0.85, 0.3], "lowerarm.l": [-0.35, 0.55, 0.6],
			"upperleg.r": [-0.05, -0.8, 0.6], "lowerleg.r": [0, -1, -0.05], "upperleg.l": [0.05, -0.85, -0.5], "lowerleg.l": [0, -1, -0.3]}},
		{"t": 0.4, "bacino": [0, -0.13, -0.04], "ossa": {
			"spine": [0, 1, -0.12], "chest": [0, 1, -0.1], "head": [0, 1, 0.1],
			"upperarm.r": [-0.3, -0.6, 0.75], "lowerarm.r": [-0.15, 0.6, 0.78], "hand.r": {"lama": [0, 1, 0.12]},
			"upperarm.l": [0.2, -0.85, 0.3], "lowerarm.l": [-0.35, 0.55, 0.6],
			"upperleg.r": [-0.05, -0.8, 0.6], "lowerleg.r": [0, -1, -0.05], "upperleg.l": [0.05, -0.85, -0.5], "lowerleg.l": [0, -1, -0.3]}},
	]},
	"Balzo_Indietro": {"durata": 0.6, "ciclo": false, "chiavi": [
		{"t": 0.0, "corpo": ["Dodge_Backward", 0.0], "anche": ["Jump_Start", 0.25], "braccio_l": ["Dodge_Backward", 0.0],
			"braccio_r": ["Dodge_Backward", 0.0], "gamba_l": ["Jump_Start", 0.25], "gamba_r": ["Jump_Start", 0.25]},
		{"t": 0.25, "corpo": ["Dodge_Backward", 0.15], "anche": ["Idle", 0.0], "braccio_l": ["Dodge_Backward", 0.15],
			"braccio_r": ["Dodge_Backward", 0.15], "gamba_l": ["Jump_Full_Short", 0.45], "gamba_r": ["Jump_Full_Short", 0.45]},
		{"t": 0.45, "corpo": ["Dodge_Backward", 0.2], "anche": ["Idle", 0.0], "braccio_l": ["Dodge_Backward", 0.2],
			"braccio_r": ["Dodge_Backward", 0.2], "gamba_l": ["Jump_Full_Short", 0.7], "gamba_r": ["Jump_Full_Short", 0.7]},
		{"t": 0.6, "corpo": ["Blocking", 0.0], "anche": ["Jump_Land", 0.1], "braccio_l": ["Dodge_Backward", 0.25],
			"braccio_r": ["Dodge_Backward", 0.25], "gamba_l": ["Jump_Land", 0.1], "gamba_r": ["Jump_Land", 0.1]},
	]},
	# Balestriere (0.1.63, riga 10d): salto indietro tirando (in volo, balestra puntata, rinculo), getta chiodi (si china e
	# li sparge con la mano libera, balestra tenuta), mira (accucciato, balestra puntata e ferma: diversa dal tiro in piedi).
	"Salto_Tiro": {"durata": 0.6, "ciclo": false, "chiavi": [
		{"t": 0.0, "corpo": ["2H_Ranged_Aiming", 0.3], "anche": ["Jump_Idle", 0.2], "braccio_l": ["2H_Ranged_Aiming", 0.3], "braccio_r": ["2H_Ranged_Aiming", 0.3], "gamba_l": ["Jump_Idle", 0.2], "gamba_r": ["Jump_Idle", 0.2]},
		{"t": 0.2, "corpo": ["2H_Ranged_Aiming", 0.3], "anche": ["Jump_Idle", 0.2], "braccio_l": ["2H_Ranged_Aiming", 0.3], "braccio_r": ["2H_Ranged_Aiming", 0.3], "gamba_l": ["Jump_Idle", 0.2], "gamba_r": ["Jump_Idle", 0.2]},
		{"t": 0.28, "corpo": ["2H_Ranged_Shoot", 0.15], "anche": ["Jump_Idle", 0.2], "braccio_l": ["2H_Ranged_Shoot", 0.15], "braccio_r": ["2H_Ranged_Shoot", 0.15], "gamba_l": ["Jump_Idle", 0.2], "gamba_r": ["Jump_Idle", 0.2]},
		{"t": 0.6, "corpo": ["2H_Ranged_Aiming", 0.3], "anche": ["Jump_Idle", 0.2], "braccio_l": ["2H_Ranged_Aiming", 0.3], "braccio_r": ["2H_Ranged_Aiming", 0.3], "gamba_l": ["Jump_Idle", 0.2], "gamba_r": ["Jump_Idle", 0.2]},
	]},
	"Getta": {"durata": 0.8, "ciclo": false, "chiavi": [
		{"t": 0.0, "corpo": ["2H_Ranged_Aiming", 0.3], "anche": ["2H_Ranged_Aiming", 0.3], "braccio_l": ["2H_Ranged_Aiming", 0.3], "braccio_r": ["2H_Ranged_Aiming", 0.3], "gamba_l": ["2H_Ranged_Aiming", 0.3], "gamba_r": ["2H_Ranged_Aiming", 0.3]},
		{"t": 0.3, "corpo": ["PickUp", 0.35], "anche": ["PickUp", 0.35], "braccio_l": ["PickUp", 0.35], "braccio_r": ["2H_Ranged_Aiming", 0.3], "gamba_l": ["PickUp", 0.35], "gamba_r": ["PickUp", 0.35]},
		{"t": 0.45, "corpo": ["PickUp", 0.55], "anche": ["PickUp", 0.55], "braccio_l": ["PickUp", 0.55], "braccio_r": ["2H_Ranged_Aiming", 0.3], "gamba_l": ["PickUp", 0.55], "gamba_r": ["PickUp", 0.55]},
		{"t": 0.8, "corpo": ["2H_Ranged_Aiming", 0.3], "anche": ["2H_Ranged_Aiming", 0.3], "braccio_l": ["2H_Ranged_Aiming", 0.3], "braccio_r": ["2H_Ranged_Aiming", 0.3], "gamba_l": ["2H_Ranged_Aiming", 0.3], "gamba_r": ["2H_Ranged_Aiming", 0.3]},
	]},
	# Riga 51 (revisione): con il braccio che pende l'arco in pugno resta per forza di traverso. Da fermo e correndo
	# l'avambraccio sinistro sta in avanti (quello della parata di "Blocking") e l'arco in verticale davanti al corpo.
	"Arco_Pronto": {"durata": 1.067, "ciclo": true, "chiavi": [
		{"t": 0, "corpo": ["Idle", 0], "anche": ["Idle", 0], "braccio_l": ["Blocking", 0.5], "braccio_r": ["Idle", 0], "gamba_l": ["Idle", 0], "gamba_r": ["Idle", 0]},
		{"t": 0.53, "corpo": ["Idle", 0.53], "anche": ["Idle", 0.53], "braccio_l": ["Blocking", 0.5], "braccio_r": ["Idle", 0.53], "gamba_l": ["Idle", 0.53], "gamba_r": ["Idle", 0.53]},
		{"t": 1.067, "corpo": ["Idle", 1.067], "anche": ["Idle", 1.067], "braccio_l": ["Blocking", 0.5], "braccio_r": ["Idle", 1.067], "gamba_l": ["Idle", 1.067], "gamba_r": ["Idle", 1.067]},
	]},
	"Corsa_Arco": {"durata": 0.8, "ciclo": true, "chiavi": [
		{"t": 0, "corpo": ["Running_A", 0], "anche": ["Running_A", 0], "braccio_l": ["Blocking", 0.5], "braccio_r": ["Running_A", 0], "gamba_l": ["Running_A", 0], "gamba_r": ["Running_A", 0]},
		{"t": 0.1, "corpo": ["Running_A", 0.1], "anche": ["Running_A", 0.1], "braccio_l": ["Blocking", 0.5], "braccio_r": ["Running_A", 0.1], "gamba_l": ["Running_A", 0.1], "gamba_r": ["Running_A", 0.1]},
		{"t": 0.2, "corpo": ["Running_A", 0.2], "anche": ["Running_A", 0.2], "braccio_l": ["Blocking", 0.5], "braccio_r": ["Running_A", 0.2], "gamba_l": ["Running_A", 0.2], "gamba_r": ["Running_A", 0.2]},
		{"t": 0.3, "corpo": ["Running_A", 0.3], "anche": ["Running_A", 0.3], "braccio_l": ["Blocking", 0.5], "braccio_r": ["Running_A", 0.3], "gamba_l": ["Running_A", 0.3], "gamba_r": ["Running_A", 0.3]},
		{"t": 0.4, "corpo": ["Running_A", 0.4], "anche": ["Running_A", 0.4], "braccio_l": ["Blocking", 0.5], "braccio_r": ["Running_A", 0.4], "gamba_l": ["Running_A", 0.4], "gamba_r": ["Running_A", 0.4]},
		{"t": 0.5, "corpo": ["Running_A", 0.5], "anche": ["Running_A", 0.5], "braccio_l": ["Blocking", 0.5], "braccio_r": ["Running_A", 0.5], "gamba_l": ["Running_A", 0.5], "gamba_r": ["Running_A", 0.5]},
		{"t": 0.6, "corpo": ["Running_A", 0.6], "anche": ["Running_A", 0.6], "braccio_l": ["Blocking", 0.5], "braccio_r": ["Running_A", 0.6], "gamba_l": ["Running_A", 0.6], "gamba_r": ["Running_A", 0.6]},
		{"t": 0.7, "corpo": ["Running_A", 0.7], "anche": ["Running_A", 0.7], "braccio_l": ["Blocking", 0.5], "braccio_r": ["Running_A", 0.7], "gamba_l": ["Running_A", 0.7], "gamba_r": ["Running_A", 0.7]},
		{"t": 0.8, "corpo": ["Running_A", 0.8], "anche": ["Running_A", 0.8], "braccio_l": ["Blocking", 0.5], "braccio_r": ["Running_A", 0.8], "gamba_l": ["Running_A", 0.8], "gamba_r": ["Running_A", 0.8]},
	]},
	"Mira_Bassa": {"durata": 1.3, "ciclo": false, "chiavi": [
		{"t": 0.0, "corpo": ["2H_Ranged_Aiming", 0.3], "anche": ["2H_Ranged_Aiming", 0.3], "braccio_l": ["2H_Ranged_Aiming", 0.3], "braccio_r": ["2H_Ranged_Aiming", 0.3], "gamba_l": ["2H_Ranged_Aiming", 0.3], "gamba_r": ["2H_Ranged_Aiming", 0.3]},
		{"t": 0.25, "corpo": ["2H_Ranged_Aiming", 0.3], "anche": ["PickUp", 0.55], "braccio_l": ["2H_Ranged_Aiming", 0.3], "braccio_r": ["2H_Ranged_Aiming", 0.3], "gamba_l": ["PickUp", 0.55], "gamba_r": ["PickUp", 0.55]},
		{"t": 1.0, "corpo": ["2H_Ranged_Aiming", 0.3], "anche": ["PickUp", 0.55], "braccio_l": ["2H_Ranged_Aiming", 0.3], "braccio_r": ["2H_Ranged_Aiming", 0.3], "gamba_l": ["PickUp", 0.55], "gamba_r": ["PickUp", 0.55]},
		{"t": 1.08, "corpo": ["2H_Ranged_Shoot", 0.15], "anche": ["PickUp", 0.55], "braccio_l": ["2H_Ranged_Shoot", 0.15], "braccio_r": ["2H_Ranged_Shoot", 0.15], "gamba_l": ["PickUp", 0.55], "gamba_r": ["PickUp", 0.55]},
		{"t": 1.3, "corpo": ["2H_Ranged_Aiming", 0.3], "anche": ["PickUp", 0.55], "braccio_l": ["2H_Ranged_Aiming", 0.3], "braccio_r": ["2H_Ranged_Aiming", 0.3], "gamba_l": ["PickUp", 0.55], "gamba_r": ["PickUp", 0.55]},
	]},
	"Issata": {"durata": 1.0, "ciclo": false, "chiavi": [
		{"t": 0.0, "corpo": ["Jump_Idle", 0.0], "anche": ["Idle", 0.0], "braccio_l": ["Cheer", 0.83], "braccio_r": ["Cheer", 0.83],
			"gamba_l": ["Jump_Idle", 0.0], "gamba_r": ["Jump_Idle", 0.0]},
		{"t": 0.3, "corpo": ["PickUp", 0.25], "anche": ["Idle", 0.0], "braccio_l": ["Block", 0.46], "braccio_r": ["Block", 0.46],
			"gamba_l": ["Running_A", 0.3], "gamba_r": ["Jump_Idle", 0.53]},
		{"t": 0.62, "corpo": ["PickUp", 0.56], "anche": ["Idle", 0.0], "braccio_l": ["PickUp", 0.56], "braccio_r": ["PickUp", 0.56],
			"gamba_l": ["Lie_StandUp", 1.5], "gamba_r": ["Lie_StandUp", 1.5]},
		{"t": 1.0, "corpo": ["Idle", 0.0], "anche": ["Idle", 0.0], "braccio_l": ["Idle", 0.0], "braccio_r": ["Idle", 0.0],
			"gamba_l": ["Idle", 0.0], "gamba_r": ["Idle", 0.0]},
	]},
}
const GRUPPI_OSSA := {
	"anche": ["hips"],
	"corpo": ["spine", "chest", "head"],
	"braccio_l": ["upperarm.l", "lowerarm.l", "wrist.l", "hand.l"],
	"braccio_r": ["upperarm.r", "lowerarm.r", "wrist.r", "hand.r"],
	"gamba_l": ["upperleg.l", "lowerleg.l", "foot.l", "toes.l"],
	"gamba_r": ["upperleg.r", "lowerleg.r", "foot.r", "toes.r"],
}


func _initialize() -> void:
	_avvia.call_deferred()


func _avvia() -> void:
	await process_frame
	var figura: Variant = JSON.parse_string(FileAccess.get_file_as_string(FIGURA))
	if typeof(figura) != TYPE_DICTIONARY:
		printerr("Manca ", FIGURA)
		quit(1)
		return
	var clip_usate := {}
	for a: Dictionary in figura.get("animazioni", []) + figura.get("prove", []):
		clip_usate[a["clip"]] = true
	for gruppo: Dictionary in (figura.get("mosse", {}) as Dictionary).values():
		for cambio: Dictionary in (gruppo.get("animazioni", {}) as Dictionary).values():
			if cambio.has("clip"):
				clip_usate[cambio["clip"]] = true
	# Anche le clip dei nemici fatti col manichino (voci con "scena" in render_sprite.json, 0.1.39).
	var fogli: Variant = JSON.parse_string(FileAccess.get_file_as_string(FOGLI))
	if typeof(fogli) == TYPE_DICTIONARY:
		for voce: Dictionary in fogli.get("voci", []):
			if voce.get("scena", "") == USCITA:
				for a: Dictionary in voce.get("animazioni", []):
					clip_usate[a["clip"]] = true

	# Clip in più solo per confrontarle (riga 11b, ripasso delle animazioni): -- --anche=M2M_Climb Wall,M2M_Roll
	# Dopo il confronto si rifà il manichino senza: nel gioco restano solo le clip usate.
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--anche="):
			for c: String in arg.trim_prefix("--anche=").split(","):
				clip_usate[c] = true

	var base := _carica(SCHELETRO_BASE)
	var scheletro_base: Skeleton3D = base.find_children("*", "Skeleton3D", true, false)[0]

	var radice := Node3D.new()
	radice.name = "Manichino"
	var rig := Node3D.new()
	rig.name = "Rig"
	radice.add_child(rig)
	var scheletro := Skeleton3D.new()
	scheletro.name = "Skeleton3D"
	rig.add_child(scheletro)
	for i in scheletro_base.get_bone_count():
		scheletro.add_bone(scheletro_base.get_bone_name(i))
	for i in scheletro_base.get_bone_count():
		scheletro.set_bone_parent(i, scheletro_base.get_bone_parent(i))
		scheletro.set_bone_rest(i, scheletro_base.get_bone_rest(i))
		scheletro.set_bone_pose_position(i, scheletro_base.get_bone_rest(i).origin)
		scheletro.set_bone_pose_rotation(i, scheletro_base.get_bone_rest(i).basis.get_rotation_quaternion())
		scheletro.set_bone_pose_scale(i, scheletro_base.get_bone_rest(i).basis.get_scale())
	base.free()

	var parti: Array = []
	var cache_tex := {}
	# Vestiti, corpo e capelli.
	for percorso: String in VESTITI:
		var info: Array = VESTITI[percorso]
		var scena := _carica(percorso)
		for mi: MeshInstance3D in scena.find_children("*", "MeshInstance3D", true, false):
			var chiave := String(mi.name)
			if not (info[1] as Dictionary).has(chiave) and mi.mesh != null:
				chiave = String(mi.mesh.resource_name)
			if not (info[1] as Dictionary).has(chiave):
				continue
			var nome := "%s__%s" % [info[0], info[1][chiave]]
			var mesh := _ricolora(mi.mesh, cache_tex)
			if SOLO_TESTA.has(nome):
				# Il corpo intero serve ai nemici senza vestiti sopra (il ghoul, 0.1.39).
				var intero := MeshInstance3D.new()
				intero.name = nome.get_slice("__", 0) + "__" + CORPO_INTERO
				intero.mesh = mesh
				intero.skin = mi.skin
				intero.visible = false
				scheletro.add_child(intero)
				intero.skeleton = NodePath("..")
				parti.append(String(intero.name))
				mesh = _solo_ossa(mesh, mi.skin, scheletro, OSSA_TESTA)
			var copia := MeshInstance3D.new()
			copia.name = nome
			copia.mesh = mesh
			copia.skin = mi.skin
			copia.visible = false
			scheletro.add_child(copia)
			copia.skeleton = NodePath("..")
			parti.append(nome)
		scena.free()

	# Pezzi rigidi KayKit: stessa direzione nel mondo a riposo, rimpiccioliti attorno al punto d'attacco.
	var kk := _carica(ANIMAZIONI_KK)
	var sk_kk: Skeleton3D = kk.find_children("*", "Skeleton3D", true, false)[0]
	var attacchi := {}
	for percorso: String in RIGIDI_KK:
		var scena := _carica(percorso)
		var sk: Skeleton3D = scena.find_children("*", "Skeleton3D", true, false)[0]
		for mi: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
			var genitore := mi.get_parent()
			if not genitore is BoneAttachment3D:
				continue
			var osso := (genitore as BoneAttachment3D).bone_name
			if not ATTACCHI.has(osso):
				continue
			var nome := "%s__%s" % [RIGIDI_KK[percorso][0], mi.name]
			var mondo_kk := sk.get_bone_global_rest(sk.find_bone(osso)) * mi.transform
			_attacca_rigido(scheletro, attacchi, nome, _ricolora(mi.mesh, cache_tex, _cupa(RIGIDI_KK[percorso][1], cache_tex)),
					osso, mondo_kk, sk_kk)
			parti.append(nome)
		scena.free()
	for percorso: String in ARMI_SFUSE:
		var info: Array = ARMI_SFUSE[percorso]
		var slot: String = info[2] if info.size() > 2 else "handslot.r"
		var scena := _carica(percorso.get_slice("#", 0))
		var trovati := scena.find_children("*", "MeshInstance3D", true, false)
		if not trovati.is_empty():
			var mi := trovati[0] as MeshInstance3D
			var nome := "%s__%s" % [info[0], info[1]]
			var mondo_kk := sk_kk.get_bone_global_rest(sk_kk.find_bone(slot)) * mi.transform
			_attacca_rigido(scheletro, attacchi, nome, _ricolora(mi.mesh, cache_tex), slot, mondo_kk, sk_kk)
			parti.append(nome)
		scena.free()

	# Armi, scudi ed elmi nuovi al posto dei KayKit (stesso nome, stesso posto).
	for nome: String in SOSTITUZIONI:
		var vecchio := scheletro.find_child(nome, true, false) as MeshInstance3D
		if vecchio == null:
			printerr("Pezzo da sostituire mancante: ", nome)
			continue
		var regola: Array = SOSTITUZIONI[nome]
		var nuovo := _unisci(_carica(ARMI_NUOVE + String(regola[0]) + ".glb"))
		vecchio.transform = _posa_sostituto(vecchio.transform, vecchio.mesh.get_aabb(), nuovo, String(regola[1]), regola[2])
		vecchio.mesh = _ricolora(nuovo, cache_tex)
		vecchio.set_meta("fonte", String(regola[0]))   # per la prova: pezzo rifatto nello stile nuovo
		if regola[1] == "arma":
			vecchio.set_meta("punta", asse_punta(String(regola[2]["punta"])))   # la prova controlla il verso in mano
		if regola[2].has("colore"):
			# Modelli senza texture: una texture piccola del colore scelto (la leggono figura_viva e render_sprite).
			# "colore" = un colore per tutto, oppure {nome del materiale: colore} (elmo con le corna: metallo e corno).
			var colori: Variant = regola[2]["colore"]
			for sup in vecchio.mesh.get_surface_count():
				var m := vecchio.mesh.surface_get_material(sup) as StandardMaterial3D
				if m == null or m.albedo_texture != null:
					continue
				var orig := nuovo.surface_get_material(sup) if sup < nuovo.get_surface_count() else null
				var nome_mat := String(orig.resource_name) if orig != null else ""   # _ricolora non tiene i nomi
				var c: String = String(colori) if colori is String else String(colori.get(nome_mat, ""))
				if c == "":
					printerr("Materiale senza colore: ", nome, " ", nome_mat)
					continue
				var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
				img.fill(Color(c))
				m.albedo_texture = ImageTexture.create_from_image(img)
		if regola[2].has("anelli"):
			vecchio.mesh = _anelli(vecchio.mesh, regola[2]["anelli"])
		if regola[2].has("liscia"):
			for sup in vecchio.mesh.get_surface_count():
				var m3 := vecchio.mesh.surface_get_material(sup) as StandardMaterial3D
				if m3 == null or m3.albedo_texture == null:
					continue
				var img3 := m3.albedo_texture.get_image()
				img3.decompress()
				var lato3 := Vector2i(img3.get_width(), img3.get_height())
				img3.resize(int(regola[2]["liscia"]), int(regola[2]["liscia"]), Image.INTERPOLATE_BILINEAR)
				img3.resize(lato3.x, lato3.y, Image.INTERPOLATE_BILINEAR)
				m3.albedo_texture = ImageTexture.create_from_image(img3)
				m3.normal_enabled = false   # le normali della texture fanno le maglie anche loro
		if regola[2].has("tinta") or regola[2].has("verde_in") or regola[2].has("luce"):
			# Modelli con texture (0.1.56, revisione delle armi in mano): "tinta" moltiplica i colori (sotto 1 scurisce,
			# sopra schiarisce: grimorio troppo acceso, elmi troppo chiari, pugnali e bacchetta quasi invisibili);
			# "verde_in" porta i verdi accesi a un'altra tinta (la gemma del bastone: la palette non ha verdi accesi).
			# Texture nuova per ogni pezzo: quelle in cache sono condivise.
			for sup in vecchio.mesh.get_surface_count():
				var m2 := vecchio.mesh.surface_get_material(sup) as StandardMaterial3D
				if m2 == null or m2.albedo_texture == null:
					continue
				var img2 := m2.albedo_texture.get_image()
				img2.decompress()
				var tinta := Color(String(regola[2].get("tinta", "#ffffff")))
				if regola[2].has("luce"):
					tinta = tinta * float(regola[2]["luce"])
				var verde_in: Variant = regola[2].get("verde_in", null)
				for y in img2.get_height():
					for x in img2.get_width():
						var px := img2.get_pixel(x, y)
						if verde_in != null and px.h > 0.22 and px.h < 0.47 and px.s > 0.35:
							px = Color.from_hsv(Color(String(verde_in)).h, px.s * 0.8, px.v * 0.75, px.a)
						img2.set_pixel(x, y, Color(px.r * tinta.r, px.g * tinta.g, px.b * tinta.b, px.a).clamp())
				m2.albedo_texture = ImageTexture.create_from_image(img2)

	# Mantelli.
	for nome: String in MANTELLI:
		var m: Array = MANTELLI[nome]
		var mantello := _mantello(scheletro, String(m[0]), float(m[1]), float(m[2]))
		mantello.name = "Mantello__" + nome
		mantello.visible = false
		scheletro.add_child(mantello)
		mantello.skeleton = NodePath("..")
		parti.append(String(mantello.name))

	# Animazioni: UAL così come sono, KayKit adattate, composte adattate.
	var lettore := AnimationPlayer.new()
	lettore.name = "AnimationPlayer"
	radice.add_child(lettore)
	var libreria := AnimationLibrary.new()
	var ual := _carica(ANIMAZIONI_UAL)
	var lettore_ual: AnimationPlayer = ual.find_children("*", "AnimationPlayer", true, false)[0]
	var lettore_kk: AnimationPlayer = kk.find_children("*", "AnimationPlayer", true, false)[0]
	var dita := _pose_dita(lettore_ual.get_animation(DITA_DA))
	var m2m: Node = null
	var lettore_m2m: AnimationPlayer = null
	for clip: String in clip_usate:
		if clip.begins_with(PREFISSO_M2M) and m2m == null:
			m2m = _carica(ANIMAZIONI_M2M)
			lettore_m2m = m2m.find_children("*", "AnimationPlayer", true, false)[0]
	for clip: String in clip_usate:
		if clip.begins_with(PREFISSO_M2M):
			var fonte_m := clip.trim_prefix(PREFISSO_M2M)
			if lettore_m2m.has_animation(fonte_m):
				libreria.add_animation(clip, _solo_ossa_note(_rinomina_tracce(lettore_m2m.get_animation(fonte_m)), scheletro))
		elif clip.begins_with(PREFISSO_KK):
			var fonte := clip.trim_prefix(PREFISSO_KK)
			var a_kk: Animation = null
			if lettore_kk.has_animation(fonte):
				a_kk = lettore_kk.get_animation(fonte)
			elif COMPOSTE.has(fonte):
				var ricetta: Dictionary = COMPOSTE[fonte]
				a_kk = _componi_mirata(sk_kk, ricetta) if ricetta.get("mirata", false) else _componi(lettore_kk, sk_kk, ricetta)
			if a_kk != null:
				libreria.add_animation(clip, _adatta(a_kk, sk_kk, scheletro, dita))
		elif lettore_ual.has_animation(clip):
			libreria.add_animation(clip, _rinomina_tracce(lettore_ual.get_animation(clip)))
	# Riga 49 (issue #25): le clip a mani vuote (camminata, corsa, nuoto, attese) girano il polso come se la mano fosse
	# libera, e l'arma impugnata finiva all'indietro o in giù. Una correzione sola, per il personaggio e per tutti i nemici
	# fatti col manichino: in quelle clip la lama resta rivolta in avanti (mai indietro, mai a picco verso terra).
	for clip: String in libreria.get_animation_list():
		if _clip_a_mani_vuote(clip):
			_impugna(libreria.get_animation(clip), scheletro, "hand_r")
			if not "Shield" in clip:   # la mano dello scudo ha le sue pose: si raddrizza solo l'arma della mano sinistra
				_impugna(libreria.get_animation(clip), scheletro, "hand_l")
		if "Bow" in clip or clip in ["KK_Arco_Pronto", "KK_Corsa_Arco"]:
			_ruota_mano(libreria.get_animation(clip), "hand_l", GIRO_MANO_ARCO)
	lettore.add_animation_library("", libreria)
	if m2m != null:
		m2m.free()
	ual.free()
	kk.free()

	var mancanti: Array = []
	for clip: String in clip_usate:
		if not libreria.has_animation(clip):
			mancanti.append(clip)
	if not mancanti.is_empty():
		printerr("Animazioni mancanti: ", mancanti)

	_proprietario(radice, radice)
	var impacchettata := PackedScene.new()
	var esito := impacchettata.pack(radice)
	if esito != OK:
		printerr("Errore nel preparare la scena: ", esito)
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://modelli"))
	esito = ResourceSaver.save(impacchettata, USCITA, ResourceSaver.FLAG_COMPRESS)
	print("MANICHINO: ", parti.size(), " pezzi, ", libreria.get_animation_list().size(), " animazioni, esito ", esito)
	parti.sort()
	print("PEZZI: ", ", ".join(parti))
	radice.free()
	quit(0 if esito == OK and mancanti.is_empty() else 1)


func _carica(percorso: String) -> Node3D:
	var doc := GLTFDocument.new()
	var stato := GLTFState.new()
	if doc.append_from_file(ProjectSettings.globalize_path(percorso), stato) != OK:
		printerr("Non riesco a caricare ", percorso)
		return Node3D.new()
	return doc.generate_scene(stato) as Node3D


func _piccola(tex: Texture2D, cache: Dictionary) -> Texture2D:
	# Texture al massimo di LATO_TEXTURE pixel: a 96-192 pixel di figura non serve di più.
	if tex == null:
		return null
	if cache.has(tex):
		return cache[tex]
	var img := tex.get_image()
	if img == null:
		return tex
	img = img.duplicate()
	if img.is_compressed():
		img.decompress()
	if maxi(img.get_width(), img.get_height()) > LATO_TEXTURE:
		img.resize(LATO_TEXTURE, LATO_TEXTURE, Image.INTERPOLATE_LANCZOS)
	var nuova := ImageTexture.create_from_image(img)
	cache[tex] = nuova
	return nuova


func _cupa(nome: String, cache: Dictionary) -> Texture2D:
	# Texture KayKit nella palette cupa (strumenti/genera_arte.py): armi ed elmi come prima.
	if not cache.has(nome):
		cache[nome] = ImageTexture.create_from_image(Image.load_from_file(
				ProjectSettings.globalize_path("res://sorgenti3d/oggetti/%s.png" % nome)))
	return cache[nome]


func _ricolora(mesh: Mesh, cache: Dictionary, tex: Texture2D = null) -> Mesh:
	# Stessa forma; per ogni superficie un materiale con colore, normali e occlusione (li legge figura_viva).
	var copia := mesh.duplicate() as Mesh
	for s in copia.get_surface_count():
		var mat := StandardMaterial3D.new()
		var originale := mesh.surface_get_material(s) as BaseMaterial3D
		if tex != null:
			mat.albedo_texture = tex
		if originale != null:
			if tex == null:
				mat.albedo_texture = _piccola(originale.albedo_texture, cache)
			mat.albedo_color = originale.albedo_color
			if originale.normal_enabled and originale.normal_texture != null:
				mat.normal_enabled = true
				mat.normal_texture = _piccola(originale.normal_texture, cache)
			if originale.ao_enabled and originale.ao_texture != null:
				mat.ao_enabled = true
				mat.ao_texture = _piccola(originale.ao_texture, cache)
			elif originale.roughness_texture != null and String(originale.roughness_texture.resource_name).contains("ORM"):
				# Quaternius mette l'occlusione nel rosso della texture ORM (il glTF la dà solo come rugosità).
				mat.ao_enabled = true
				mat.ao_texture = _piccola(originale.roughness_texture, cache)
			mat.transparency = originale.transparency
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		# Niente "unshaded": il materiale è solo un contenitore di texture (gli shader li mette figura_viva),
		# e con "unshaded" normali e occlusione non verrebbero salvati.
		copia.surface_set_material(s, mat)
	return copia


func _unisci(scena: Node3D) -> ArrayMesh:
	# Tutte le mesh di un file in una sola (scudi in più pezzi), con le loro trasformazioni.
	var unita := ArrayMesh.new()
	for mi: MeshInstance3D in scena.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY
		var n: Node = mi
		while n != null and n != scena:
			if n is Node3D:
				t = (n as Node3D).transform * t
			n = n.get_parent()
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			for i in v.size():
				v[i] = t * v[i]
			arr[Mesh.ARRAY_VERTEX] = v
			if arr[Mesh.ARRAY_NORMAL] != null:
				var nn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
				for i in nn.size():
					nn[i] = (t.basis * nn[i]).normalized()
				arr[Mesh.ARRAY_NORMAL] = nn
			if arr[Mesh.ARRAY_TANGENT] != null:
				var tg: PackedFloat32Array = arr[Mesh.ARRAY_TANGENT]
				for i in range(0, tg.size(), 4):
					var d := (t.basis * Vector3(tg[i], tg[i + 1], tg[i + 2])).normalized()
					tg[i] = d.x
					tg[i + 1] = d.y
					tg[i + 2] = d.z
				arr[Mesh.ARRAY_TANGENT] = tg
			for k in [Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
				arr[k] = null
			unita.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			unita.surface_set_material(unita.get_surface_count() - 1, mi.get_active_material(s))
	scena.free()
	return unita


func _anelli(mesh: Mesh, anelli: Array) -> ArrayMesh:
	# Revisione 62 (00 C-A1): lo scudo tondo non ha texture (e le sue coordinate sono un atlante): coordinate piane sulla
	# faccia e una texture disegnata qui, con i colori dal centro al bordo (umbone, anello, assi di legno, orlo, chiodi).
	# anelli = [[frazione del raggio, colore], ...] in ordine; fra un anello e l'altro il colore cambia netto.
	var aabb := mesh.get_aabb()
	var assi := _assi(aabb)
	var centro := aabb.get_center()
	var raggio := maxf(aabb.size[assi[0]], aabb.size[assi[1]]) * 0.5
	const LATO := 128
	var img := Image.create(LATO, LATO, false, Image.FORMAT_RGBA8)
	var caso := RandomNumberGenerator.new()
	caso.seed = 62
	for y in LATO:
		for x in LATO:
			var d := Vector2(x + 0.5 - LATO * 0.5, y + 0.5 - LATO * 0.5) / (LATO * 0.5)
			var f := d.length()
			var col := Color(String(anelli[anelli.size() - 1][1]))
			var i_anello := anelli.size() - 1
			for i in anelli.size():
				if f <= float(anelli[i][0]):
					col = Color(String(anelli[i][1]))
					i_anello = i
					break
			if i_anello == 2:
				# Assi di legno: venature e fessure scure fra un'asse e l'altra.
				var asse := floori((d.x + 1.0) * 3.5)
				col = col.darkened(0.06 * float(asse % 3)) * (0.92 + 0.08 * sin(d.y * 40.0 + float(asse) * 2.0))
				if absf(fmod((d.x + 1.0) * 3.5, 1.0)) < 0.06:
					col = col.darkened(0.45)
			elif i_anello == 0:
				col = col.lightened(clampf(0.35 - f * 1.6, 0.0, 0.35))   # umbone a cupola: più chiaro in mezzo
			col.a = 1.0
			img.set_pixel(x, y, col)
	# Chiodi sull'orlo.
	for k in 12:
		var ang := TAU * k / 12.0
		var c := Vector2(LATO * 0.5, LATO * 0.5) + Vector2(cos(ang), sin(ang)) * LATO * 0.5 * 0.87
		img.fill_rect(Rect2i(Vector2i(c) - Vector2i(1, 1), Vector2i(3, 3)), Color("#b0acb4"))
	var tex := ImageTexture.create_from_image(img)
	var nuova := ArrayMesh.new()
	for sup in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(sup)
		var vertici: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var uv := PackedVector2Array()
		uv.resize(vertici.size())
		for i in vertici.size():
			var d := vertici[i] - centro
			uv[i] = Vector2(d[assi[0]], d[assi[1]]) / (2.0 * raggio) + Vector2(0.5, 0.5)
		arr[Mesh.ARRAY_TEX_UV] = uv
		nuova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var m := (mesh.surface_get_material(sup) as StandardMaterial3D)
		m = m.duplicate() if m != null else StandardMaterial3D.new()
		m.albedo_texture = tex
		nuova.surface_set_material(sup, m)
	return nuova


func _unita(i: int) -> Vector3:
	var v := Vector3.ZERO
	v[i] = 1.0
	return v


func _assi(aabb: AABB) -> Array:
	# Indici degli assi dal più lungo al più corto.
	var d := aabb.size
	var ordine := [0, 1, 2]
	ordine.sort_custom(func(a: int, b: int) -> bool: return d[a] > d[b])
	return ordine


const FETTE_ARMA := 12


static func profilo_arma(mesh: Mesh, asse: int) -> Array:
	# Larghezza massima (distanza dall'asse) in FETTE_ARMA fette lungo l'asse, dal lato negativo al positivo.
	var aabb := mesh.get_aabb()
	var lo: float = aabb.position[asse]
	var lungo: float = maxf(1e-6, aabb.size[asse])
	var c := aabb.get_center()
	var larg := []
	larg.resize(FETTE_ARMA)
	larg.fill(0.0)
	for s in mesh.get_surface_count():
		for p: Vector3 in mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
			var k := clampi(int((p[asse] - lo) / lungo * FETTE_ARMA), 0, FETTE_ARMA - 1)
			var w := Vector2(p[(asse + 1) % 3] - c[(asse + 1) % 3], p[(asse + 2) % 3] - c[(asse + 2) % 3])
			larg[k] = maxf(larg[k], w.length())
	return larg


static func asse_punta(testo: String) -> Vector3:
	# "+z", "-x"...: dove sta la punta nello spazio del modello (deciso guardando il modello disteso, mai indovinato).
	var v := Vector3.ZERO
	v["xyz".find(testo[1])] = -1.0 if testo[0] == "-" else 1.0
	return v


func _posa_sostituto(vecchia: Transform3D, aabb_v: AABB, nuovo: Mesh, modo: String, opz: Dictionary) -> Transform3D:
	# Trasformazione (nello spazio dell'osso) del pezzo nuovo, ricavata da dove stava quello di prima.
	var aabb_n := nuovo.get_aabb()
	var av := _assi(aabb_v)
	var an := _assi(aabb_n)
	var asse_v := vecchia.basis * _unita(av[0])
	var largo_v := vecchia.basis * _unita(av[1])
	var sottile_v := vecchia.basis * _unita(av[2])
	var centro_v := vecchia * aabb_v.get_center()
	var u_n := _unita(an[0])
	var w_n := _unita(an[1])
	if modo == "arma":
		# Prima: la punta è l'estremo lontano dalla mano (l'origine dell'osso).
		var dir_v := asse_v.normalized()
		var a := centro_v - dir_v * asse_v.length() * aabb_v.size[av[0]] * 0.5
		var b := centro_v + dir_v * asse_v.length() * aabb_v.size[av[0]] * 0.5
		if a.length() > b.length():
			dir_v = -dir_v
		var presa_v := centro_v - dir_v * dir_v.dot(centro_v)   # il punto dell'asse più vicino alla mano
		# Fino alla 0.1.41 il verso si indovinava ("il lato più largo è la punta"): spade e bacchetta finivano al contrario.
		var punta_n := asse_punta(String(opz["punta"]))
		if absf(punta_n[an[0]]) < 0.5:
			printerr("Punta lungo un asse che non è il più lungo del modello: ", opz["punta"], " ", aabb_n)
		var lungo_n: float = aabb_n.size[an[0]]
		var manico_n := aabb_n.get_center() - punta_n * lungo_n * 0.5
		var presa_n := manico_n + punta_n * lungo_n * float(opz.get("presa", 0.1))
		var x := dir_v
		var y := (largo_v - x * x.dot(largo_v)).normalized()
		var base_v := Basis(x, y, x.cross(y))
		var yn := w_n
		var base_n := Basis(punta_n, yn, punta_n.cross(yn))
		var k: float = float(opz.get("lungo", lungo_n)) / lungo_n
		var r := base_v * base_n.inverse() * Basis.from_scale(Vector3.ONE * k)
		var spesso := float(opz.get("spesso", 1.0))
		var ingrossa := Transform3D.IDENTITY   # revisione 62: "spesso" ingrossa i due assi corti attorno all'asse dell'arma
		if spesso != 1.0:
			var scala := Vector3.ONE * spesso
			scala[an[0]] = 1.0
			var c := aabb_n.get_center()
			ingrossa = Transform3D(Basis.from_scale(scala), c - Basis.from_scale(scala) * c)
		# Riga 51, l'arco: "giro_asse" gira il modello sul suo asse lungo (la corda verso chi tira), "giro_mano" attorno
		# all'asse della mano (+Y dell'osso) passando per la presa (di traverso alla lama di una spada: in verticale).
		r = r * Basis(punta_n, deg_to_rad(float(opz.get("giro_asse", 0.0))))
		r = Basis(Vector3.UP, deg_to_rad(float(opz.get("giro_mano", 0.0)))) * r
		return Transform3D(r, presa_v - r * presa_n) * ingrossa
	# "centro": stessa posizione, stessa grandezza.
	var base := Basis.IDENTITY
	if opz.get("faccia", false):
		var f_n := _unita(an[2])
		var x := asse_v.normalized()
		var z := (sottile_v - x * x.dot(sottile_v)).normalized()
		base = Basis(x, z.cross(x), z) * Basis(u_n, f_n.cross(u_n), f_n).inverse()
	else:
		# Elmi, cappelli, balestra: l'alto del modello (+Y) resta l'alto del pezzo di prima, girato di "giro" gradi.
		var su := (vecchia.basis * Vector3.UP).normalized()
		var avanti := (vecchia.basis * Vector3.BACK).normalized()
		base = Basis(su.cross(avanti).normalized(), su, avanti.normalized()).orthonormalized()
		base = base * Basis(Vector3.UP, deg_to_rad(float(opz.get("giro", 0.0))))
	var k := (aabb_v.size * vecchia.basis.get_scale()).length() / maxf(0.0001, aabb_n.size.length()) * float(opz.get("grande", 1.0))
	base = base * Basis(u_n, deg_to_rad(float(opz.get("giro_asse", 0.0))))   # riga 51: la balestra di tre quarti
	var r2 := base * Basis.from_scale(Vector3.ONE * k)
	return Transform3D(r2, centro_v - r2 * aabb_n.get_center())


func _solo_ossa(mesh: Mesh, skin: Skin, scheletro: Skeleton3D, ossa: Array) -> Mesh:
	# Tiene solo i triangoli i cui vertici sono legati soprattutto a queste ossa (la testa del corpo base).
	var nuova := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s)
		var ossa_v: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var pesi_v: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var n_v: int = (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		@warning_ignore("integer_division")
		var per_vertice := ossa_v.size() / maxi(1, n_v)
		var buoni := PackedByteArray()
		buoni.resize(n_v)
		for v in n_v:
			var somma := 0.0
			for k in per_vertice:
				var b := ossa_v[v * per_vertice + k]
				# I legami Quaternius sono per numero d'osso (stesso ordine in tutti i file), non per nome.
				var nome := ""
				if skin != null and b < skin.get_bind_count():
					nome = String(skin.get_bind_name(b))
					if nome == "":
						nome = scheletro.get_bone_name(skin.get_bind_bone(b))
				if ossa.has(nome):
					somma += pesi_v[v * per_vertice + k]
			buoni[v] = 1 if somma >= 0.5 else 0
		var indici: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var tenuti := PackedInt32Array()
		for t in range(0, indici.size(), 3):
			if buoni[indici[t]] == 1 and buoni[indici[t + 1]] == 1 and buoni[indici[t + 2]] == 1:
				tenuti.append_array([indici[t], indici[t + 1], indici[t + 2]])
		if tenuti.is_empty():
			continue
		arr[Mesh.ARRAY_INDEX] = tenuti
		nuova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		nuova.surface_set_material(nuova.get_surface_count() - 1, mesh.surface_get_material(s))
	return nuova


func _attacca_rigido(scheletro: Skeleton3D, attacchi: Dictionary, nome: String, mesh: Mesh, osso_kk: String,
		mondo_kk: Transform3D, sk_kk: Skeleton3D) -> void:
	var regola: Array = ATTACCHI[osso_kk]
	var osso_q: String = regola[0]
	var punto_kk := sk_kk.get_bone_global_rest(sk_kk.find_bone(osso_kk)).origin
	var punto_q: Vector3 = regola[2]
	var s: float = regola[1]
	var mondo_q := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * s), punto_q) * Transform3D(Basis.IDENTITY, -punto_kk) * mondo_kk
	if not attacchi.has(osso_q):
		var a := BoneAttachment3D.new()
		a.name = "attacco_" + osso_q
		a.bone_name = osso_q
		scheletro.add_child(a)
		attacchi[osso_q] = a
	var copia := MeshInstance3D.new()
	copia.name = nome
	copia.mesh = mesh
	copia.transform = scheletro.get_bone_global_rest(scheletro.find_bone(osso_q)).affine_inverse() * mondo_q
	copia.visible = false
	(attacchi[osso_q] as BoneAttachment3D).add_child(copia)


func _mantello(scheletro: Skeleton3D, texture: String, lunghezza: float, largo_giu: float) -> MeshInstance3D:
	# Telo che scende dalle spalle dietro la schiena: in alto segue il petto, in mezzo il bacino, in basso
	# le cosce (metà sinistra la coscia sinistra, metà destra la destra), così ondeggia con il passo.
	const COLONNE := 8
	const RIGHE := 12
	var alto := 1.47
	var basso := lerpf(1.0, 0.32, lunghezza)
	var vertici := PackedVector3Array()
	var normali := PackedVector3Array()
	var uv := PackedVector2Array()
	var ossa := PackedInt32Array()
	var pesi := PackedFloat32Array()
	var indici := PackedInt32Array()
	var nomi_ossa := ["spine_03", "pelvis", "thigh_l", "thigh_r"]
	for r in RIGHE + 1:
		var v := float(r) / RIGHE
		var y := lerpf(alto, basso, v)
		var mezzo := lerpf(0.17, largo_giu, pow(v, 0.8))
		var z := lerpf(-0.13, -0.23, v) - 0.03 * sin(v * PI)
		for c in COLONNE + 1:
			var u := float(c) / COLONNE
			var x := lerpf(mezzo, -mezzo, u)
			var curva := -0.05 * (1.0 - pow(2.0 * u - 1.0, 2.0))   # la schiena è tonda: il telo la avvolge
			vertici.append(Vector3(x, y, z + curva))
			normali.append(Vector3(0, 0, -1))
			uv.append(Vector2(u, v))
			# Pesi: petto in alto, bacino nel mezzo, cosce in basso.
			var w_petto := clampf(1.0 - v / 0.45, 0.0, 1.0)
			var w_gambe := clampf((v - 0.45) / 0.55, 0.0, 1.0) * 0.6
			var w_bacino := maxf(0.0, 1.0 - w_petto - w_gambe)
			var sinistra := clampf((x / maxf(mezzo, 0.01)) * 0.5 + 0.5, 0.0, 1.0)   # +X = sinistra
			ossa.append_array([0, 1, 2, 3])
			pesi.append_array([w_petto, w_bacino, w_gambe * sinistra, w_gambe * (1.0 - sinistra)])
	for r in RIGHE:
		for c in COLONNE:
			var a := r * (COLONNE + 1) + c
			indici.append_array([a, a + 1, a + COLONNE + 1, a + 1, a + COLONNE + 2, a + COLONNE + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vertici
	arr[Mesh.ARRAY_NORMAL] = normali
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_BONES] = ossa
	arr[Mesh.ARRAY_WEIGHTS] = pesi
	arr[Mesh.ARRAY_INDEX] = indici
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(Image.load_from_file(
			ProjectSettings.globalize_path("res://sorgenti3d/ambientcg/%s.png" % texture)))
	mat.normal_enabled = true
	mat.normal_texture = ImageTexture.create_from_image(Image.load_from_file(
			ProjectSettings.globalize_path("res://sorgenti3d/ambientcg/mantello_normali.png")))
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mesh.surface_set_material(0, mat)
	var skin := Skin.new()
	for n: String in nomi_ossa:
		skin.add_named_bind(n, scheletro.get_bone_global_rest(scheletro.find_bone(n)).affine_inverse())
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.skin = skin
	return mi


func _proprietario(nodo: Node, radice: Node) -> void:
	for figlio in nodo.get_children():
		figlio.owner = radice
		_proprietario(figlio, radice)


const CLIP_ARMATE := ["Sword", "Spell", "Pistol", "Shoot", "Throw", "Melee", "Punch", "Attack", "Hook", "Scratch", "Death",
		"Lay", "Kneel", "Interact", "Push", "Climb", "Ledge", "Bow"]
const LAMA_AVANTI_MIN := 0.6    # quanto la lama deve puntare in avanti (+Z del modello) nelle clip a mani vuote
const LAMA_GIU_MAX := 0.3       # quanto al massimo può scendere verso terra
const LAMA_SU_MAX := 0.3        # quanto al massimo può salire: correndo, più dritta passava sulla faccia (asce, spadone)
const LAMA_LATO_MAX := 0.45     # quanto al massimo può andare di lato (+X/-X): di tre quarti sembrava girata indietro


static func _clip_a_mani_vuote(clip: String) -> bool:
	# Le composte e adattate (KK_) mirano già la lama a mano; le clip d'attacco e di lancio hanno il polso giusto.
	if clip.begins_with(PREFISSO_KK):
		return false
	for parola: String in CLIP_ARMATE:
		if clip.containsn(parola):
			return false
	return true


static func verso_lama(sk: Skeleton3D, g_mano: Transform3D, osso := "hand_r") -> Vector3:
	# Verso della lama impugnata nella mano (destra o sinistra), nello spazio del modello (a riposo è LAMA_RIPOSO in tutte e due).
	var mano := sk.find_bone(osso)
	var locale := sk.get_bone_global_rest(mano).basis.orthonormalized().inverse() * LAMA_RIPOSO
	return (g_mano.basis.orthonormalized() * locale).normalized()


static func lama_ammessa(b: Vector3) -> Vector3:
	# La direzione più vicina a b che punta abbastanza in avanti (non di lato, non indietro) e non troppo in giù: si
	# avvicina b al davanti (+Z, appena alzato) solo quanto basta.
	var avanti := Vector3(0, 0.2, 1).normalized()
	var ok := func(v: Vector3) -> bool: return v.z >= LAMA_AVANTI_MIN and v.y >= -LAMA_GIU_MAX and v.y <= LAMA_SU_MAX and absf(v.x) <= LAMA_LATO_MAX
	if ok.call(b):
		return b
	var basso := 0.0
	var alto := 1.0
	for i in 20:
		var m := (basso + alto) * 0.5
		if ok.call(b.slerp(avanti, m)):
			alto = m
		else:
			basso = m
	return b.slerp(avanti, alto).normalized()


const GIRO_MANO_ARCO := -90.0   # riga 51: l'arco è girato di 90 gradi attorno alla mano (verticale da fermo e correndo):
                                # nelle clip col tiro d'arco il polso sinistro si gira all'indietro, così tendendo resta verticale
func _ruota_mano(a: Animation, osso: String, gradi: float) -> void:
	var tr := a.find_track(NodePath("Rig/Skeleton3D:" + osso), Animation.TYPE_ROTATION_3D)
	if tr < 0:
		return
	var giro := Quaternion(Vector3.UP, deg_to_rad(gradi))
	for k in a.track_get_key_count(tr):
		a.track_set_key_value(tr, k, (a.track_get_key_value(tr, k) as Quaternion) * giro)


const PASSI_IMPUGNA := 120.0   # campioni al secondo del polso corretto (a 30 nei colpi ricevuti la lama girava fra due chiavi)
func _impugna(a: Animation, sk: Skeleton3D, osso: String) -> void:
	# Il polso si corregge PASSI_IMPUGNA volte al secondo (più gli istanti delle chiavi), non solo sulle chiavi della mano: fra due chiavi
	# della mano le braccia si muovono lo stesso e la lama girava (Hit_Knockback); le clip senza traccia della mano la ricevono.
	var prefisso := "Rig/Skeleton3D:"
	var tr := a.find_track(NodePath(prefisso + osso), Animation.TYPE_ROTATION_3D)
	var mano := sk.find_bone(osso)
	var padre := sk.get_bone_parent(mano)
	var ordine := _ordine(sk)
	var tempi := {}
	for i in int(ceil(a.length * PASSI_IMPUGNA)) + 1:
		tempi[minf(i / PASSI_IMPUGNA, a.length)] = true
	if tr >= 0:
		for k in a.track_get_key_count(tr):
			tempi[a.track_get_key_time(tr, k)] = true
	var nuove: Array = []
	var cambiata := false
	var elenco: Array = tempi.keys()
	elenco.sort()
	for t: float in elenco:
		var lp := _locali(a, sk, prefisso, t)
		var g: Array = _globali(sk, lp[0], lp[1], ordine)
		var g_mano: Transform3D = g[mano]
		var b := verso_lama(sk, g_mano, osso)
		var d := lama_ammessa(b)
		var base := g_mano.basis.orthonormalized()
		if b.dot(d) <= 0.9999:
			base = Basis(Quaternion(b, d)) * base
			cambiata = true
		var g_padre: Transform3D = g[padre]
		nuove.append([t, (g_padre.basis.orthonormalized().inverse() * base).get_rotation_quaternion()])
	if not cambiata:
		return
	if tr < 0:
		tr = a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(tr, NodePath(prefisso + osso))
	while a.track_get_key_count(tr) > 0:
		a.track_remove_key(tr, 0)
	for c: Array in nuove:
		a.rotation_track_insert_key(tr, c[0], c[1])


func _solo_ossa_note(a: Animation, scheletro: Skeleton3D) -> Animation:
	# Mesh2Motion ha due ossa in più ("head", "head_leaf"): le loro tracce si tolgono, il resto è uguale al manichino.
	for t in range(a.get_track_count() - 1, -1, -1):
		if scheletro.find_bone(String(a.track_get_path(t)).get_slice(":", 1)) < 0:
			a.remove_track(t)
	return a


func _rinomina_tracce(a: Animation) -> Animation:
	# Le clip UAL guardano "Armature/Skeleton3D": nel manichino lo scheletro è "Rig/Skeleton3D".
	var copia := a.duplicate(true) as Animation
	for t in copia.get_track_count():
		var p := String(copia.track_get_path(t))
		copia.track_set_path(t, NodePath("Rig/Skeleton3D:" + p.get_slice(":", 1)))
	return copia


func _pose_dita(a: Animation) -> Dictionary:
	# Rotazioni delle dita al primo istante di una clip UAL (mano chiusa sull'impugnatura).
	var dita := {}
	for t in a.get_track_count():
		if a.track_get_type(t) != Animation.TYPE_ROTATION_3D:
			continue
		var osso := String(a.track_get_path(t)).get_slice(":", 1)
		if osso.contains("index") or osso.contains("middle") or osso.contains("ring") or osso.contains("pinky") or osso.contains("thumb"):
			dita[osso] = a.rotation_track_interpolate(t, 0.0)
	return dita


func _locali(a: Animation, sk: Skeleton3D, prefisso: String, t: float) -> Array:
	# [rotazioni, posizioni] locali di ogni osso al tempo t (riposo dove la clip non ha tracce).
	var rot: Array = []
	var pos: Array = []
	for i in sk.get_bone_count():
		var riposo := sk.get_bone_rest(i)
		var q := riposo.basis.get_rotation_quaternion()
		var p := riposo.origin
		var percorso := NodePath(prefisso + sk.get_bone_name(i))
		var tr := a.find_track(percorso, Animation.TYPE_ROTATION_3D)
		if tr >= 0:
			q = a.rotation_track_interpolate(tr, t)
		var tp := a.find_track(percorso, Animation.TYPE_POSITION_3D)
		if tp >= 0:
			p = a.position_track_interpolate(tp, t)
		rot.append(q)
		pos.append(p)
	return [rot, pos]


static func _ordine(sk: Skeleton3D) -> Array:
	var ordine: Array = []
	var coda: Array = []
	for i in sk.get_bone_count():
		if sk.get_bone_parent(i) < 0:
			coda.append(i)
	while not coda.is_empty():
		var i: int = coda.pop_front()
		ordine.append(i)
		coda.append_array(sk.get_bone_children(i))
	return ordine


func _globali(sk: Skeleton3D, rot: Array, pos: Array, ordine: Array) -> Array:
	var g: Array = []
	g.resize(sk.get_bone_count())
	for i: int in ordine:
		var locale := Transform3D(Basis(rot[i] as Quaternion), pos[i] as Vector3)
		var padre := sk.get_bone_parent(i)
		g[i] = locale if padre < 0 else (g[padre] as Transform3D) * locale
	return g


func _adatta(a: Animation, sk_kk: Skeleton3D, sk_q: Skeleton3D, dita: Dictionary) -> Animation:
	# Adatta una clip KayKit allo scheletro Quaternius: ogni osso ruota nel mondo quanto il suo corrispondente
	# KayKit si è mosso dal riposo (i due scheletri sono entrambi a T, rivolti in avanti). Il bacino si sposta
	# quanto le anche KayKit, in proporzione alla lunghezza delle gambe.
	var fuori := Animation.new()
	fuori.length = a.length
	fuori.loop_mode = a.loop_mode
	var ordine_kk := _ordine(sk_kk)
	var ordine_q := _ordine(sk_q)
	var riposo_kk: Array = []
	for i in sk_kk.get_bone_count():
		riposo_kk.append(sk_kk.get_bone_global_rest(i))
	var riposo_q: Array = []
	for i in sk_q.get_bone_count():
		riposo_q.append(sk_q.get_bone_global_rest(i))
	var anche_kk := sk_kk.find_bone("hips")
	var bacino := sk_q.find_bone("pelvis")
	var rapporto := (riposo_q[bacino] as Transform3D).origin.y / (riposo_kk[anche_kk] as Transform3D).origin.y
	var corrisponde := {}   # indice Quaternius -> indice KayKit
	for nome_kk: String in MAPPA_KK:
		var i_kk := sk_kk.find_bone(nome_kk)
		var i_q := sk_q.find_bone(MAPPA_KK[nome_kk])
		if i_kk >= 0 and i_q >= 0:
			corrisponde[i_q] = i_kk
	var tracce := {}
	for i_q: int in corrisponde:
		var t := fuori.add_track(Animation.TYPE_ROTATION_3D)
		fuori.track_set_path(t, NodePath("Rig/Skeleton3D:" + sk_q.get_bone_name(i_q)))
		tracce[i_q] = t
	var traccia_bacino := fuori.add_track(Animation.TYPE_POSITION_3D)
	fuori.track_set_path(traccia_bacino, NodePath("Rig/Skeleton3D:pelvis"))
	for osso: String in dita:
		var t := fuori.add_track(Animation.TYPE_ROTATION_3D)
		fuori.track_set_path(t, NodePath("Rig/Skeleton3D:" + osso))
		fuori.rotation_track_insert_key(t, 0.0, dita[osso])
	var passi := maxi(1, ceili(a.length * FPS_ADATTAMENTO))
	for k in passi + 1:
		var tempo := minf(a.length, float(k) / FPS_ADATTAMENTO)
		var loc := _locali(a, sk_kk, "Rig/Skeleton3D:", tempo)
		var g_kk := _globali(sk_kk, loc[0], loc[1], ordine_kk)
		var rot_q: Array = []
		for i in sk_q.get_bone_count():
			rot_q.append(sk_q.get_bone_rest(i).basis.get_rotation_quaternion())
		var g_rot: Array = []
		g_rot.resize(sk_q.get_bone_count())
		for i: int in ordine_q:
			var padre := sk_q.get_bone_parent(i)
			var g_padre: Quaternion = Quaternion.IDENTITY if padre < 0 else g_rot[padre]
			if corrisponde.has(i):
				var j: int = corrisponde[i]
				var delta := (g_kk[j] as Transform3D).basis.get_rotation_quaternion() * (riposo_kk[j] as Transform3D).basis.get_rotation_quaternion().inverse()
				var voluta := delta * (riposo_q[i] as Transform3D).basis.get_rotation_quaternion()
				rot_q[i] = (g_padre.inverse() * voluta).normalized()
			g_rot[i] = g_padre * (rot_q[i] as Quaternion)
		for i_q: int in tracce:
			fuori.rotation_track_insert_key(tracce[i_q], tempo, rot_q[i_q])
		# Bacino: spostamento delle anche KayKit dal riposo. In alto e in basso in scala con le gambe (accucciarsi,
		# saltare); in avanti e di lato com'era: il corpo lo sposta il gioco, ingrandito scivolerebbe fuori posto.
		var d := (g_kk[anche_kk] as Transform3D).origin - (riposo_kk[anche_kk] as Transform3D).origin
		var spostamento := Vector3(d.x, d.y * rapporto, d.z)
		var mondo := (riposo_q[bacino] as Transform3D).origin + spostamento
		var padre_b := sk_q.get_bone_parent(bacino)
		var locale := mondo if padre_b < 0 else (riposo_q[padre_b] as Transform3D).affine_inverse() * mondo
		fuori.position_track_insert_key(traccia_bacino, tempo, locale)
	return fuori


func _componi(lettore: AnimationPlayer, scheletro: Skeleton3D, ricetta: Dictionary) -> Animation:
	var anim := Animation.new()
	anim.length = float(ricetta["durata"])
	anim.loop_mode = Animation.LOOP_LINEAR if ricetta.get("ciclo", true) else Animation.LOOP_NONE
	for gruppo: String in GRUPPI_OSSA:
		for osso: String in GRUPPI_OSSA[gruppo]:
			var indice := scheletro.find_bone(osso)
			if indice < 0:
				continue
			var percorso := NodePath("Rig/Skeleton3D:" + osso)
			var traccia := anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(traccia, percorso)
			var posizione := -1
			if osso == "hips":
				posizione = anim.add_track(Animation.TYPE_POSITION_3D)
				anim.track_set_path(posizione, percorso)
			for chiave: Dictionary in ricetta["chiavi"]:
				var fonte: Array = chiave[gruppo]
				var a := lettore.get_animation(String(fonte[0]))
				var q := scheletro.get_bone_rest(indice).basis.get_rotation_quaternion()
				var idx := a.find_track(percorso, Animation.TYPE_ROTATION_3D)
				if idx >= 0:
					q = a.rotation_track_interpolate(idx, float(fonte[1]))
				anim.rotation_track_insert_key(traccia, float(chiave["t"]), q)
				if posizione >= 0:
					var p := scheletro.get_bone_rest(indice).origin
					var idp := a.find_track(percorso, Animation.TYPE_POSITION_3D)
					if idp >= 0:
						p = a.position_track_interpolate(idp, float(fonte[1]))
					anim.position_track_insert_key(posizione, float(chiave["t"]), p)
	return anim


func _componi_mirata(scheletro: Skeleton3D, ricetta: Dictionary) -> Animation:
	# Come _componi, ma le pose sono direzioni delle ossa (vedi "Arrampica"). Le chiavi "specchio" rifanno
	# quella al tempo indicato con destra e sinistra scambiate.
	var chiavi: Array = ricetta["chiavi"]
	var per_tempo := {}
	for chiave: Dictionary in chiavi:
		if chiave.has("ossa"):
			per_tempo[float(chiave["t"])] = chiave["ossa"]
	var anim := Animation.new()
	anim.length = float(ricetta["durata"])
	anim.loop_mode = Animation.LOOP_LINEAR if ricetta.get("ciclo", true) else Animation.LOOP_NONE
	var tracce := {}
	for gruppo: String in GRUPPI_OSSA:
		for osso: String in GRUPPI_OSSA[gruppo]:
			if scheletro.find_bone(osso) < 0:
				continue
			var t := anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(t, NodePath("Rig/Skeleton3D:" + osso))
			tracce[osso] = t
	var anche := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(anche, NodePath("Rig/Skeleton3D:hips"))
	# Fra una chiave e l'altra le direzioni si interpolano nel mondo (30 volte al secondo) e ogni campione si rifà con
	# _mira: interpolando le rotazioni locali, mentre il braccio si muove la lama oscillava avanti e indietro (0.1.61).
	var pose: Array = []
	for chiave: Dictionary in chiavi:
		var direzioni: Dictionary = chiave["ossa"] if chiave.has("ossa") else _specchia(per_tempo[float(chiave["specchio"])])
		pose.append([float(chiave["t"]), direzioni, chiave.get("bacino", [0, 0, 0])])
	var riposo := scheletro.get_bone_rest(scheletro.find_bone("hips")).origin
	for k in pose.size():
		var da: Array = pose[k]
		var a: Array = pose[mini(k + 1, pose.size() - 1)]
		# Le clip a ciclo (arrampicata del protagonista) restano com'erano: solo le loro chiavi.
		var campiona: bool = not ricetta.get("ciclo", true)
		var passi := 1 if k == pose.size() - 1 or not campiona else maxi(1, ceili((float(a[0]) - float(da[0])) * 30.0))
		for n in passi:
			var f := float(n) / float(passi)
			var tempo := lerpf(float(da[0]), float(a[0]), f)
			var direzioni := _interpola_direzioni(da[1], a[1], f)
			var rotazioni := _mira(scheletro, direzioni)
			for osso: String in tracce:
				anim.rotation_track_insert_key(tracce[osso], tempo, rotazioni[osso])
			var s0: Array = da[2]
			var s1: Array = a[2]
			var sposta := Vector3(float(s0[0]), float(s0[1]), float(s0[2])).lerp(Vector3(float(s1[0]), float(s1[1]), float(s1[2])), f)
			anim.position_track_insert_key(anche, tempo, riposo + sposta * riposo.y)
	return anim


static func _vettore(v: Array) -> Vector3:
	return Vector3(float(v[0]), float(v[1]), float(v[2])).normalized()


static func _interpola_direzioni(da: Dictionary, a: Dictionary, f: float) -> Dictionary:
	# Direzioni a metà strada (slerp dei versi), anche il verso della lama.
	if f <= 0.0:
		return da
	var fuori := {}
	for osso: String in da:
		if not a.has(osso):
			fuori[osso] = da[osso]
		elif da[osso] is Dictionary:
			var v := _vettore(da[osso]["lama"]).slerp(_vettore(a[osso]["lama"]), f)
			fuori[osso] = (da[osso] as Dictionary).duplicate()
			fuori[osso]["lama"] = [v.x, v.y, v.z]
		else:
			var v := _vettore(da[osso]).slerp(_vettore(a[osso]), f)
			fuori[osso] = [v.x, v.y, v.z]
	return fuori


static func _specchia(direzioni: Dictionary) -> Dictionary:
	var fuori := {}
	for osso: String in direzioni:
		if direzioni[osso] is Dictionary:
			continue   # la mano con l'arma non si specchia
		var v: Array = direzioni[osso]
		var nome := osso
		if osso.ends_with(".l"):
			nome = osso.trim_suffix(".l") + ".r"
		elif osso.ends_with(".r"):
			nome = osso.trim_suffix(".r") + ".l"
		fuori[nome] = [-float(v[0]), v[1], v[2]]
	return fuori


func _mira(scheletro: Skeleton3D, direzioni: Dictionary) -> Dictionary:
	# Rotazione locale di ogni osso perché il suo asse +Y punti nella direzione voluta (il resto segue il
	# genitore come a riposo). Si parte dalle radici e si scende.
	var rotazioni := {}
	var da_fare: Array = []
	for i in scheletro.get_bone_count():
		if scheletro.get_bone_parent(i) < 0:
			da_fare.append([i, Transform3D.IDENTITY])
	while not da_fare.is_empty():
		var voce: Array = da_fare.pop_front()
		var i: int = voce[0]
		var genitore: Transform3D = voce[1]
		var g := genitore * scheletro.get_bone_rest(i)
		var nome := scheletro.get_bone_name(i)
		if direzioni.has(nome) and direzioni[nome] is Dictionary:
			# Mano con l'arma: direzione della lama ("lama"), così l'arma punta dove si vuole
			# (la lama impugnata a riposo punta in avanti, LAMA_RIPOSO: misurata sul manichino, 0.1.61).
			var voce_mano: Dictionary = direzioni[nome]
			var riposo := scheletro.get_bone_global_rest(i).basis.orthonormalized()
			var yr := riposo.y.normalized()
			var rif := LAMA_RIPOSO if not voce_mano.has("riposo") else _vettore(voce_mano["riposo"])   # scudo: la faccia
			var br := (rif - yr * yr.dot(rif)).normalized()
			# La lama sta di traverso alla mano: la mano segue l'avambraccio quanto può (la parte della sua
			# direzione perpendicolare alla lama), così il polso si piega il meno possibile.
			var bv: Array = voce_mano["lama"]
			var bt := Vector3(float(bv[0]), float(bv[1]), float(bv[2])).normalized()
			var yt := g.basis.y.normalized()
			yt = yt - bt * bt.dot(yt)
			if yt.length() < 0.2:
				yt = Vector3(0, -bt.z, bt.y)   # avambraccio lungo la lama: pugno sotto la lama
			yt = yt.normalized()
			var da := Basis(yr.cross(br), yr, br)
			var a := Basis(yt.cross(bt), yt, bt)
			g.basis = (a * da.inverse()) * riposo
		elif direzioni.has(nome):
			var v: Array = direzioni[nome]
			var d := Vector3(float(v[0]), float(v[1]), float(v[2])).normalized()
			g.basis = Basis(Quaternion(g.basis.y.normalized(), d)) * g.basis
		rotazioni[nome] = (genitore.basis.inverse() * g.basis).get_rotation_quaternion()
		for figlio in scheletro.get_bone_children(i):
			da_fare.append([figlio, g])
	return rotazioni
