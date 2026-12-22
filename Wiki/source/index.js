'use strict'
const $=s=>document.querySelector(s), esc=s=>String(s??'').replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;').replaceAll('"','&quot;')
const fmt=n=>Number(n.toFixed(3)).toLocaleString('en-US',{maximumFractionDigits:3})
const clean=s=>String(s).toLowerCase().normalize('NFD').replace(/[\u0300-\u036f'’]/g,'').replace(/[^a-z0-9%+]+/g,' ').trim()
const cats={
 guides:['Start here','Modes, controls, progression and combat rules.'],
 birds:['Characters','Choose a bird to see its starting stats and lifetime unlock goal.'],
 items:['Items','One copy per item. Select a piece for interactions or use + to add it to your build.'],
 sets:['Item sets','Count different active pieces. Bonuses start at three and stack through the last compatible piece.'],
 patrons:['Patrons','Nine gods. Four commitments per run. Browse their gifts, legendary seals and alliances.'],
 techniques:['Trigger abilities','Roguelike tap abilities. Pick one per trigger. Each page also covers its Descent variant.'],
 boons:['Patron boons','All seven gifts from each patron, including the two trigger slots.'],
 duos:['Duo boons','Commit to both named gods for a chance to see their combined effect.'],
 heirlooms:['Heirlooms','Equip one at a display. Use P / LB in regular combat or P / A in Pilgrimage.'],
 events:['Stage events','One possible event per wave stage. Browse durations, rewards and hazards.'],
 bosses:['Bosses','Phase thresholds, move previews and counters. Includes the God Gauntlet.'],
 enemies:['Enemies','Wave troops, statues and special encounters. Enemy values are base stats.'],
 rooms:['Descent rooms','Gate choices, combat conditions, rewards and trades.'],
 mutations:['Armory mutations','Descent weapon changes, organized by the move they modify.'],
 weapons:['Pilgrimage weapons','Gear, stamina, roll timing and move-by-move attack data.']
}
const pages={},groups=Object.fromEntries(Object.keys(cats).map(c=>[c,[]]))
const filters=['Attack','LT · I','RT · O','Dash','Passive','Passive','Legendary']
const give=(cat,id,title,tag,desc,extra={})=>{
 const a={id,title,cat,tag,desc,color:'e3b86b',parts:[],links:[],...extra}
 if(pages[id])throw Error('Repeated page '+id)
 pages[id]=a; groups[cat].push(a);return a
}
for(const [id,name,type,intro,parts,links] of guides)give('guides',id,name,type,intro,{parts,links})
const allItems=Object.fromEntries(D.items.map(x=>[x.id,x]))
const getSet=i=>D.items.filter(x=>x.set===i)
const baseStats={0:{damage:.75},1:{push:25},2:{thorns:.75},3:{move:4},4:{crit:3},5:{luck:12},6:{dashCount:1},7:{dash:8},9:{regen_pct:1},11:{crit_damage:25,crit:1},12:{drain:5},13:{reach:8},14:{xp:25},16:{resolve:25},17:{hp:20},20:{haste:6},21:{pickup:72},25:{ward:5},29:{crit:5},30:{overflow:15},34:{damage:3,hp:-12},35:{push:120,dash:-15},38:{reach:35,move:-10}}
const statHelp={
damage:'Flat attack damage joins weapon damage before conditional bonuses and crits.',hp:'Higher max HP also increases percentage healing from Golden Apple and Lucky Egg.',ward:'Adds to the rechargeable shield pool. Overhealing with Forbidden Fruit can replenish the full cap.',regen:'Flat healing adds to percentage regeneration and continues to feed overflow shield.',regen_pct:'Percentage regeneration scales with total maximum HP and adds to Golden Apple.',crit:'Crit points add to the base 1% up to a 100% cap.',crit_damage:'Adds to the base 150% multiplier on a critical hit.',haste:'Haste also speeds orbiting rocks, Aura and Sunpiercer. Fixed ability cooldowns are separate.',defense:'Damage received scales by 100 ÷ (100 + total defense).',luck:'Adds to luck for item and boon rolls. Casino prize weights are independent.',power:'Adds to the matching patron’s damage and combines with all-boon damage.',all:'Adds to each patron’s damage bonus, including damage over time.',affliction:'Boosts poison, burn bursts and splash, bleed ruptures and Razer Blade ticks. Stack limits stay the same.',pierce:'Adds to first technique power, including Pierce. Fixed timers and distances stay fixed.',charge:'Adds to second technique power, including Charge. Fixed cooldowns stay fixed.',move:'Adds to movement speed, separate from dash distance.',drain:'Adds to lifesteal on direct attack damage. Passive ticks do not lifesteal.',wounded:'Turns on strictly below 40% HP. Multiplies the attack after flat damage is included.',resolve:'Adds to haste below 50% HP and switches off at the threshold.',thorns:'Adds to contact damage against each touching wave mob.',push:'Stacks with knockback on wave mobs. Iron Roost’s fifth piece rewards basic knockback.',dash:'Changes distance without increasing the 0.22s dodge duration.',reach:'Adds to your bird’s base radius factor before combo scaling.',xp:'Applies to new kill rewards before the XP bead drops.',pickup:'Adds to the base XP pickup radius of 36 px.'}
const statPartners={damage:0,hp:9,ward:30,regen:30,regen_pct:17,crit:11,crit_damage:4,haste:15,defense:24,luck:5,power:77,all:69,affliction:8,pierce:49,charge:60,move:22,drain:12,wounded:16,resolve:16,thorns:2,push:1,dash:31,reach:13,xp:14,pickup:21}
for(const x of D.items){
 const i=x.id,s=D.sets[x.set],keys=Object.keys(x.stats)
 const [tip,...partners]=interactions[i]||[keys.map(k=>statHelp[k]).join(' '),...keys.map(k=>statPartners[k])]
 const curse=x.tier==='Cursed',hub=!['Rare','Common'].includes(x.tier)
 const where=curse?'Unlock and enable this curse at the hub casino. Convert the required source at a Dark Orb for 50 HP.':hub?'Unlock this tier’s prize at the hub casino. Keep it enabled in Unlockables to enter eligible item rolls.':'Available in the starting reward pool. Look for it in eligible level-up and chest offers.'
 give('items','item-'+i,x.name,x.tier,x.description,{...{icon:x.icon,color:x.color,item:i,set:s.name},keywords:keys.join(' ')+' '+s.name+' '+(hub?'casino unlock':'starting pool'),parts:[['Interactions',tip],['Acquisition',where],['Stack rule','One active copy. Counts once toward '+s.name+'. Every unlocked set tier stays active while you maintain its piece count.'],['Set progression',['Pieces','Additional effect'],s.effects.map((e,j)=>[j+3,e])]],links:['set-'+x.set,...partners.filter(v=>v!=null&&v!==i).map(n=>'item-'+n),...(x.set<9?['patron-'+x.set]:[]),curse?'orb':'gear',hub?'casino':'loot','build']})
}
D.sets.forEach((s,i)=>{
 const members=getSet(i)
 give('sets','set-'+i,s.name,(s.effects.length+2)+' max',s.effects[2],{color:s.color,icon:members.at(-1).icon,keywords:members.map(x=>x.name).join(' '),parts:[['Cumulative bonuses',['Active pieces','New effect'],s.effects.map((e,j)=>[j+3,e])],['Counting pieces','This set reaches '+(s.effects.length+2)+' active pieces. All earlier tiers stay active, including the five-piece crest. New tiers appear in game as you unlock enough compatible pieces. Magpie-held items do not count.'+(i===4?' Choose Crutches or Crooked Reach for one slot.':i===8?' Choose Knockback Book or Grave Tome for one slot.':i===7?' To complete this set, convert Pencil Sharpener into Blood Edge at a Dark Orb.':'')]],links:[...members.map(x=>'item-'+x.id),...(i<9?['patron-'+i]:[]),'gear','build']})
})
D.birds.forEach((v,i)=>give('birds','bird-'+i,v.name,v.passive,v.description,{icon:v.icon,parts:[['Unlock',v.kills?fmt(v.kills)+' lifetime kills.':'Available from the start.'],['Starting kit',['Weapon','Damage','Reach','Haste'],[[v.weapon,v.damage,fmt(v.reach)+'×','+'+v.haste+'%']]],['Play style',['At 75%, 50% and 25% HP or lower, gain +10 damage per threshold. Five pieces from one set change the Chick’s appearance.','Keep successive swings within 0.9s. Every chained step adds 10% radius, capped at five steps.','A target must be within 240 px. The Throwing Axe item adds a second axe and your elemental attack blessings travel with basic hits.','Begin with 30% haste. Perfect boss dodges also give your next slash a free echo.'][i]]],links:['build','combat','item-'+[63,13,36,15][i]]}))
const element=['Lightning','','','Poison','Chill','Burn','','Bleed','']
D.patrons.forEach((p,i)=>{
 const goal=p.goal[1]*([5,7,8].includes(i)?10:1)
 const links=p.gifts.map((g,k)=>'boon-'+i+'-'+k)
 D.duos.forEach((v,j)=>{if(v.slice(0,2).includes(i))links.push('duo-'+j)})
 give('patrons','patron-'+i,p.name,p.title,p.gifts.map(g=>g[0][0]).join(' · '),{icon:p.icon,color:p.color,parts:[['Seal condition',p.goal[0]+' · '+fmt(goal)+'. A hub casino seal also counts. To roll the Legendary, equip a gift from this patron in an active slot or as an Attack, then collect both passives.'],['Affinity',element[i]?'Attack, technique and dash boons grant '+element[i]+' to basic attacks. Only the highest source rank applies.':'Combine '+p.name+' gifts with elemental sources or another patron’s technique.']],links:[...links,'set-'+i,'patron-rules']})
 p.gifts.forEach(([g,old,icon],k)=>{
  const tech=k===1||k===2,parts=[]
  if(tech)parts.push(['Play · '+(k===1?'tap LT / I · 5s':'tap RT / O · 10s'),triggers[i][k-1]],['Descent · '+old[0],old[1]])
  if(element[i]&&k<=3)parts.push(['Basic attack infusion','Adds '+element[i]+' to U / RB. The strongest source of this type applies. Different elemental effects can coexist.'])
  parts.push(['Slot',k===6?'Legendary. Unlock the seal, hold both passives and an active or Attack boon from '+p.name+'.':k>=4?'Passive. Remains active when you change techniques.':k===0&&element[i]?'Independent elemental attack gift. Can coexist with another Attack boon.':'Occupies the '+filters[k]+' slot. Another boon for that slot replaces this one.'])
  const v=give('boons',links[k],g[0],filters[k],g[1],{color:p.color,icon,by:p.name,keywords:p.name+' '+element[i]+' '+(tech?'technique trigger':''),parts,links:['patron-'+i,'set-'+i,'patron-rules','statuses',...(tech?[k===1?'item-49':'item-60','descent']:[])]})
  if(tech)groups.techniques.push(v)
 })
})
D.duos.forEach(([a,b,name,text],i)=>give('duos','duo-'+i,name,'Duo',text,{icon:D.patrons[a].icon,icon2:D.patrons[b].icon,by:D.patrons[a].name+' + '+D.patrons[b].name,parts:[['Eligibility','Swear to both '+D.patrons[a].name+' and '+D.patrons[b].name+'. The duo can appear when choosing a boon from either patron. It does not occupy a trigger.']],links:['patron-'+a,'patron-'+b,'patron-rules','statuses']}))
function tiles(rows,col){
 const w=rows[0].length
 const pixels=rows.flatMap((row,y)=>[...row].map((v,x)=>v==='.'?'':`<rect x="${x}" y="${y}" width="1" height="1" fill="#${v==='+'?'fff1ce':col}"/>`)).join('')
 return 'data:image/svg+xml,'+encodeURIComponent(`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${w} ${rows.length}">${pixels}</svg>`)
}
D.heirlooms.forEach(([name,skill,cd,desc,col,patt,goal],i)=>give('heirlooms','relic-'+i,name,cd+'s cooldown',desc,{by:skill,icon:tiles(patt.split('/'),col),color:col,parts:[['Unlock',goal],['Use','Equip one heirloom at a display. Step away to use '+skill+' with P / LB. Pilgrimage uses P / A. The cooldown dial shows time remaining.']],links:['controls','combat','pilgrimage']}))
D.events.forEach(([name,desc,secs,rar,col,icon],i)=>give('events','event-'+i,name,rar,desc,{color:col,icon:tiles(icon.map(r=>r.toString(2).padStart(9,'0').split('').reverse().join('').replaceAll('0','.')),col),by:secs?secs+' seconds':'Encounter',parts:[['Schedule','A stage has a 40% chance of a scheduled event. '+rar+' accounts for '+({Common:45,Uncommon:30,Rare:20,Legendary:5})[rar]+'% of the group roll.']],links:['waves','enemies',...({7:['foe-hunter'],12:['foe-double'],6:['foe-spirit'],3:['foe-soldier'],10:['loot']}[i]||[])]}))
let foe
for(const [id,key,hp,moves] of D.foes){
 if(D.roster[id]){
  const [name,stats,desc,tip]=id==='priest'?['Dove Priest','Friendly · hub and portals','The dove offers the opening patron choice and opens the route between encounters.','Approach until the interaction prompt appears, then press E / Y. After the five-minute wave, look for the priest to enter the boss fight.']:D.roster[id]
  foe=give(hp?'bosses':'enemies','foe-'+id,name,hp?'Standard boss':D.foes.findIndex(f=>f[0]===id)>=21?'Encounter':'Troop',desc,{sheet:key,by:hp?stats.split('   ·')[0]:stats,parts:[['Field advice',tip]],links:hp?['scaling','gauntlet','combat']:['waves','events'],moves:[]})
  if(hp)foe.parts.push(['Health',stats+'. Move damage below uses reference values before wave stage adjustments.'])
  if(D.notes[id])foe.parts.push(['Encounter notes',D.notes[id]])
 }
 for(const m of moves){
  const [title,desc,tip]=D.moves[m],stage=hp===100?'Opening':hp?hp+'% HP':'Attack'
  let notes=D.notes[m]||'',counter=tip
  if(m==='streak'){
   counter='One triple can extend a streak by 4.11s and raise healing to 2% per second. He can recover up to 10% of max HP per fight. Cash Out leaves him exposed for 3s in waves and 1.5s elsewhere.'
  }
  if(m==='reels')notes=notes.replace('The shield lasts through all three machine rolls, about 3.62 s.','In waves the shield lasts about 1.27s of the 3.62s roll. Dice and House Advantage also have shortened shields, about 0.34s and 0.30s respectively. In Boss Gauntlet the shield covers 65% of the roll. In Descent it lasts the full roll.')
  if(m==='reels')notes+=' In waves, Dice and House Advantage also use shortened shields of about 0.34s and 0.30s.'
  if(m==='wager')notes+=' On Xbox, A accepts and B declines.'
  foe.moves.push({key:m,title,desc,tip:counter,stage,notes})
 }
}
pages['foe-owl'].links.unshift('crow-king')
pages['foe-owl'].parts.push(['Takeoff distance','He takes off beyond 460 floor pixels, or beyond 405 after 1.4s of pursuit. He lands near 112. Distances use the boss’s local scale and center. At 25% HP the Crow King takes over.'])
give('bosses','crow-king','Crow King','Owlknight phase','At 25% of Sir Owlknight’s health, the twin scimitars replace his opening moves. Stay in the middle distance to avoid triggering a drill.',{icon:pages['relic-0'].icon,parts:[
 ['Twin cut and spin','The two blades close from both sides, then reopen. If you are still in reach after the pause, the King spins. Leave the circle after the second cut. Every fourth close approach starts a slam.'],
 ['Drill · 510 floor pixels','During approach the King only begins the drill at a gap of 510 or more. The aim locks before the charge. Sidestep across the line. Repeats inside 1.5s gain 20% speed, up to two boosts, then trigger a slam. His aim locks halfway through the jump. Roll as he lands.'],
 ['Scimitar throw · 10% HP','Four spinning blades spread out, bounce off each other and the arena, then return. The new flight speed is 700 floor pixels per attack-clock second, down from 2,490. At regular speed the 1.2× clock makes this about 840 px/s. Recall takes 1.45 attack-clock seconds.'],
 ['Dodge the return','The King is protected while throwing. Leave the grab radius around his body, about 115 floor pixels at normal scale. If caught, the four returning blades deal one combined hit for 240 reference damage. Watch for a gap between the blades, move across the line and avoid following one back to his hands.']
],links:['foe-owl','scaling','combat']})
;[
['Red Falcon Veyra','Veyra starts with blade combos and a long dash. The 80%, 50% and 25% gates change the attack pattern.',['Opening','At long range the kneel leads into a fast line dash and cut. Cross the lane. Stay ready for the close-range combination if you shorten the gap.'],['80% · Armor','Watch for volleys and lightning rain. Keep moving across the targeted points and use the recovery to close.'],['50% · Crown','Track crosshatched attack lanes. Move into a gap and wait for the crossing pattern before committing.'],['25% · Fusion','Avoid attacking during the reveal or airborne transitions. The fusion phase has its own departure sequence.']],
['Aurelius','The golden owl mixes ranged volleys with sweeps, counters, thrusts and a returning weapon.',['Opening','Leave room to move sideways during a charge. A missed outward throw still has a return path.'],['50% · Awakening','A reveal interrupts the fight. Expect the twin-weapon pattern and wave attacks.'],['25% · Final stretch','Keep stamina-free movement available for Sunfall. Leave the landing zone before turning back to attack.']],
['Hanging Garden','Watch Corvus and the spacing between his copies. The last split creates two real targets.',['Opening','Two sweeping cuts lead into a spinning drop and slam. At distance the thrust locks a lane before firing.'],['75% · Echoes','Three figures appear. Decoys imitate the staff fighter. Track the true position again when they switch every four seconds.'],['25% · Final pair','Both fighters become real with 450 HP each and a 1.08× timing factor. Defeat both. Damage cannot land during the split.']]
].forEach(([name,text,...parts],i)=>give('bosses','god-'+i,name,'God Gauntlet',text,{icon:D.patrons[i].icon,parts,links:['gods','controls','heirlooms']}))
D.rooms.forEach(([title,desc,tag,col],i)=>give('rooms','room-'+i,title,i===44?'Exit':tag,desc,{color:col,parts:roomTips[i]?[['Room details',roomTips[i]]]:[],links:['descent',...(i>=27&&i<=35?['patron-'+(i-27)]:[]),'mutations']}))
D.mutations.forEach(([name,desc,type,col],i)=>give('mutations','mutation-'+i,name,type,desc,{color:col,parts:[['Armory slot',({Attack:'U / RB',Pierce:'I / LT',Charge:'O / RT',Dash:'Space / B',Universal:'Universal modifier'})[type]+'. Descent uses the original technique modifiers alongside Armory mutations.']],links:['descent','room-7','room-14']}))
D.weapons.forEach(([w,moves,icon],i)=>give('weapons','weapon-'+i,w.weapon,w.skill,`${w.reach} reach · ${w.power}× power · ${w.tempo}× tempo · ${w.load} load`,{icon,parts:[['Equipment',['Poise','Shield HP','Light cost','Roll cost'],[[w.poise,w.shield*10,w.cost,w.roll_cost]]],['Defense',`Roll ${w.distance} px in ${w.roll}s plus ${w.recovery}s recovery. Invulnerable from 0.025s until ${fmt(w.roll*.78)}s. ${w.parry?'Parry from 0.035s through '+w.parry+'s.':'Cannot parry.'}`],['Attack timing',['Move','Shape','Contact','End','Step'],moves.map(([shape,c,e,step],j)=>[['Light I','Light II','Light III','Heavy',w.skill][j],['Cut','Thrust','Chop','Vault','Whirl'][shape],fmt(c/w.tempo)+'s',fmt(e/w.tempo)+'s',step+' px'])],['Reading the table',`Times include weapon tempo. Heavy timing starts after release. Technique reach is ${w.reach+w.bonus} px. Heavy gains up to 21 px. Other speed buffs and impact pauses are excluded.`]],links:['pilgrimage','controls','weapons']}))
