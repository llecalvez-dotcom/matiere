extends RefCounted

# Historical reference bodies. Prehistoric observation has no recorded discoverer.
const NAMES=["Bennu · fragment observé", "(1) Cérès", "1P/Halley", "La Lune", "Mars", "GJ 1214 b", "Jupiter", "Proxima du Centaure", "Alpha Centauri B", "Le Soleil", "Rigel", "Sirius B", "PSR B1919+21", "Cygnus X-1", "M57 · Nébuleuse de la Lyre", "Alpha du Centaure", "M31 · Andromède", "Amas de la Vierge"]
const SECOND_GIANT="51 Pegasi b"
const C=preload("campaign.gd")
const HISTORY=["En 2019, OSIRIS-REx a observé des grains éjectés de Bennu. Certains sont restés temporairement en orbite, d’autres sont retombés ou se sont échappés.","Giuseppe Piazzi observa Cérès le 1er janvier 1801. Premier objet découvert dans la ceinture d’astéroïdes, il est désormais classé comme planète naine.","Edmond Halley prédit le retour de cette comète en 1705. Elle revint en 1758, confirmant la possibilité de prédire une orbite cométaire.","Visible depuis la Terre depuis la préhistoire, la Lune n’a pas de premier observateur connu.","Mars est observable à l’œil nu depuis la préhistoire. Sa teinte rouge provient des oxydes de fer présents en surface.","GJ 1214 b, annoncée en 2009, est une exoplanète de taille intermédiaire entre la Terre et Neptune.","Jupiter est visible à l’œil nu depuis l’Antiquité. En 1610, Galilée observa quatre satellites de la planète.","Proxima du Centaure fut identifiée en 1915 par Robert Innes. Elle est l’étoile connue la plus proche du Soleil.","Alpha Centauri B est une étoile de type K dans le système voisin d’Alpha du Centaure.","Le Soleil, connu depuis la préhistoire, est une étoile de type G qui fournit l’essentiel de l’énergie reçue par la Terre.","Rigel, visible à l’œil nu depuis l’Antiquité, est une supergéante bleue massive de la constellation d’Orion.","Sirius B fut observée pour la première fois en 1862 par Alvan Graham Clark. C’est une naine blanche.","En 1967, Jocelyn Bell Burnell détecta les impulsions régulières de la source aujourd’hui appelée PSR B1919+21, le premier pulsar identifié.","Cygnus X-1 est une source de rayons X découverte en 1964, devenue l’un des premiers trous noirs stellaires fortement établis.","Charles Messier repéra la nébuleuse de la Lyre le 31 janvier 1779. Antoine Darquier de Pellepoix l’observa quelques jours plus tard, et on lui a longtemps attribué la découverte.","Alpha du Centaure est un système de trois étoiles, dont Proxima, situé à un peu plus de quatre années-lumière.","La galaxie d’Andromède était connue de l’astronome Abd al-Rahman al-Sufi au Xe siècle. Sa nature extragalactique fut établie au XXe siècle.","L’amas de la Vierge est un ensemble voisin de galaxies, dont certaines furent cataloguées par Charles Messier au XVIIIe siècle."]

static func title(kind:int,slot:int)->String:
	if slot==0:return NAMES[kind]
	if kind==6 and slot==1:return SECOND_GIANT
	return ""

static func history(key:String)->String:
	if key==SECOND_GIANT:return "En 1995, Michel Mayor et Didier Queloz annoncèrent 51 Pegasi b, la première exoplanète confirmée autour d’une étoile semblable au Soleil. Des planètes de pulsar étaient déjà connues depuis 1992."
	var kind:=NAMES.find(key)
	return HISTORY[kind] if kind>=0 else ""

static func kind_of(key:String)->int:
	return 6 if key==SECOND_GIANT else NAMES.find(key)
