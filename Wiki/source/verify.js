function check(ok,msg){if(!ok)throw Error(msg)}
for(const a of Object.values(pages)){
 for(const k of a.links)check(pages[k]||cats[k]||k==='build',a.id+' broken link '+k)
 check(a.title&&a.desc&&a.parts.every(v=>v[1]),a.id+' missing text')
 for(const m of a.moves||[])check(D.media[m.key]&&m.desc&&m.tip,'move '+m.key)
}
for(const i of D.items){
 check(i.icon.startsWith('data:image/png;')&&i.description&&pages['item-'+i.id].parts[0][1],i.name)
 check(i.id<40||Object.keys(i.stats).every(k=>statHelp[k]),'Unknown stat '+i.name)
}
for(let i=0;i<10;i++){
 const members=getSet(i).map(o=>o.id).filter(id=>id!==35&&id!==38)
 check(members.length===D.sets[i].effects.length+2&&D.sets[i].effects.length===D.sets[i].bonuses.length,'Set maximum '+i)
 for(let j=1;j<=members.length;j++){
  const ids=members.slice(0,j)
  const {counts,values}=stats(ids,0,100,false)
  check(counts[i]===j&&values.every(row=>!String(row[1]).includes('NaN')),'Set '+i)
 }
}
const val=(ids,k,h=100,x=false)=>Object.fromEntries(stats(ids,0,h,x).values)[k]
check(val([2,17,24,25,27,44,45,46,70],'HP per second')==='5.96','Sun Guard 9 pc')
check(val([9,17],'HP per second')==='12','apple')
check(val([8,53],'Razer / tick')==='12.5','bleed')
check(val([11,4,29],'Crit chance')==='15%','crit')
check(val([30,25],'Shield cap')==='200','shield')
check(val([18,26],'Orbit').startsWith('4 rocks'),'orbit')
check(val([23],'Attack damage',100,true)==='40','XP')
check(val([2,67,1,18,26,31],'Contact per tick')==='23.5','thorns')
for(let b=0;b<4;b++)for(let i=0;i<D.items.length;i++)for(let h of [100,50,45,25]){
 const ids=D.items.slice(i,i+20).map(x=>x.id)
 check(!JSON.stringify(stats(ids,b,h,h<100)).includes('NaN'),'invalid total')
}
console.log('Checked',Object.keys(pages).length,'pages,',D.items.length,'items,',Object.keys(D.media).length,'game media sheets')
