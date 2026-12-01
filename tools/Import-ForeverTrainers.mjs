import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

const [input, revision, targetBuild] = process.argv.slice(2);
if (!input || !/^[a-f0-9]{40}$/.test(revision ?? '') || !/^\d{5}$/.test(targetBuild ?? '')) {
    throw new Error('Usage: node tools/Import-ForeverTrainers.mjs <Efficient Games checkout or local dataset folder> <source commit> <client build>');
}
const read = file => JSON.parse(readFileSync(file, 'utf8'));
const upstream = existsSync(join(input, 'data', 'index.json'));
const index = read(join(input, upstream ? 'data/index.json' : 'index.json')).products.wowf;
const ranks = {
    129: [3273, 3274], 164: [2018, 3100, 3538, 9785],
    165: [2108, 3104, 3811, 10662], 171: [2259, 3101, 3464, 11611],
    182: [2366, 2368, 3570, 11993], 185: [2550, 3102],
    186: [2575, 2576, 3564, 10248], 197: [3908, 3909, 3910, 12180],
    202: [4036, 4037, 4038, 12656], 333: [7411, 7412, 7413],
    356: [7620, 7731], 393: [8613, 8617, 8618, 10768],
};
const rankSkills = [0, 50, 125, 200];
const rankLevels = [1, 10, 20, 35];
const existingRankRows = readFileSync('src/Data/TrainerLocations.lua', 'utf8');
const rankSpells = {};
const rankKeys = new Map();
for (const [profession, spells] of Object.entries(ranks)) {
    rankSpells[profession] = {};
    for (const [i, spell] of spells.entries()) {
        const fromCap = i * 75;
        rankSpells[profession][fromCap] = spell;
        const hasReference = new RegExp(`profession=${profession},fromCap=${fromCap},toCap=${fromCap + 75},[^\\n]*level=${rankLevels[i]}`).test(existingRankRows);
        rankKeys.set(spell, { profession: +profession, fromCap, toCap: fromCap + 75, skill: rankSkills[i], level: hasReference ? rankLevels[i] : undefined });
    }
}

const builds = [], missingBuilds = [];
const npcs = {};
const seenRanks = new Set();
const usableSides = new Set(['Alliance', 'Horde']);
const file = (version, build, kind) => join(input, upstream ? `data/wowf/${version}/${kind}.json` : `${build}-${kind}.json`);
function dataset(version, build, kind) {
    const path = file(version, build, kind);
    if (!existsSync(path)) return;
    const exported = read(path);
    const meta = exported.meta;
    if (meta.product !== 'wowf' || meta.clientBuild !== version || meta.dataset !== kind || meta.schemaVersion !== 1) {
        throw new Error(`Unexpected dataset identity or schema: ${path}`);
    }
    return exported;
}
for (const [version, entries] of Object.entries(index).sort(([a], [b]) => Number(a.split('.').at(-1)) - Number(b.split('.').at(-1)))) {
    const build = +version.split('.').at(-1);
    if (build > +targetBuild) continue;
    const observations = entries.trainers && dataset(version, build, 'trainers');
    const locations = entries.npcs && dataset(version, build, 'npcs');
    for (const [id, npc] of Object.entries(locations?.npcs ?? {})) {
        if (usableSides.has(npc.side)) {
            const row = npcs[id] ??= { sides: new Set(), positions: {}, offers: {} };
            row.sides.add(npc.side);
        }
    }
    if (!entries.trainers) continue;
    if (!observations) {
        missingBuilds.push(build);
        continue;
    }
    builds.push(build);
    for (const [id, trainer] of Object.entries(observations.trainers)) {
        if (trainer.trainerType !== 2) continue;
        const row = npcs[id] ??= { sides: new Set(), positions: {}, offers: {} };
        row.name = trainer.name;
        const visitedMaps = new Set();
        for (const point of trainer.positions ?? []) {
            const {uiMap, mapX, mapY, instance, worldX, worldY} = point;
            if (!Number.isInteger(uiMap) || uiMap < 1 || ![mapX, mapY].every(value => Number.isFinite(value) && value >= 0 && value <= 1)) continue;
            if (visitedMaps.has(uiMap)) continue;
            visitedMaps.add(uiMap);
            row.positions[uiMap] = {map:uiMap, x:Math.round(mapX * 10000) / 100, y:Math.round(mapY * 10000) / 100, instance, worldX, worldY, build};
        }
        for (const [serviceID, service] of Object.entries(trainer.services ?? {})) {
            if (!/^\d+$/.test(serviceID)) throw new Error(`Invalid service ID: ${serviceID}`);
            const {spellId, name, skill, skillRank, level, step, profession, category, costs, bartered, rankText, sources, abilities} = service;
            const previous = row.offers[serviceID];
            const rank = rankKeys.get(spellId);
            if (rank) seenRanks.add(spellId);
            row.offers[serviceID] = {spellId, name, skill, skillRank, level:level || previous?.level || 0,
                step, profession, category, costs, bartered, rankText, sources, abilities,
                ...rank && {rank}, builds:[...(previous?.builds ?? []), build]};
        }
    }
}
if (!builds.includes(+targetBuild)) throw new Error('Target build has no trainer export.');
for (const [profession, spells] of Object.entries(rankSpells)) {
    for (const [cap, spell] of Object.entries(spells)) {
        if (!seenRanks.has(spell)) throw new Error(`Unobserved rank mapping: ${profession}/${cap}/${spell}`);
    }
}
const trainers = Object.fromEntries(Object.entries(npcs).filter(([, row]) => row.name).map(([id, row]) =>
    [id, { name:row.name, side:row.sides.size === 1 ? [...row.sides][0] : undefined, positions:Object.values(row.positions), offers:row.offers }]));

