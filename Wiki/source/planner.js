const saveKey='ck-wiki-loadout-1',pairs=[[0,34],[1,35],[13,38]]
let bag=[],bird=0,health=100,xp=false,bquery='',setFilter=''
try{
 const saved=JSON.parse(localStorage.getItem(saveKey)||'{}')
 if(Array.isArray(saved.items))bag=[...new Set(saved.items.filter(i=>Number.isInteger(i)&&allItems[i]))].slice(0,20)
 if(D.birds[saved.bird])bird=saved.bird
}catch{}
const presets=[
 ['Toxin & bleed',[8,53,61,72,14,21,54,64,63,16,76]],
 ['Healing & wards',[9,17,30,46,25,45,70,61,23,58,60]],
 ['Orbit & crit',[18,26,19,20,15,11,4,29,40,42,7,6,22,62]]
]
const pcts={pierce:'LT power',charge:'RT power',affliction:'Ailment damage',all:'All boons',push:'Knockback',xp:'XP on kills',drain:'Lifesteal'}
function stats(ids,b,h,x){
 const s={},counts=D.sets.map(()=>0),v=D.birds[b]
 function merge(obj,set){
  for(let [key,n] of Object.entries(obj)){
   if(key==='power')key='patron'+set
   s[key]=(s[key]||0)+n
  }
 }
 for(const id of ids){
  const item=allItems[id]
  counts[item.set]++
  merge(baseStats[id]||item.stats,item.set)
 }
 counts.forEach((n,i)=>D.sets[i].bonuses.slice(0,Math.max(0,n-2)).forEach(o=>merge(o,i)))
 const stat=k=>s[k]||0
 const hp=10*Math.max(20,100+stat('hp')),boost=id=>Number(x&&ids.includes(id))
 const def=stat('defense')+boost(24)*18
 const underdog=b===0?Math.max(0,Math.min(3,4-Math.ceil(h/25))):0
 const dmg=(v.damage+10*(stat('damage')+underdog+2*boost(23)))*(1+(h<40?stat('wounded'):0)/100)
 const haste=v.haste+stat('haste')+(h<50?stat('resolve'):0)
 const rate=1.875*(1+haste/100),crit=Math.min(100,1+stat('crit')),mult=150+stat('crit_damage')
 const values=[
 ['Max HP',fmt(hp)],['Attack damage',fmt(dmg)],['HP per second',fmt(stat('regen')*10+hp*stat('regen_pct')/100)],['Shield cap',fmt((stat('ward')+stat('overflow'))*10)],
 ['Crit chance',crit+'%'],['Crit damage',mult+'%'],['Attacks / s',fmt(rate)],['Defense',def+' · '+fmt(100*def/(100+def))+'% less'],
 ['Speed',fmt(190*Math.max(.4,1+stat('move')/100+boost(22)*.12))+' px/s'],['Dash range',fmt(116*Math.max(.4,1+stat('dash')/100))+' px'],
 ['Charges',1+stat('dashCount')],['Slash radius',fmt(52*(v.reach+stat('reach')/100))+' px'],['XP radius',36+stat('pickup')+' px'],['Luck',stat('luck')]]
 for(const [k,label] of Object.entries(pcts))if(stat(k))values.push([label,'+'+fmt(stat(k))+'%'])
 for(let i=0;i<9;i++)if(stat('patron'+i))values.push([D.patrons[i].name+' incl. all','+'+fmt(stat('all')+stat('patron'+i))+'%'])
 if(stat('thorns'))values.push(['Contact per tick',fmt(stat('thorns')*10)])
 if(stat('ward'))values.push(['Shield / s',fmt(stat('ward')*3.5)])
 if(ids.includes(8))values.push(['Razer / tick',fmt(10*(1+stat('affliction')/100))])
 if(ids.includes(10))values.push(['Egg on pickup',fmt(.4*hp)+' HP'])
 if(ids.includes(15))values.push(['Sunpiercer',fmt(4/rate)+'s'])
 if(ids.includes(19))values.push(['Aura interval',fmt(8/rate)+'s'])
 if(ids.includes(18)||ids.includes(26))values.push(['Orbit',((ids.includes(18)&&ids.includes(26))?4:3)+' rocks · '+fmt(3/rate)+'s'])
 return {s,counts,values}
}
function includesButton(i){
 const has=bag.includes(i)
 return `<button class="plus ${has?'on':''}" data-toggle="${i}" aria-label="${has?'Remove':'Add'} ${esc(allItems[i].name)}" title="${has?'Remove from':'Add to'} build">${has?'−':'+'}</button>`
}
function toggle(i){
 const item=allItems[i]
 if(!item)return
 const pair=pairs.find(p=>p.includes(i)),other=pair?.find(n=>n!==i&&bag.includes(n))
 if(bag.includes(i)){bag=bag.filter(n=>n!==i);notify('Removed '+item.name)}
 else if(other!=null){notify('Remove '+allItems[other].name+' first. Only one of this pair can be equipped.');return}
 else if(bag.length===20){notify('Build full. Remove an item before adding another.');return}
 else {bag.push(i);notify('Added '+item.name)}
 updateBag()
}
function updateBag(){
 try{localStorage.setItem(saveKey,JSON.stringify({items:bag,bird}))}catch{}
 $('#n').textContent=bag.length
 if($('#report')){report();picker()}
 else{
  document.querySelectorAll('[data-toggle]').forEach(btn=>{
   const i=Number(btn.dataset.toggle)
   if(btn.classList.contains('plus'))btn.outerHTML=includesButton(i)
   else btn.textContent=bag.includes(i)?'Remove from build':'+ Add to build'
  })
 }
}
function report(){
 let {counts,values}=stats(bag,bird,health,xp)
 const bonuses=counts.map((n,i)=>n?`<div class="summary"><a href="#set-${i}">${D.sets[i].name} · ${n} / ${D.sets[i].effects.length+2} ↗</a>${n<3?`<small>${3-n} more to activate</small>`:D.sets[i].effects.slice(0,n-2).map((s,j)=>`<small>${j+3} · ${esc(s)}</small>`).join('')}</div>`:'').join('')
 $('#report').innerHTML=`<div class="split"><h3>My build · ${bag.length}/20</h3><button data-clear>Clear</button></div><div class="slots">${Array.from({length:20},(_,j)=>bag[j]!=null?`<button title="Remove ${esc(allItems[bag[j]].name)}" data-toggle="${bag[j]}"><img src="${allItems[bag[j]].icon}" alt="Remove ${esc(allItems[bag[j]].name)}"></button>`:'<span></span>').join('')}</div>
 <div class="tools"><select aria-label="Character" id="bird">${D.birds.map((b,i)=>opt(i,bird,b.name)).join('')}</select><select aria-label="Current health" id="health">${[100,75,50,45,35,25].map(n=>opt(n,health,n+'% HP')).join('')}</select><label><input id="xp" type="checkbox" ${xp?'checked':''}> XP buff</label></div>
 <div class="stats">${values.map(([n,v])=>`<div><small>${n}</small><b>${v}</b></div>`).join('')}</div><h3>Set progress</h3>${bonuses||'<small>Add three pieces from one set to activate a bonus.</small>'}
 <small>Idle stats with the chosen HP and XP conditions. Excludes combo, temporary boons, heirlooms, spent lives and on-hit effects. Shield cap includes overflow. Owlet uses thrown axes at 240 px for basic attacks.</small>`
 $('#bird').onchange=e=>{bird=+e.target.value;updateBag()}
 $('#health').onchange=e=>{health=+e.target.value;report()}
 $('#xp').onchange=e=>{xp=e.target.checked;report()}
}
function picker(){
 const matches=D.items.filter(x=>(!setFilter||D.sets[x.set].name===setFilter)&&matchesQuery(pages['item-'+x.id],bquery)).sort((a,b)=>a.name.localeCompare(b.name))
 $('#matches').innerHTML=matches.map(x=>`<div class="pick split"><a class="choice" href="#item-${x.id}"><img src="${x.icon}" alt=""><div><strong>${esc(x.name)}</strong><small>${esc(D.sets[x.set].name)} · ${esc(x.description)}</small></div></a>${includesButton(x.id)}</div>`).join('')||'<div class="empty">No items match.</div>'
}
function planner(){
 main.innerHTML=crumb([])+`<h1>Build planner</h1><p class="subtitle">Pick up to 20 different items. Select a slot to remove it. The presets replace your current build. Changes stay in this browser when local storage is available.</p>
 <div class="tools">${presets.map(([title],i)=>`<button data-preset="${i}">${title}</button>`).join('')}</div>
 <div class="lab"><div><div class="tools"><select aria-label="Show set" id="setfilter">${opt('',setFilter,'All item sets')+D.sets.map(v=>opt(v.name,setFilter,v.name)).join('')}</select></div>
 <input type="search" placeholder="Find a piece or stat…" aria-label="Filter build items" id="bquery" value="${esc(bquery)}"><div id="matches"></div></div><div class="report panel" id="report"></div></div>`
 $('#setfilter').onchange=e=>{setFilter=e.target.value;picker()}
 $('#bquery').oninput=e=>{bquery=e.target.value;picker()}
 updateBag()
}
