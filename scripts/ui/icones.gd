class_name Icones
extends RefCounted
## Icônes au trait (SVG 24 × 24, reprises d'Arcane Surge), converties en image à la taille voulue.

const TETE := "<svg xmlns='http://www.w3.org/2000/svg' width='24' height='24' viewBox='0 0 24 24' fill='none' stroke='#ffffff' stroke-width='1.7' stroke-linecap='round' stroke-linejoin='round'>"
const FORMES := {
	"grimoire": "<path d='M12 6C10 4 7 3.5 3 4v14c4-.5 7 0 9 2 2-2 5-2.5 9-2V4c-4-.5-7 0-9 2z'/><path d='M12 6v14'/><path d='M6 8.5c1.300 0 2.200.2 3 .6M6 12c1.300 0 2.200.2 3 .6'/><path d='M16.500 7.500l.8 1.700 1.700.8-1.700.8-.8 1.700-.8-1.700-1.700-.8 1.700-.8z'/>",
	"taille_lune": "<path d='M4 18c6 0 12-5 15-13'/><path d='M7 21c6-1 10-5 13-10'/><g transform='translate(13 13) scale(.45)' stroke-width='3'><path d='M15 3a8 8 0 1 0 6 13A7 7 0 0 1 15 3z'/></g>",
	"danse_lames": "<path d='M12 21c-5-3-7-8-5-13 2 1 4 3 5 5 1-2 3-4 5-5 2 5 0 10-5 13z'/><g transform='translate(13 13) scale(.45)' stroke-width='3'><path d='M4 4l12 12M20 4L8 16'/><path d='M14 18l4-4M10 18l-4-4M17 17l3 3M7 17l-3 3'/></g>",
	"coup_droit": "<path d='M5 19L20 4'/><path d='M5 15a3 3 0 0 0 4 4'/><path d='M3 21l2-2'/><g transform='translate(13 13) scale(.45)' stroke-width='3'><circle cx='12' cy='12' r='8'/><circle cx='12' cy='12' r='3'/><path d='M12 1v5M12 18v5M1 12h5M18 12h5'/></g>",
	"garde_haute": "<path d='M12 3l7 3v5c0 5-3 8.5-7 10-4-1.5-7-5-7-10V6z'/><g transform='translate(13 1) scale(.45)' stroke-width='3'><path d='M5 15l7-6 7 6M5 20l7-6 7 6'/></g>",
	"pas_du_vent": "<path d='M3 8h11a3 3 0 1 0-3-3M3 12h15a3 3 0 1 1-3 3M3 16h7'/><g transform='translate(13 13) scale(.45)' stroke-width='3'><path d='M12 21c-5-3-7-8-5-13 2 1 4 3 5 5 1-2 3-4 5-5 2 5 0 10-5 13z'/></g>",
	"saignee": "<path d='M4 20c6-4 11-9 16-16'/><path d='M6 15l3 3M3 21l2-2'/><g transform='translate(13 13) scale(.45)' stroke-width='3'><path d='M12 3c4 5 6 8 6 11a6 6 0 0 1-12 0c0-3 2-6 6-11z'/></g>",
	"pluie_sang": "<path d='M12 3c4 5 6 8 6 11a6 6 0 0 1-12 0c0-3 2-6 6-11z'/><g transform='translate(13 1) scale(.45)' stroke-width='3'><path d='M7 17h10a4 4 0 0 0 .5-8 6 6 0 0 0-11.5 1.5A3.5 3.5 0 0 0 7 17z'/></g>",
	"fente_percante": "<path d='M5 19L20 4'/><path d='M5 15a3 3 0 0 0 4 4'/><path d='M3 21l2-2'/><g transform='translate(1 1) scale(.45)' stroke-width='3'><path d='M5 15l7-6 7 6M5 20l7-6 7 6'/></g>",
	"valse": "<path d='M12 21c-5-3-7-8-5-13 2 1 4 3 5 5 1-2 3-4 5-5 2 5 0 10-5 13z'/><g transform='translate(13 13) scale(.45)' stroke-width='3'><path d='M12 4a8 8 0 1 1-8 8'/><path d='M12 8a4 4 0 1 1-4 4'/><path d='M4 4v4h4'/></g>",
	"tranche_tonnerre": "<path d='M4 18c6 0 12-5 15-13'/><path d='M7 21c6-1 10-5 13-10'/><g transform='translate(13 13) scale(.45)' stroke-width='3'><path d='M13 2L5 14h6l-2 8 9-12h-6z'/></g>",
	"lames_orbitales": "<circle cx='12' cy='12' r='3'/><path d='M3 12a9 4 0 1 0 18 0 9 4 0 1 0-18 0'/><g transform='translate(13 13) scale(.45)' stroke-width='3'><path d='M5 19L17 7l2-4-4 2L3 17z'/><path d='M7 15l2 2'/></g>",
	"iaido": "<path d='M4 20c6-4 11-9 16-16'/><path d='M6 15l3 3M3 21l2-2'/><g transform='translate(13 13) scale(.45)' stroke-width='3'><path d='M12 21c-5-3-7-8-5-13 2 1 4 3 5 5 1-2 3-4 5-5 2 5 0 10-5 13z'/></g>",
	"riposte_parfaite": "<path d='M12 3l7 3v5c0 5-3 8.5-7 10-4-1.5-7-5-7-10V6z'/><g transform='translate(13 13) scale(.45)' stroke-width='3'><path d='M4 18c6 0 12-5 15-13'/><path d='M7 21c6-1 10-5 13-10'/></g>",
	"contre_attaque": "<path d='M12 3l7 3v5c0 5-3 8.5-7 10-4-1.5-7-5-7-10V6z'/><g transform='translate(13 13) scale(.45)' stroke-width='3'><path d='M4 4l12 12M20 4L8 16'/><path d='M14 18l4-4M10 18l-4-4M17 17l3 3M7 17l-3 3'/></g>",
	"compagnie_spectrale": "<path d='M4 8c0-3 4-4 8-4s8 1 8 4v3c0 5-4 9-8 9s-8-4-8-9z'/><path d='M7 11l3 1M17 11l-3 1M10 16h4'/><g transform='translate(13 13) scale(.45)' stroke-width='3'><path d='M4 4l12 12M20 4L8 16'/><path d='M14 18l4-4M10 18l-4-4M17 17l3 3M7 17l-3 3'/></g>",
	"moulinet": "<path d='M12 4a8 8 0 1 1-8 8'/><path d='M12 8a4 4 0 1 1-4 4'/><path d='M4 4v4h4'/><g transform='translate(13 13) scale(.45)' stroke-width='3'><path d='M4 20c6-4 11-9 16-16'/><path d='M6 15l3 3M3 21l2-2'/></g>",
	"fente": "<path d='M4 20L17 7'/><path d='M15 4l5 5'/><path d='M4 20l2.5-1L5 17.5z'/><path d='M19 15l2 2M17 18l1.5 1.5'/>",
	"tranche_orage": "<path d='M5 19L16 8'/><path d='M14 6l4 4'/><path d='M13 3l-2 4h3l-2 4'/><path d='M20 12l-2 3h2.5l-2 3'/>",
	"lames_miroirs": "<path d='M3 20L12 11M21 20l-9-9'/><path d='M10 9l2-6 2 6'/><path d='M12 11v10' stroke-dasharray='2 2'/><path d='M5 15l2 2M19 15l-2 2'/>",
	"mille_lames": "<path d='M4 20L14 10M8 20l9-9M12 20l8-8'/><path d='M12 8l2 2M15 9l2 2M18 10l2 2'/><path d='M3 4l5 5'/>",
	"brasier": "<path d='M4 21h16'/><path d='M7 21c-2-2-2-5 0-7 0 2 1 3 2 3 0-3 1-6 4-8 0 3 2 4 2 6 1-1 1.5-2 1.5-3 2 2 2.5 5.5.5 9'/><path d='M10.5 21c-1-1-1-2.5 0-3.5.5 1 1.5 1.5 2.5 1.5 0-1 .5-2 1.5-2.5.5 1.5.5 3-.5 4.5'/>",
	"terre_brulee": "<path d='M3 20h18'/><path d='M6 20c-1-2 0-3 1-4 0 1 1 1.5 1.5 2 0-2 1-3 1.5-4.5 1 1.5 2 3 2 4.5 1-1 1-2 1-3 1.5 1.5 2 3 1.5 5'/><path d='M4 17h2M18 17h2'/>",
	"eclat_givre": "<path d='M12 3l3 6-3 12-3-12z'/><path d='M9 9h6'/>",
	"hache_tournoyante": "<path d='M6 18L16 8'/><path d='M13 5c3-1 6 0 7 2-1 3-3 4-6 4z'/><path d='M4 9a8 8 0 0 1 4-5M20 15a8 8 0 0 1-4 5'/>",
	"bouclier_leve": "<path d='M12 3l7 3v6c0 4.5-3 7.5-7 9-4-1.5-7-4.5-7-9V6z'/>",
	"bouclier_arcanique": "<path d='M12 3l7 3v6c0 4.5-3 7.5-7 9-4-1.5-7-4.5-7-9V6z'/><path d='M12 8l3 4-3 4-3-4z'/>",
	"swords": "<path d='M4 3.5L15.5 15M13 17.5l4.5-4.5M15.5 15l4 4.5'/><path d='M20 3.5L8.5 15M11 17.5L6.5 13M8.5 15l-4 4.5'/>",
	"star_fill": "<path fill='#ffffff' d='M12 3l2.6 5.6 6 .7-4.5 4 1.3 6-5.4-3.2-5.4 3.2 1.3-6-4.5-4 6-.7z'/>",
	"rune": "<path d='M12 2l6 10-6 10-6-10z'/><path d='M12 7l3 5-3 5-3-5z'/>",
	"pause": "<path d='M9 5v14M15 5v14'/>",
	"play": "<path d='M7 4l12 8-12 8z'/>",
	"skull": "<path d='M12 3c-4.4 0-8 3.2-8 7.5 0 2.6 1.3 4.4 3 5.5V20h10v-4c1.7-1.1 3-2.9 3-5.5C20 6.2 16.4 3 12 3z'/><circle cx='9' cy='11' r='1.8'/><circle cx='15' cy='11' r='1.8'/><path d='M12 13.8l-1 2h2zM10 20v-2M14 20v-2'/>",
	"sound": "<path d='M4 9h4l5-4v14l-5-4H4z'/><path d='M16 9a4 4 0 0 1 0 6M18.5 6.5a7.5 7.5 0 0 1 0 11'/>",
	"check": "<path d='M4 12.5l5 5L20 6.5'/>",
	"back": "<path d='M15 5l-7 7 7 7'/>",
	"sacrifice_ames": "<path d='M4 20C8 8 14 4 20 4c-2 3-6 4-9 5'/><path d='M4 20l3-3'/><circle cx='15' cy='15' r='2'/><circle cx='19' cy='19' r='1.2'/><circle cx='11' cy='19' r='1.2'/>",
	"seve_vitale": "<path d='M12 3c3 4 6 7.5 6 11a6 6 0 0 1-12 0c0-3.5 3-7 6-11z'/><path d='M12 11v6M9 14h6'/>",
	"target": "<circle cx='12' cy='12' r='8'/><circle cx='12' cy='12' r='3.5'/><path d='M12 2v4M12 18v4M2 12h4M18 12h4'/>",
	"distorsion": "<circle cx='12' cy='13' r='7'/><path d='M12 9v4l3 2M9 3h6M12 3v3'/>",
	"dechirure": "<path d='M12 2l-2 6 3 2-3 4 2 3-2 5'/><path d='M7 5c-3 4-3 10 0 14M17 5c3 4 3 10 0 14'/>",
	"javelot_foudre": "<path d='M4 20L17 7'/><path d='M17 7l3-4-4 1.5'/><path d='M9 9l2 2-2 1 2 2'/>",
	"etincelle": "<path d='M12 4v4M12 16v4M4 12h4M16 12h4M7 7l2 2M15 15l2 2M17 7l-2 2M9 15l-2 2'/><circle cx='12' cy='12' r='1.5'/>",
	"sparkle": "<path d='M12 3v4M12 17v4M3 12h4M17 12h4M6 6l2.5 2.5M15.5 15.5L18 18M6 18l2.5-2.5M15.5 8.5L18 6'/>",
	"rage_primordiale": "<path d='M5 20c0-6 3-9 7-9s7 3 7 9'/><path d='M9 11L7 4l4 4 1-5 1 5 4-4-2 7'/><path d='M9 16h.01M15 16h.01'/>",
	"tir_precision": "<path d='M4 20L18 6'/><path d='M14 5h5v5'/><path d='M4 20l1-4 3 3z'/>",
	"constellation": "<circle cx='6' cy='7' r='1.4'/><circle cx='13' cy='4' r='1.4'/><circle cx='18' cy='10' r='1.4'/><circle cx='10' cy='14' r='1.4'/><circle cx='16' cy='19' r='1.4'/><path d='M7.2 6.5l4.6-2M14.2 5l2.8 4M16.9 11l-5.6 2.4M11 15.2l4 2.8'/>",
	"champion": "<path d='M12 3l7 3v6c0 4.5-3 7.5-7 9-4-1.5-7-4.5-7-9V6z'/><path d='M12 8v8M8.5 12h7'/>",
	"cercle_runique": "<circle cx='12' cy='12' r='9'/><circle cx='12' cy='12' r='5'/><path d='M12 3v4M12 17v4M3 12h4M17 12h4'/><path d='M11 11l2 2M13 11l-2 2'/>",
	"exorcisme": "<path d='M12 3v18M7 8h10'/><circle cx='12' cy='8' r='7'/><path d='M4 18l3-2M20 18l-3-2'/>",
}
static var _cache := {}


static func tex(nom: String, px: int = 48) -> Texture2D:
	var cle := "%s|%d" % [nom, px]
	if not _cache.has(cle):
		var img := Image.new()
		img.load_svg_from_string(TETE + str(FORMES.get(nom, FORMES["rune"])) + "</svg>", float(px) / 24.0)
		_cache[cle] = ImageTexture.create_from_image(img)
	return _cache[cle]
