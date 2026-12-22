const main=$('#main'),q=$('#q')
const all=Object.values(pages)
const nav=[['',['home','build']],['Field guide',['guides','birds','items','sets','patrons','techniques','boons','duos','heirlooms']],['Encounters',['bosses','enemies','events']],['Other modes',['rooms','mutations','weapons']]]
const names={home:'Overview',build:'Build planner'}
const symbols={home:'⌂',build:'⊞',guides:'☷',birds:'♙',items:'◇',sets:'⬡',patrons:'♛',techniques:'✦',boons:'✧',duos:'∞',heirlooms:'⚿',events:'☄',bosses:'♜',enemies:'⚔',rooms:'▦',mutations:'✣',weapons:'†'}
const label=k=>names[k]||cats[k]?.[0]||pages[k]?.title||k
let current='home',filter='',secondary='',order='',timer
const opt=(v,sel,text)=>`<option value="${esc(v)}" ${v===sel?'selected':''}>${esc(text)}</option>`
function notify(text){
 clearTimeout(timer);$('#toast').textContent=text;$('#toast').className='show'
 timer=setTimeout(()=>$('#toast').className='',2300)
}
function rail(which){
 $('nav').innerHTML=nav.map(([section,list])=>(section?`<div class="section">${section}</div>`:'')+list.map(k=>`<a href="#${k}" ${which===k?'class="active" aria-current="page"':''}><span class="glyph" aria-hidden="true">${symbols[k]}</span>${label(k)}${groups[k]?`<span class="count">${groups[k].length}</span>`:''}</a>`).join('')).join('')
}
function mark(a){
 return `<div class="mark ${a.icon2?'double':''}">${a.icon?`<img src="${a.icon}" alt="">`+(a.icon2?`<img src="${a.icon2}" alt="">`:''):a.sheet?`<canvas width="184" height="184" data-sheet="${a.sheet}"></canvas>`:`<span style="color:#${a.color}">${symbols[a.cat]}</span>`}</div>`
}
function card(a){
 return `<article class="card" style="--t:#${a.color}"><a href="#${a.id}"><div class="flag">${mark(a)}<div><span class="tag">${esc(a.tag)}</span><h3>${esc(a.title)}</h3></div></div>${a.by?`<small>${esc(a.by)}</small>`:''}<p>${esc(a.desc)}</p></a>${a.item!=null?`<div class="base split"><a href="#set-${allItems[a.item].set}">${esc(a.set)} ↗</a>${includesButton(a.item)}</div>`:''}</article>`
}
function mini(k){
 const a=pages[k],hint=a?.by||cats[a?.cat]?.[0]||'Browse'
 return `<a class="mini" href="#${k}">${a?.icon?`<img src="${a.icon}" alt="">`:''}<div><strong>${esc(label(k))}</strong><small>${esc(hint)}</small></div></a>`
}
const grid=ids=>`<div class="grid">${ids.map(k=>pages[k]?card(pages[k]):mini(k)).join('')}</div>`
const crumb=items=>`<div class="crumb"><a href="#home">Overview</a>${items.map(k=>`<span>/</span><a href="#${k}">${esc(label(k))}</a>`).join('')}<span>/</span>${esc(label(current))}</div>`
const table=(head,rows)=>`<div class="wrap"><table><thead><tr>${head.map(n=>`<th>${esc(n)}</th>`).join('')}</tr></thead><tbody>${rows.map(r=>`<tr>${r.map(x=>`<td>${esc(x)}</td>`).join('')}</tr>`).join('')}</tbody></table></div>`
function landscape(){
 const el=$('#art'),ctx=el.getContext('2d'),w=480,h=144
 ctx.imageSmoothingEnabled=false
 function rect(color,x,y,a,b){ctx.fillStyle=color;ctx.fillRect(Math.round(x),Math.round(y),Math.round(a),Math.round(b))}
 let seed=7382
 const rng=()=>((seed=Math.imul(1664525,seed)+1013904223>>>0)/4294967296)
 const sky=ctx.createLinearGradient(0,0,0,130)
 ;['#172532','#304856','#677b7b','#e6a269'].forEach((col,i)=>sky.addColorStop(i/3,col))
 rect(sky,0,0,w,h)
 for(let i=0;i<103;i++)rect('#ffe2a6',rng()*w,rng()*81,1,1)
 function moon(r,c){for(let i=-r;i<=r;i++){let a=Math.sqrt(r*r-i*i);rect(c,366-a,44+i,a*2,1)}}
 moon(39,'#fbd9910b');moon(34,'#fbd99115');moon(28,'#fbd99124');moon(24,'#ffdd98')
 for(let i=0;i<36;i++)rect('#f6deb533',rng()*w,45+rng()*43,10+rng()*65,1+rng()*2)
 for(let j=0;j<3;j++){
  let z=0
  for(let x=0;x<w;x++){
   z=z*.9+rng()*3-1.5
   let y=85+17*j+Math.sin(x*.051+j*2)*14+Math.sin(x*.125+j*3)*6+z
   rect(['#455962','#334951','#22363c'][j],x,y,1,h)
  }
 }
 function tower(x,y,width,roof){
  rect('#192831',x,y,width,120-y);rect('#203540',x,y,Math.floor(width*.32),120-y)
  for(let n=0;n<roof;n++){
   const dx=Math.floor((1-n/roof)*(width/2+2));rect('#15232b',x+width/2-dx,y-n,2*dx+1,1)
  }
  for(let yy=y+5;yy<104;yy+=9)for(let xx=x+3;xx<x+width-2;xx+=5)rect(rng()<.4?'#ffc97b':'#121f27',xx,yy,1,4)
  rect('#18242a',x+width/2,y-roof-8,1,10)
  if(roof>17){rect('#b55337',x+width/2+1,y-roof-8,11,4);rect('#8c352a',x+width/2+10,y-roof-7,5,4)}
 }
 tower(407,57,15,21);tower(422,46,19,27);tower(444,63,13,18);tower(391,74,14,18);tower(415,78,26,17)
 function pine(x,y,s,c){
  rect(c,x-1,y-s,2,s)
  for(let i=0;i<s*.83;i++){let a=(i/s*.6+.4)*(.36+(i%8)*.09)*s*.23;rect(c,x-a,y-s+i,2*a,1)}
 }
 for(let x=180;x<w;x+=4){
  let y=110+14*Math.sin(x*.04)
  rect('#17292d',x,y,4,h);pine(x,y+5,rng()*24+8,'#17292d')
 }
 for(let x=250;x<483;x+=3){
  const y=104+Math.abs(x-344)*.3+Math.sin(x*.16)*2+rng()*2
  rect('#101d21',x,y,3,52);rect('#767853',x,y,3,2);if(rng()<.4)rect('#d5a75f',x,y-rng()*4,1,3)
 }
 for(let j=0;j<11;j++)pine(437+j*5,147,22+rng()*58,'#101c20')
 const hero=new Image();hero.onload=()=>ctx.drawImage(hero,320,104-hero.height,hero.width,hero.height);hero.src=D.birds[0].icon
}
function home(){
 const highlights=[['items','item-9','Effects, tiers & interactions'],['sets','item-69','Bonuses from 3 to 9 pieces'],['patrons','patron-0','Commitments & unlocks'],['techniques','boon-4-1','Trigger moves & cooldowns'],['heirlooms','relic-0','Abilities & requirements'],['bosses','patron-2','Phases, attacks & counters']]
 main.innerHTML=`<section class="hero"><canvas width="480" height="144" aria-hidden="true" id="art"></canvas><div><div class="over">Chicken Knight &nbsp; / &nbsp; Wiki</div><h1>The field guide</h1><p>Plan your next run, compare blessings and learn boss patterns.</p><div class="line"><a class="button gold" href="#start">First run guide →</a><a class="button" href="#build">Plan a build</a></div></div></section>
 <div class="split sectionhd"><h2>Roguelike library</h2><a href="#gear">How stacking works →</a></div>
 <div class="tiles">${highlights.map(([k,art,hint])=>`<a href="#${k}" class="tile"><strong>${groups[k].length}</strong><img alt="" src="${pages[art].icon}"><h3>${label(k)}</h3><small>${hint}</small></a>`).join('')}</div>
 <div class="split sectionhd"><h2>Quick reference</h2><a href="#guides">All guides →</a></div>
 <div class="grid">${['controls','statuses','scaling','loot','orb','casino'].map(mini).join('')}</div>
 <h2>Game modes</h2>${grid(['start','descent','gauntlet','gods','pilgrimage','sandbox'])}
 <h2>Browse by character</h2>${grid(D.birds.map((v,i)=>'bird-'+i))}
 <p class="foot">${all.length} entries · Compiled from the Swarm update. Values use displayed game units. This offline guide includes unlocks and late-game spoilers. <a href="#about">Sources and scope ↗</a></p>`
 landscape()
}
const optlist=(values,v,any)=>opt('',v,any)+[...new Set(values)].map(x=>opt(x,v,x)).join('')
function directory(k){
 const list=groups[k],tags=list.map(a=>a.tag),attribute=k==='items'?'set':['boons','techniques'].includes(k)?'by':''
 let choices=list.filter(a=>(!filter||filter===a.tag)&&(!secondary||secondary===a[attribute]))
 if(order==='az')choices.sort((a,b)=>a.title.localeCompare(b.title))
 if(order==='set')choices.sort((a,b)=>a.set.localeCompare(b.set))
 main.innerHTML=crumb([])+`<h1>${label(k)}</h1><p class="subtitle">${cats[k][1]}</p>
 <div class="tools">${new Set(tags).size>1&&!['patrons','birds','sets','weapons','heirlooms'].includes(k)?`<select id="filter" aria-label="Category">${optlist(tags,filter,k==='items'?'All rarities':'All types')}</select>`:''}
 ${attribute?`<select id="secondary" aria-label="Group">${optlist(list.map(a=>a[attribute]),secondary,k==='items'?'All sets':'All patrons')}</select>`:''}
 <select id="order" aria-label="Sort">${opt('',order,'Game order')+opt('az',order,'Name A–Z')+(k==='items'?opt('set',order,'By set'):'')}</select>
 <small>${choices.length} / ${list.length}</small>${filter||secondary?'<button data-reset>Reset</button>':''}${k==='items'?'<a class="button" href="#gear">Stacking rules ↗</a>':''}</div>
 ${choices.length?grid(choices.map(v=>v.id)):'<div class="empty">No matches. Try a different filter.</div>'}`
 for(const id of ['filter','secondary','order'])if($('#'+id))$('#'+id).onchange=e=>{
  const v=e.target.value
  if(id==='filter')filter=v
  if(id==='secondary')secondary=v
  if(id==='order')order=v
  directory(k);$('#'+id).focus()
 }
 sheets()
}
function article(a){
 let cat=a.cat
 if(a.cat==='boons'&&groups.techniques.includes(a))cat='techniques'
 rail(cat)
 const list=groups[cat],pos=list.indexOf(a),prev=list[pos-1],next=list[pos+1]
 const extra=a.item!=null?`<div class="line"><button class="gold" data-toggle="${a.item}">${bag.includes(a.item)?'Remove from build':'+ Add to build'}</button><a class="button" href="#build">Build planner →</a></div>`:''
 main.innerHTML=crumb([cat])+`<div class="lead" style="--t:#${a.color}"><div class="pagetitle">${mark(a)}<div><span class="tag">${esc(a.tag)}${a.set?' · '+esc(a.set):''}</span><h1>${esc(a.title)}</h1>${a.by?`<div class="by">${esc(a.by)}</div>`:''}</div></div><p>${esc(a.desc)}</p>${extra}</div>
 <div class="text">${a.parts.map(([title,text,rows])=>`<h2>${esc(title)}</h2>${rows?table(text,rows):`<p>${esc(text)}</p>`}`).join('')}</div>
 ${a.moves?.length?`<h2>Attacks & counters</h2>${a.moves.map((m,j)=>`<details ${j===0?'open':''}><summary><span>${esc(m.stage)}</span>${esc(m.title)}</summary><div class="attack"><div class="preview"><canvas width="376" height="184" data-sheet="${m.key}" aria-label="${esc(m.title)} attack preview"></canvas><button data-play>Pause preview</button><small><b style="color:#74d9a3">Safe</b> · <b style="color:#ff7777">Danger</b> · <b style="color:#ff75db">Body</b> · <b style="color:#4affff">Player</b></small></div><div><p>${esc(m.desc)}</p><p><b>Counter</b> · ${esc(m.tip)}</p></div></div>${m.notes?`<p>${esc(m.notes)}</p>`:''}</details>`).join('')}`:''}
 <div class="related"><h2>${a.cat==='sets'?'Pieces & related guides':a.cat==='patrons'?'Gifts & alliances':'Related entries'}</h2>${grid([...new Set(a.links)])}</div><div class="viewnav">${prev?`<a href="#${prev.id}">← ${esc(prev.title)}</a>`:'<span></span>'}${next?`<a href="#${next.id}">${esc(next.title)} →</a>`:''}</div>`
 sheets()
}
let job
function sheets(){
 clearInterval(job)
 const reduced=matchMedia('(prefers-reduced-motion: reduce)').matches
 const media=[...document.querySelectorAll('[data-sheet]')].map(el=>{
  const [count,src]=D.media[el.dataset.sheet],im=new Image(),ctx=el.getContext('2d')
  const clip=el.width===376
  let paused=reduced||!clip,t=0,loaded=false
  function draw(){
   if(!im.naturalWidth)return
   ctx.clearRect(0,0,el.width,184)
   ctx.drawImage(im,t%8*376+(clip?0:96),Math.floor(t/8)*184,el.width,184,0,0,el.width,184)
  }
  if(clip){
   const btn=el.nextElementSibling
   if(paused)btn.textContent='Play preview'
   btn.onclick=()=>{paused=!paused;btn.textContent=paused?'Play preview':'Pause preview'}
  }
  return ()=>{
   if(!el.offsetWidth||el.getBoundingClientRect().top>innerHeight+180||el.getBoundingClientRect().bottom<0)return
   if(!loaded){loaded=true;im.onload=draw;im.src=src}
   else if(!paused&&im.naturalWidth){t=(t+1)%count;draw()}
  }
 })
 if(media.length){const step=()=>media.forEach(f=>f());step();job=setInterval(step,1000/12)}
}
