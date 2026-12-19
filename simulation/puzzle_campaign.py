# -*- coding: utf-8 -*-
"""Plan de résolution déterministe pour vérifier le temps de campagne V0.3."""
from collections import defaultdict


class PuzzleCampaign:
    def __init__(self, catalogue, profile):
        self.puzzles = catalogue['puzzles']
        self.thresholds = catalogue['knowledge_multipliers']
        self.profile = profile
        self.solved = set()
        self.points = defaultdict(int)
        self.active = None
        self.remaining = 0.0
        self.elapsed_solution_time = 0.0
        self.arrivals = []
        self.time_multiplier = {'Optimisé': 0.75, 'Standard': 1.0, 'Contemplatif': 1.25}[profile]
        self.planned = set()
        for chapter in range(1, 10):
            group = [p for p in self.puzzles if p['chapter'] == chapter]
            if profile == 'Optimisé':
                self.planned.update(p['id'] for p in group)
            else:
                threshold = 6 if profile == 'Standard' else 2
                points = 0
                for puzzle in group:
                    if points >= threshold:
                        break
                    self.planned.add(puzzle['id'])
                    points += puzzle['knowledge_points']
                self.planned.update(p['id'] for p in group if p['mandatory'])
        self.puzzle_by_id = {p['id']: p for p in self.puzzles}

    def tick(self, universe_index, level, seconds, now):
        """Solve during the production tick, with one active puzzle at most."""
        time_left = seconds
        used = False
        while time_left > 0:
            if self.active is None:
                eligible = [p for p in self.puzzles if p['id'] in self.planned and p['id'] not in self.solved
                            and p['required_big_bangs'] <= universe_index and p['unlock_level'] <= level]
                if not eligible:
                    break
                # Mandatory gates first once available; otherwise the oldest discovery.
                self.active = min(eligible, key=lambda p: (not p['mandatory'], p['id']))
                self.remaining = self.active['estimated_seconds'] * self.time_multiplier
            duration = min(time_left, self.remaining)
            time_left -= duration
            self.remaining -= duration
            self.elapsed_solution_time += duration
            used = True
            if self.remaining <= 0:
                p = self.active
                self.solved.add(p['id'])
                self.points[p['chapter']] += p['knowledge_points']
                self.arrivals.append((p['id'], p['chapter'], now-time_left, p['knowledge_points'], self.multiplier(p['chapter'])))
                self.active = None
        return used

    def multiplier(self, chapter):
        return max(r['multiplier'] for r in self.thresholds if self.points[chapter] >= r['points'])

    def can_purchase(self, target_level):
        return all(p['id'] in self.solved for p in self.puzzles if p['required_for_level'] == target_level)

    def finished_planned(self, chapter):
        return all(p['id'] in self.solved for p in self.puzzles if p['chapter'] == chapter and p['id'] in self.planned)