function lua(value) {
    if (value === undefined || value === null) return 'nil';
    if (typeof value === 'string') return JSON.stringify(value).replace(/\\u00([0-9a-f]{2})/g, (_,hex) => '\\' + parseInt(hex,16).toString().padStart(3,'0'));
    if (typeof value !== 'object') return String(value);
    if (Array.isArray(value)) return '{' + value.map(lua).join(',') + '}';
    return '{' + Object.entries(value).filter(([, val]) => val !== undefined).map(([key,val]) =>
        (/^[a-zA-Z_]\w*$/.test(key) ? key : /^\d+$/.test(key) ? `[${key}]` : `[${lua(key)}]`) + '=' + lua(val)).join(',') + '}';
}
const attribution = 'Data from Efficient Games (https://efficient.games), licensed under CC BY 4.0.';
const lines = ['-- Generated by tools/Import-ForeverTrainers.mjs. Do not edit by hand.',
    `-- ${attribution}`, '-- https://creativecommons.org/licenses/by/4.0/',
    `-- Derived and reorganized from https://github.com/JIVESCORP/eg-link-output-wowf/tree/${revision}`,
    'local _,app=...', `app.foreverTrainerBuild=${targetBuild}`, `app.routeRankSpells=${lua(rankSpells)}`, 'app.foreverTrainers={'];
for (const [id, row] of Object.entries(trainers)) {
    const {offers, ...location} = row;
    lines.push(` [${id}]=${lua(location).slice(0,-1)},offers={`);
    for (const [service, offer] of Object.entries(offers)) lines.push(`  [${service}]=${lua(offer)},`);
    lines.push(' }},');
}
lines.push('}', '');
writeFileSync('src/Data/ForeverTrainers.lua', lines.join('\n'));

const trainerFor = new Map();
for (const [npcID, trainer] of Object.entries(trainers)) {
    for (const offer of Object.values(trainer.offers)) {
        const rows = trainerFor.get(offer.spellId) ?? [];
        rows.push({npcID:+npcID, side:trainer.side, mapped:trainer.positions.length > 0, targetBuild:offer.builds.includes(+targetBuild)});
        trainerFor.set(offer.spellId, rows);
    }
}
function coverage(spell) {
    const rows = trainerFor.get(+spell) ?? [];
    return Object.fromEntries([...usableSides].map(side => [side, rows.filter(row => row.side === side && row.mapped).map(row => row.npcID)]));
}
const rankCoverage = Object.fromEntries([...rankKeys].sort(([a],[b]) => a-b).map(([spell, rank]) => [spell, {...rank, trainers:coverage(spell)}]));
const rankGaps = [];
for (const [profession, spells] of Object.entries(ranks)) {
    for (let fromCap = 75; fromCap < 300; fromCap += 75) {
        if (spells[fromCap/75]) continue;
        const book = existingRankRows.match(new RegExp(`profession=${profession},fromCap=${fromCap},[^\\n]*book=(\\d+)`));
        const alternative = book ? {book:+book[1]} : profession === '185' && fromCap === 225 ? {quest:6610}
            : profession === '356' && fromCap === 150 ? {book:16083} : {};
        rankGaps.push({profession:+profession, fromCap, toCap:fromCap+75, ...alternative});
    }
}
const catalog = readFileSync('src/Data/Catalog.lua', 'utf8');
const recipeCoverage = {};
for (const match of catalog.matchAll(/\[(\d+)\]=\{\["example"\][^\n]*?(?=,\[\d+\]=\{\["example"\]|\n|$)/g)) {
    if (/\["sources"\]=\{[^}]*"trainer"/.test(match[0])) recipeCoverage[match[1]] = coverage(match[1]);
}
if (Object.keys(recipeCoverage).length < 100) throw new Error('Catalog format changed; cannot report trainer coverage.');
const report = {revision, targetBuild:+targetBuild, attribution, builds, missingBuilds,
    trainerCount:Object.keys(trainers).length, offerCount:Object.values(trainers).reduce((sum, trainer) => sum + Object.keys(trainer.offers).length, 0),
    unmappedTrainerIDs:Object.keys(trainers).filter(id => !trainers[id].positions.length).map(Number),
    trainerIDsWithoutVerifiedFaction:Object.keys(trainers).filter(id => !trainers[id].side).map(Number),
    rankCoverage, rankGaps, recipeCoverage,
    scope:'Only the imported observations. Empty arrays are evidence gaps, not proof of absence. Rank-book and quest paths are outside trainer coverage.'};
writeFileSync('docs/evidence/forever-trainer-coverage.json', JSON.stringify(report,null,2) + '\n');
console.log(`${report.trainerCount} profession NPCs, ${report.offerCount} NPC/service pairs. ${builds.length} trainer exports; missing: ${missingBuilds.join(', ') || 'none'}.`);
