#!/usr/bin/env python3
"""Simulation déterministe de l'économie de MATIÈRE (prototype, sans graphismes)."""
from dataclasses import dataclass
from math import floor, log10
import csv
import argparse
import heapq
import json
from decimal import Decimal
from collections import deque
from pathlib import Path
from puzzle_campaign import PuzzleCampaign

STEP = 10.0  # secondes de jeu
BASE_TIMES = (50, 730, 2750, 2750)
CHAPTER_TIMES = (0, 2770, 2770, 2770, 2860, 2860, 2860, 2860, 2860)
PRESTIGE_COSTS = (5, 200, 700, 1500, 2600, 4000, 5700, 7800)
CHAPTER_WEIGHTS = (0.03, 0.07, 0.08, 0.08, 0.08, 0.10, 0.12, 0.14, 0.10)
CHAPTER_CAPS = (4, 8, 12, 16, 20, 24, 28, 32, 35)
MODULES = (
    'Collecteur initial', 'Condensation', 'Extraction rocheuse', 'Réseau de collecteurs',
    'Collecte cométaire', 'Extraction lunaire', 'Raffinage minéral', 'Industrie planétaire',
    'Compression atmosphérique', 'Programme de fusion', 'Réplicateurs stellaires', 'Collecte radiative',
    'Ingénierie solaire', 'Séries stellaires', 'Évolution stellaire', 'Assemblage des systèmes',
    'Fabrication en cohortes', 'Formation des résidus compacts', 'Accrétion contrôlée', 'Recyclage stellaire',
    'Collecte des nébuleuses', 'Chaînes interstellaires', 'Automatisation interstellaire', 'Production des amas stellaires',
    'Réplicateurs intergalactiques', 'Fabrication massive', 'Réseau de transfert', 'Assemblage des galaxies',
    'Raffinage galactique', 'Colonies de fabrication', 'Assemblage des amas', 'Générateurs cosmiques',
    'Collecte du gaz diffus', 'Construction universelle', 'Synthèse de l’univers',
)

@dataclass(frozen=True)
class Object:
    name: str
    target: int
    price: float
    seconds: float
    matter: float
    energy: float
    unlock: int
    mass: float = 0.0  # kg moyen représentatif (pour comptabiliser les nucléons)

    def __post_init__(self):
        object.__setattr__(self, "target", int(Decimal(str(self.target))))

# Prix en crédits de matière, pas en kg. Les résidus représentent le coût
# du programme d'évolution; leurs étoiles de remplacement sont incluses.
OBJECTS = (
    Object('Débris', 1e34, 1e3, 2, 2, 0, 1, 1e4),
    Object('Astéroïdes', 1e28, 1e5, 10, 250, 0, 3, 1e12),
    Object('Comètes', 1e33, 1e6, 15, 1500, 0, 5, 1e13),
    Object('Satellites', 1e23, 1e8, 30, 1e5, 0, 6, 1e20),
    Object('Planètes rocheuses', 6e21, 1e10, 60, 2e7, 1e5, 8, 3e24),
    Object('Sous-Neptunes', 3e21, 5e10, 60, 1e8, 5e5, 9, 3e25),
    Object('Planètes géantes', 1e21, 1e11, 90, 2e8, 1e6, 10, 3e26),
    Object('Naines rouges', 7.3e21, 1e12, 120, 0, 1e8, 10, 0.25*1.989e30),
    Object('Étoiles orangées', 1.3e21, 5e14, 120, 0, 2e9, 12, 0.75*1.989e30),
    Object('Étoiles solaires', 6e20, 1e15, 120, 0, 1e10, 13, 1.989e30),
    Object('Autres étoiles', 8e20, 1e16, 120, 0, 1e11, 14, 2*1.989e30),
    Object('Naines blanches', 1e21, 1e15, 10800, 0, 1e8, 15, 0.6*1.989e30),
    Object('Étoiles à neutrons', 1e19, 1e17, 1800, 0, 1e11, 18, 1.4*1.989e30),
    Object('Trous noirs stellaires', 4e19, 1e18, 1800, 0, 0, 19, 10*1.989e30),
    Object('Nébuleuses planétaires', 1e15, 1e20, 300, 1e11, 0, 21, 0.2*1.989e30),
)
NUCLEON_KG = 1.674e-27
NUCLEON_TARGET = 1e80
NUCLEONS_PER_CREDIT = 1e40  # programme de gaz diffus, déverrouillé au niveau 32
SYSTEM_TARGET, GALAXY_TARGET, CLUSTER_TARGET = 7*10**21, 2*10**12, 10**9
LANDMARKS = 23
LANDMARK_PRICE = 1e34  # par objet emblématique, uniquement dans le modèle macro

