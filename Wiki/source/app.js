function matchesQuery(a,text){
 const words=clean(text).split(' ')
 if(!a.index)a.index=clean([a.title,a.by,a.tag,a.keywords,a.desc,a.id,a.set,cats[a.cat][0],JSON.stringify(a.parts),JSON.stringify(a.moves||[])].join(' '))
 return words.every(w=>a.index.includes(w))
}
function lookup(){
 const text=q.value.trim()
 if(!text){render(false);return}
 clearInterval(job)
 const need=clean(text)
 function rank(a){let n=clean(a.title);return n===need?0:n.startsWith(need)?1:n.includes(need)?2:clean(a.by||a.tag).includes(need)?3:clean(a.desc).includes(need)?4:5}
 const results=all.filter(a=>matchesQuery(a,text)).sort((a,b)=>rank(a)-rank(b)||a.title.localeCompare(b.title))
 const dirs=Object.keys(cats).filter(k=>clean(cats[k][0]).includes(need))
 main.innerHTML=`<div class="split"><h1>Search</h1><button data-exit>Close search</button></div><p class="subtitle">${results.length} entries matching “${esc(text)}”</p><div class="tools">${dirs.map(k=>`<a class="button" href="#${k}">${label(k)} →</a>`).join('')}</div>${results.length?grid(results.map(a=>a.id)):'<div class="empty">Try “poison”, “Pierce” or “Crow Mage”.</div>'}`
 window.scrollTo(0,0);sheets()
}
function closeMenu(){
 $('#rail').classList.remove('open');$('.menu').setAttribute('aria-expanded','false')
}
function about(){
 main.innerHTML=`<h1>About this edition</h1><div class="text">
 <h2>Chicken Knight · Swarm update</h2><p>This offline reference contains ${all.length} entries, including all active item IDs. It follows the project snapshot used to build it. It does not read your game save. The planner stores selections in your browser only.</p>
 <h2>Sources</h2>${table(['Subject','Game sources'],[['Item values, art, tiers and unlocks','blessings.gd, item_sets.gd, evolutions.gd, icon_engraving.gd, prize_reel.gd'],['Combat and interactions','player.gd, orbit.gd, patrons.gd, patron_techniques.gd, technique_moves.gd, heirloom.gd'],['Runs and world','courtyard.gd, waves.gd, wave_pickups.gd, event_catalog.gd, nest.gd, gold_house.gd'],['Collectibles','hatchlings.gd, patron_book.gd, heirloom_catalog.gd'],['Bestiary and previews','field_entries.gd, branch_crow.gd, guide_media, enemy_scaling.gd'],['Descent','descent.gd, descent_rooms.gd, descent_mutations.gd'],['Pilgrimage','pilgrimage.gd, pilgrimage_guard.gd, pilgrimage_attacks.gd, pilgrimage_arms.gd']])}
 <h2>Scope</h2><p>Numbers in the game’s Field Guide are reference values. Stage scaling, difficulty and buffs can change a live hit. The boss health table uses the runtime formulas in courtyard.gd. Item notes describe stacking rules and selected interactions. The planner estimates equipped stats rather than simulating a battle. Attack films come from the game’s guide sheets, where available.</p></div>`
}
function render(reset=true){
 clearInterval(job);closeMenu()
 if(reset){q.value='';filter=secondary=order=''}
 const path=location.hash.slice(1)
 current=pages[path]||groups[path]||['build','about'].includes(path)?path:'home'
 document.title=(current==='about'?'Sources':label(current))+' · Chicken Knight Wiki'
 rail(current)
 if(current==='home')home()
 else if(current==='about')about()
 else if(current==='build')planner()
 else if(groups[current])directory(current)
 else article(pages[current])
 if(reset){window.scrollTo(0,0);main.focus({preventScroll:true})}
}
function exitSearch(){q.value='';q.blur();render(false)}
document.addEventListener('click',e=>{
 const el=e.target.closest('a,button')
 if(!el){if(!e.target.closest('aside'))closeMenu();return}
 if(el.matches('.menu')){
  el.setAttribute('aria-expanded',String($('#rail').classList.toggle('open')));return
 }
 if(!el.closest('aside'))closeMenu()
 if(el.matches('a')&&el.hash===location.hash){e.preventDefault();render()}
 if(el.hasAttribute('data-toggle'))toggle(+el.dataset.toggle)
 if(el.hasAttribute('data-preset')){bag=presets[+el.dataset.preset][1].slice();updateBag();notify('Preset equipped')}
 if(el.hasAttribute('data-clear')){bag=[];updateBag()}
 if(el.hasAttribute('data-reset')){filter=secondary=order='';directory(current)}
 if(el.hasAttribute('data-exit'))exitSearch()
})
q.oninput=lookup
q.onfocus=closeMenu
document.addEventListener('keydown',e=>{
 if(e.key==='Escape'){closeMenu();if(q.value||document.activeElement===q){e.preventDefault();exitSearch()}}
 if(e.key==='/'&&!e.ctrlKey&&!e.metaKey&&!e.target.matches('input,select,textarea')){e.preventDefault();q.focus();q.select()}
 if(e.key==='Enter'&&document.activeElement===q&&q.value.trim())$('#main .grid a')?.click()
})
window.addEventListener('hashchange',()=>render())
$('#crest').src=D.birds[0].icon;$('#n').textContent=bag.length;render()
