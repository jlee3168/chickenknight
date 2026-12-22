const fs=require('fs')
process.chdir(__dirname)
const html=fs.readFileSync('../Chicken Knight Wiki.html','utf8')
const check=`
let outputs=[]
const check=(c,msg)=>{if(!c)throw new Error(msg)}
try{
 for(const page of all){
  current=page.id;article(page)
  check(!main.innerText.includes('undefined')&&!main.innerText.includes('NaN'),page.title+' bad content')
  check(main.querySelector('h1').textContent===page.title,page.title+' title')
 }
 outputs.push('Rendered '+all.length+' articles')
 for(const k in groups){
  current=k;directory(k)
  check(document.querySelectorAll('.card').length===groups[k].length,k+' size')
 }
 current='items';directory(current)
 $('#filter').value='Evolved';$('#filter').onchange({target:$('#filter')})
 check(document.querySelectorAll('.card').length===8,'tier filter')
 filter=''
 q.value='golden apple';q.dispatchEvent(new Event('input'))
 check(main.querySelector('article a').hash==='#item-9','search ranking')
 q.value='';current='build';bag=[];planner()
 $('[data-toggle="9"]').click();$('[data-toggle="17"]').click()
 check($('#report').innerText.includes('1,200')&&Object.fromEntries(stats(bag,0,100,false).values)['HP per second']==='12','apple result')
 $('[data-preset="0"]').click();check(bag.length===11,'preset')
 $('[data-clear]').click()
 toggle(0);toggle(34);check(bag.length===1,'exclusive curse')
 for(let i=1;i<=20;i++)toggle(i)
 check(bag.length===20,'capacity')
 $('[data-clear]').click()
 outputs.push('Filters, search, capacity, preset and stacking passed')
 current='foe-mage';article(pages[current])
 document.querySelector('[data-play]').click()
 check(document.querySelector('[data-play]').textContent==='Play preview','pause preview')
 outputs.push('Preview controls passed')
}catch(e){outputs.push('FAIL '+e.stack)}
document.body.replaceChildren(document.createTextNode(outputs.join(' / ')))
`
fs.writeFileSync('test.html',html.replace('</body>',()=>'<script>'+check+'</script></body>'))
fs.writeFileSync('small.html','<body style="margin:0; background:black">'+['home','item-9','build'].map(id=>'<iframe style="border:none" width="390" height="870" src="../Chicken%20Knight%20Wiki.html#'+id+'"></iframe>').join('')+'</body>')