@dataclass(frozen=True)
class Profile:
    name: str
    activity: float
    puzzle_bonus: float
    extraction_share: float
    investment_share: float

PROFILES = (
    Profile('Optimisé', 1.20, 1.25, 0.35, 0.90),
    Profile('Standard', 1.00, 1.15, 0.25, 0.85),
    Profile('Contemplatif', 0.92, 1.05, 0.20, 0.82),
)

def base_rate(level):
    return 1.0 if level == 0 else 2.0 * 10**(0.95*(level-1))

def upgrade_cost(level):
    seconds = BASE_TIMES[level] if level < 4 else CHAPTER_TIMES[level//4]
    return base_rate(level) * 3**(level//4) * seconds

def prestige_points(total_produced):
    return floor(10 * max(0, log10(max(1, total_produced))-5)**2)

def slot_count(level, prestige):
    return max(1, floor(10**(1.05*max(0, level-1)) * min(10, prestige)))

def simulate(profile, snapshots=False, catalogue=None):
    elapsed = 0.0
    points = 0
    log = []
    timeline = []
    best_science = 0.0
    best_progress = 0.0
    workshop_rank = 0
    refining_rank = 0
    discoveries = {}
    campaign = PuzzleCampaign(catalogue, profile.name) if catalogue else None
    for run, cap in enumerate(CHAPTER_CAPS):
        start = elapsed
        level = 0
        credits = 0.0
        build_wallet = 0.0
        last_minute = deque(maxlen=int(60/STEP))
        invested = 0.0
        produced = 0.0
        counts = [0] * len(OBJECTS)
        pending = [0] * len(OBJECTS)
        ready_times = [[] for _ in OBJECTS]
        unlocked_landmarks = 0
        diffuse_nucleons = 0.0
        systems = galaxies = clusters = 0.0
        prestige = 3**run
        points_before = points
        # 10 secondes à chaque pas; objets en construction ne produisent pas.
        while True:
            if elapsed > 150*3600:
                raise RuntimeError(f'{profile.name}: budget temporel dépassé, niveau {level}, cycle {run+1}')
            elapsed += STEP
            solving = campaign.tick(run, level, STEP, elapsed) if campaign else False
            completed_step = [0]*len(OBJECTS)
            for i, queue in enumerate(ready_times):
                while queue and queue[0][0] <= elapsed:
                    _, quantity = heapq.heappop(queue)
                    counts[i] = min(OBJECTS[i].target, counts[i] + quantity)
                    discoveries.setdefault(OBJECTS[i].name, (elapsed/3600, run+1, level))
                    pending[i] -= quantity
                    completed_step[i] += quantity
                    # Récupération des couches éjectées et des supernovas.
                    if i == 11:
                        credits += quantity * 2e14
                    elif i in (12,13):
                        credits += quantity * 5e15
            # Groupe d'objets: le revenu est borné par la capacité de raffinage.
            # Les coefficients de profil représentent l'efficacité effective du joueur.
            central = base_rate(level) * prestige * profile.activity
            if solving and level == 0:
                central = 0.0  # aucun collecteur encore acheté; seuls les clics sont indisponibles
            elif solving and level == 1:
                central /= 2  # le premier collecteur continue pendant l'énigme
            if level >= 2:
                chapter = min(run,level//4)+1
                central *= campaign.multiplier(chapter) if campaign else profile.puzzle_bonus
            live_stars = sum(counts[7:11])
            systems = min(SYSTEM_TARGET, live_stars*7//10) if level >= 16 else 0
            galaxies = min(GALAXY_TARGET, live_stars//(5*10**9)) if level >= 28 else 0
            clusters = min(CLUSTER_TARGET, galaxies//2000) if level >= 31 else 0
            structure_bonus = (1 + 0.2*systems/SYSTEM_TARGET)*(1 + galaxies/GALAXY_TARGET)*(1 + 4*clusters/CLUSTER_TARGET)
            demand = central*0.01 if level >= 4 else 0.0
            energy = sum(count*obj.energy for count, obj in zip(counts, OBJECTS))*structure_bonus + demand*0.8
            # L’accrétion consomme de la matière uniquement si le réseau manque d’énergie.
            fuel_rate = min(counts[13]*1e9, max(0.0,demand-energy)/1000, central*0.03)
            energy += 1000*fuel_rate
            if demand:
                central *= min(1.0, energy/demand)
            harvested = sum(count*obj.matter for count, obj in zip(counts, OBJECTS))
            celestial = min(harvested*structure_bonus, central * profile.extraction_share*1.05**refining_rank)
            rate = central + celestial
            generated = rate*STEP
            produced += generated
            credits += generated-fuel_rate*STEP
            if level >= 1 and level < cap:
                build_wallet += (generated-fuel_rate*STEP)*(1-profile.investment_share)
            if level < cap and all(obj.unlock>level or counts[i]+pending[i] >= obj.target for i,obj in enumerate(OBJECTS)):
                build_wallet = 0.0
            # Dépenses: d'abord les paliers, puis la construction. Le surplus réservé
            # aux objets n'est pas perdu lorsqu'ils ne peuvent pas encore être achetés.
            while (level < cap and credits-build_wallet >= upgrade_cost(level)
                   and (not campaign or campaign.can_purchase(level+1))):
                cost = upgrade_cost(level)
                credits -= cost
                invested += cost
                level += 1
                if level == 10 and counts[7] + pending[7] == 0:
                    # Le programme de fusion inclut sa première naine rouge.
                    # Elle apparaît après le temps de formation normal du lot.
                    pending[7] += 1
                    heapq.heappush(ready_times[7], (elapsed+OBJECTS[7].seconds, 1))
            # Jauge de capacité commune aux commandes en cours. Les bâtiments accélèrent
            # la fabrication de 25% par niveau technologique jusqu'à x86,7.
            free_slots = max(0, floor(slot_count(level, prestige)*1.2**workshop_rank) - sum(pending))
            budget = min(credits, build_wallet) if level < cap else credits
            # Avant le dernier univers, construire le corps le plus avancé accessible
            # qui fournit de la matière, et une petite flotte d'étoiles quand possible.
            # Dernier univers: couvrir équitablement les catégories encore incomplètes.
            eligible = [i for i, obj in enumerate(OBJECTS) if obj.unlock <= level and counts[i]+pending[i] < obj.target]
            # Un programme de résidu stellaire nécessite d'abord une découverte
            # du type de progéniteur; les générations suivantes sont simulées en lots.
            if not (counts[8] or counts[9]):
                eligible = [i for i in eligible if i != 11]
            if not counts[10]:
                eligible = [i for i in eligible if i not in (12,13)]
            if not counts[11]:
                eligible = [i for i in eligible if i != 14]
            if run < 8:
                matter_eligible = [i for i in eligible if OBJECTS[i].matter > 0]
                energy_eligible = [i for i in eligible if OBJECTS[i].energy > 0 and OBJECTS[i].matter == 0]
                new_matter = [i for i in matter_eligible if not counts[i]+pending[i]]
                new_energy = [i for i in energy_eligible if not counts[i]+pending[i]]
                other = [i for i in eligible if not OBJECTS[i].matter and not OBJECTS[i].energy and not counts[i]+pending[i]]
                eligible = ((new_matter[:1] or matter_eligible[-1:]) +
                            (new_energy[:1] or energy_eligible[-1:]) + other[:1])
            # Ne pas réserver une enveloppe gigantesque aux premiers types si les catégories
            # avancées restent verrouillées. Quand le dernier palier est atteint, tout est disponible.
            reserve = 0.0
            if run == 8 and level == cap:
                reserve = budget*0.55
            build_budget = budget - reserve
            for rank, i in enumerate(eligible):
                obj = OBJECTS[i]
                allocation = build_budget/max(1, len(eligible)-rank)
                quantity = min(floor(allocation/obj.price), floor(free_slots), floor(max(0, obj.target-counts[i]-pending[i])))
                if quantity <= 0:
                    continue
                cost = quantity*obj.price
                credits -= cost
                build_wallet = max(0.0, build_wallet-cost)
                build_budget -= cost
                free_slots -= quantity
                pending[i] += quantity
                speed = 1.25**min(20, level)
                # Quantités regroupées en cohortes; un événement par pas de temps.
                heapq.heappush(ready_times[i], (elapsed+max(STEP, obj.seconds/speed), quantity))
            if run == 8 and level == cap:
                # Structuration hiérarchique des étoiles existantes, sans double comptage.
                live_stars = sum(counts[7:11])
                systems = min(SYSTEM_TARGET, live_stars*7//10)
                galaxies = min(GALAXY_TARGET, live_stars//(5*10**9))
                clusters = min(CLUSTER_TARGET, galaxies//2000)
                # Chaque crédit de cette phase rassemble 10^40 nucléons diffus.
                bound_nucleons = sum(count*obj.mass/NUCLEON_KG for count, obj in zip(counts, OBJECTS))
                missing = max(0.0, NUCLEON_TARGET-bound_nucleons-diffuse_nucleons)
                gas_cost = min(credits, reserve, missing/NUCLEONS_PER_CREDIT)
                diffuse_nucleons += gas_cost*NUCLEONS_PER_CREDIT
                credits -= gas_cost
                # Les objets emblématiques sont une série de programmes distincts;
                # ils sont inclus dans la population astronomique, sans ajouter artificiellement de matière.
                if unlocked_landmarks < LANDMARKS:
                    buy = min(LANDMARKS-unlocked_landmarks, floor(credits/LANDMARK_PRICE))
                    credits -= buy*LANDMARK_PRICE
                    unlocked_landmarks += buy
            bound_nucleons = sum(count*obj.mass/NUCLEON_KG for count, obj in zip(counts, OBJECTS))
            # Affichage global: 80% pour les paliers de campagne, 15% pour la
            # meilleure reconstruction scientifique, 5% pour les objets emblématiques.
            ratios = [min(1.0, log10(1+count)/log10(1+obj.target)) for count,obj in zip(counts,OBJECTS)]
            ratios += [min(1.0, log10(1+bound_nucleons+diffuse_nucleons)/80),
                       log10(1+systems)/log10(1+SYSTEM_TARGET),
                       log10(1+galaxies)/log10(1+GALAXY_TARGET),
                       log10(1+clusters)/log10(1+CLUSTER_TARGET)]
            science = sum(ratios)/len(ratios)
            best_science = max(best_science, science)
            previous_cap = CHAPTER_CAPS[run-1] if run else 0
            frontier = max(0,level-previous_cap)/(cap-previous_cap)
            tech_progress = sum(CHAPTER_WEIGHTS[:run]) + CHAPTER_WEIGHTS[run]*frontier
            progress = 100*(tech_progress + 0.15*best_science**1.5 + 0.05*unlocked_landmarks/LANDMARKS)
            if produced > 0:
                progress = max(1e-7,progress)
            best_progress = max(best_progress, min(99.9999999, progress))
            last_minute.append(completed_step)
            created_per_minute = [sum(step[i] for step in last_minute) for i in range(len(OBJECTS))]
            if snapshots and (int(elapsed)%900 == 0 or elapsed==STEP):
                timeline.append((profile.name, elapsed/3600, run+1, level, rate*60, (rate-fuel_rate)*60, energy*60, best_progress,*created_per_minute))
            if run < 8 and level == cap and (not campaign or campaign.finished_planned(run+1)):
                gain = prestige_points(produced)
                if gain + points < PRESTIGE_COSTS[run]:
                    continue
                points += gain-PRESTIGE_COSTS[run]
                branch_cost = max(1, floor(PRESTIGE_COSTS[run]*0.08))
                spent = PRESTIGE_COSTS[run]
                if points >= branch_cost:
                    points -= branch_cost
                    workshop_rank += 1
                    spent += branch_cost
                if points >= branch_cost:
                    points -= branch_cost
                    refining_rank += 1
                    spent += branch_cost
                log.append((profile.name, run+1, (elapsed-start)/3600, elapsed/3600, level, produced, gain, spent, points, prestige*3, rate*60, best_progress,workshop_rank,refining_rank))
                break
            if run == 8 and level == cap:
                complete = all(c == obj.target for c,obj in zip(counts,OBJECTS))
                complete = complete and systems == SYSTEM_TARGET and galaxies == GALAXY_TARGET and clusters == CLUSTER_TARGET
                complete = complete and bound_nucleons+diffuse_nucleons >= NUCLEON_TARGET*(1-1e-12) and unlocked_landmarks == LANDMARKS
                if complete and (not campaign or campaign.finished_planned(run+1)):
                    best_progress = 100.0
                    log.append((profile.name, 9, (elapsed-start)/3600, elapsed/3600, level, produced, 0, 0, points, prestige, rate*60, 100.0,workshop_rank,refining_rank))
                    timeline.append((profile.name, elapsed/3600, run+1, level, rate*60, (rate-fuel_rate)*60, energy*60, 100.0,*created_per_minute))
                    final = [(obj.name, obj.target, count, 100*count/obj.target) for obj,count in zip(OBJECTS,counts)]
                    final += [('Nucléons équivalents', NUCLEON_TARGET, bound_nucleons+diffuse_nucleons, 100*(bound_nucleons+diffuse_nucleons)/NUCLEON_TARGET), ('Systèmes',SYSTEM_TARGET,systems,100*systems/SYSTEM_TARGET),('Galaxies',GALAXY_TARGET,galaxies,100*galaxies/GALAXY_TARGET),('Amas de galaxies',CLUSTER_TARGET,clusters,100*clusters/CLUSTER_TARGET),('Objets emblématiques',LANDMARKS,unlocked_landmarks,100*unlocked_landmarks/LANDMARKS)]
                    return log,timeline,final,discoveries,campaign
    raise RuntimeError('campagne incomplète')


def write_csv(path, header, rows):
    with open(path,'w',encoding='utf-8-sig',newline='') as f:
        writer=csv.writer(f, delimiter=';')
        writer.writerow(header)
        writer.writerows(rows)

def main():
    global STEP
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--output', type=Path, default=Path('.'))
    parser.add_argument('--step', type=float, default=STEP, choices=(5,10,20,60), help='pas de simulation en secondes')
    parser.add_argument('--catalogue', type=Path, help='catalogue JSON des énigmes pour simuler leurs déblocages et durées')
    args=parser.parse_args()
    STEP=args.step
    args.output.mkdir(parents=True,exist_ok=True)
    catalogue = json.loads(args.catalogue.read_text(encoding='utf-8')) if args.catalogue else None
    logs,timelines,finals,discovery_rows,puzzle_rows,puzzle_summary=[],[],[],[],[],[]
    for profile in PROFILES:
        log,timeline,final,discoveries,campaign=simulate(profile,True,catalogue)
        discovery_rows.extend((profile.name, name, *values) for name,values in discoveries.items())
        if campaign:
            puzzle_rows.extend((profile.name, pid, chapter, when/3600, knowledge, bonus) for pid,chapter,when,knowledge,bonus in campaign.arrivals)
            puzzle_summary.append((profile.name,len(campaign.solved),sum(campaign.points.values()),campaign.elapsed_solution_time/60))
            assert all(p['id'] in campaign.solved for p in campaign.puzzles if p['mandatory'])
        logs+=log; timelines+=timeline
        finals += [(profile.name,*row) for row in final]
        assert len(log) == 9 and all(quantity >= target*(1-1e-12) for _,target,quantity,_ in final)
        assert log[-1][11] == 100.0 and all(row[8] >= 0 for row in log)
        print(profile.name, f'{log[-1][3]:.2f} h', [round(r[3],2) for r in log])
    write_csv(args.output/'resultats_big_bang.csv', ['Profil','Cycle','Durée (h)','Temps cumulé (h)','Niveau','Matière produite','Points gagnés','Points dépensés','Points restants','Multiplicateur suivant','Matière/min','Progression (%)','Rang atelier','Rang raffinage'],logs)
    write_csv(args.output/'courbe_progression.csv',['Profil','Temps (h)','Cycle','Niveau','Matière brute/min','Matière nette/min','Énergie/min','Progression (%)',*[f'{obj.name}/min' for obj in OBJECTS]],timelines)
    write_csv(args.output/'validation_objectifs.csv',['Profil','Objet','Objectif','Quantité finale','Achèvement (%)'],finals)
    write_csv(args.output/'decouvertes.csv',['Profil','Objet','Première création (h)','Cycle','Niveau'],discovery_rows)
    if catalogue:
        write_csv(args.output/'resolution_enigmes.csv',['Profil','ID','Chapitre','Temps de jeu (h)','Connaissance gagnée','Bonus du chapitre'],puzzle_rows)
        write_csv(args.output/'bilan_enigmes.csv',['Profil','Énigmes résolues','Connaissances','Minutes de résolution incluses'],puzzle_summary)
    write_csv(args.output/'paliers_economie.csv',['Niveau actuel','Niveau suivant','Amélioration','Production avant/s','Production après/s','Coût palier','Big Bang requis'],[(i,i+1,MODULES[i],base_rate(i),base_rate(i+1),upgrade_cost(i),i//4) for i in range(35)])

if __name__=='__main__':
    main()
