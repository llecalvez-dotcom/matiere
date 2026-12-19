#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Vérification de la structure du catalogue et de solutions combinatoires choisies."""
from collections import Counter
from itertools import combinations, product
from pathlib import Path
from math import lcm
import json

ROOT=Path(__file__).resolve().parents[1]

def feasible_best(items, budget, min_count=0, max_count=None, predicate=lambda quantities: True):
    solutions=[]
    for q in product(*(range(limit+1) for _,_,limit in items)):
        count=sum(q)
        cost=sum(c*n for (c,_,_),n in zip(items,q))
        value=sum(v*n for (_,v,_),n in zip(items,q))
        if count >= min_count and (max_count is None or count <= max_count) and cost <= budget and predicate(q):
            solutions.append((value,cost,q))
    best=max(s[0] for s in solutions)
    return [s for s in solutions if s[0]==best]


def tree_optimum(nodes, edges):
    viable=[]
    for chosen in combinations(edges,len(nodes)-1):
        reached={nodes[0]}
        while True:
            new=set(reached)
            for a,b,_ in chosen:
                if a in reached or b in reached:
                    new.update((a,b))
            if new==reached:
                break
            reached=new
        if len(reached)==len(nodes):
            viable.append((sum(e[2] for e in chosen),frozenset((e[0],e[1]) for e in chosen)))
    best=min(v[0] for v in viable)
    return [v for v in viable if v[0]==best]


def catalogue_checks():
    catalogue=json.loads((ROOT/'design/puzzles.json').read_text(encoding='utf-8'))
    puzzles=catalogue['puzzles']
    assert len(puzzles)==72
    assert len({p['id'] for p in puzzles})==72
    assert sum(p['mandatory'] for p in puzzles)==9
    assert sum(p['knowledge_points'] for p in puzzles)==162
    assert all(p['timer_seconds'] is None for p in puzzles)
    assert all(p['knowledge_points']==p['difficulty'] for p in puzzles)
    assert all(p['source_key'] in catalogue['source_links'] for p in puzzles)
    for chapter in catalogue['chapters']:
        group=[p for p in puzzles if p['chapter']==chapter['id']]
        assert len(group)==8
        assert Counter(p['difficulty'] for p in group)=={1:2,2:3,3:2,4:1}
        assert sum(p['knowledge_points'] for p in group)==18
        mandatory=[p for p in group if p['mandatory']]
        assert len(mandatory)==1
        assert mandatory[0]['unlock_level']==chapter['final_technology_level']-1
        assert mandatory[0]['required_for_level']==chapter['final_technology_level']
        assert all(p['required_big_bangs']==chapter['required_big_bangs'] for p in group)
    print('Catalogue : 72 énigmes, 9 protocoles, 162 K, 9 chapitres valides.')


def fixed_puzzle_checks():
    assert feasible_best([(3,4,2),(5,7,2),(6,10,1),(8,13,1)],17)==[(27,17,(1,0,1,1))]
    assert feasible_best([(4,8,1),(5,11,1),(6,13,1),(3,6,1),(7,16,1),(8,17,1)],17)==[(37,17,(1,0,1,0,1,0))]
    assert feasible_best([(6,9,2),(8,13,2),(10,15,2)],20)==[(31,20,(2,1,0))]
    assert feasible_best([(6,13,1),(5,11,1),(4,9,1),(3,5,1)],14)==[(29,14,(1,1,0,1))]
    assert feasible_best([(4,9,1),(5,12,1),(7,17,1),(8,18,1),(6,14,1),(3,5,1)],20,3,3,lambda q:q[1] or q[3])==[(47,20,(0,1,1,1,0,0))]
    loads=(6,5,4,3);values=(8,7,6,5)
    assignments=[(sum(v for v,k in zip(values,q) if k),q) for q in product((0,1,2),repeat=4)
                 if sum(v for v,k in zip(loads,q) if k==1)<=9 and sum(v for v,k in zip(loads,q) if k==2)<=7]
    assert max(a[0] for a in assignments)==21
    accretion=[(2,2),(4,3),(8,5),(5,4),(7,6)]
    eligible=[(sum(c*n for (_,c),n in zip(accretion,q)),sum(e*n for(e,_),n in zip(accretion,q)),q) for q in product((0,1),repeat=5) if sum(e*n for(e,_),n in zip(accretion,q))>=12]
    cost=min(a[0] for a in eligible)
    assert [a for a in eligible if a[0]==cost]==[(8,12,(0,1,1,0,0))]
    filters=[('A','yo',3),('B','yd',4),('C','yh',4),('D','od',3),('E','dh',2),('F','oh',5)]
    valid=[]
    for n in range(1,7):
        for combo in combinations(filters,n):
            coverage=Counter(''.join(f[1] for f in combo))
            if all(coverage[component]>=2 for component in 'yodh'):
                valid.append((sum(f[2] for f in combo),''.join(f[0] for f in combo)))
    assert [v for v in valid if v[0]==min(x[0] for x in valid)]==[(12,'ACDE')]
    e64=[('A','B',4),('A','C',2),('A','D',7),('B','C',3),('B','D',5),('C','E',6),('D','E',1),('D','F',4),('E','F',2),('B','F',8)]
    trees=tree_optimum('ABCDEF',e64)
    assert trees==[(13,frozenset({('D','E'),('A','C'),('E','F'),('B','C'),('B','D')}))]
    assert lcm(12,9)==36
    print('Solutions combinatoires de référence : 10 vérifications réussies.')


def offline_examples():
    atoms=[(1,0,1),(1,2,1),(2,2,2),(1,1,0),(3,3,3)]
    candidates=[(i,j) for i,j in combinations(range(len(atoms)),2)
                if atoms[i][0]==atoms[j][0] and atoms[i][0]==atoms[i][2] and atoms[j][0]==atoms[j][2] and atoms[i][1]+atoms[j][1]==2]
    assert candidates==[(0,1)]
    edges={tuple(pair):cost for pair,cost in [('AB',2),('AC',5),('BC',1),('BD',5),('CD',2),('DE',1),('CE',5)]}
    paths=[]
    def walk(path,cost):
        if path[-1]=='E':
            paths.append((cost, path)); return
        for pair,weight in edges.items():
            if path[-1] in pair:
                next_node=pair[1] if pair[0]==path[-1] else pair[0]
                if next_node not in path:
                    walk(path+next_node,cost+weight)
    walk('A',0)
    assert [p for p in paths if p[0]==min(c for c,_ in paths)]==[(6,'ABCDE')]
    assert [int((36/r)**.5) for r in (1,4,9)]==[6,3,2]
    motifs=[[4,8,12],[3,9,14],[6,10,16]];observed={6,12,18,25}
    matches=[(i,factor) for i,pattern in enumerate(motifs) for factor in (.5,1,1.5,2) if set(v*factor for v in pattern)<=observed]
    assert matches==[(0,1.5)]
    assert lcm(4,6)==12
    assert feasible_best([(2,4,1),(3,7,1),(4,9,1),(5,12,1),(6,13,1)],9,2,2)==[(21,9,(0,0,1,1,0))]
    assert 8*1/(3+1)==2
    e08=[('A','B',5),('A','C',2),('A','D',7),('B','C',3),('B','D',6),('C','D',4)]
    assert tree_optimum('ABCD',e08)==[(9,frozenset({('A','C'),('B','C'),('C','D')}))]
    assert 8+7+6-2-1-2+1==17
    print('Défis hors ligne : les 9 instances d’exemple sont vérifiées.')

if __name__=='__main__':
    catalogue_checks()
    fixed_puzzle_checks()
    offline_examples()
