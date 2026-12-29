export function navigation({startJourney,setProgram,explore,dream,studio,wake}){
 const $=s=>document.querySelector(s),home=$('#home')
 function updateLook(){ $('#homeHole').hidden=$('#selectTrip').value!=='voyage' }
 $('#selectTrip').onchange=updateLook
 function close(){
  document.body.classList.remove('landing','clean','idle')
  home.hidden=true;wake()
 }
 function open(){
  wake();document.body.classList.add('landing');home.hidden=false
  $('#selectTrip').value=$('#program').value
  updateLook()
  home.tabIndex=-1;home.focus({preventScroll:true})
 }
 const logo=$('header section')
 logo.tabIndex=0;logo.setAttribute('role','button');logo.title='Hauptmenü'
 logo.onclick=open
 logo.onkeydown=e=>{if(['Enter',' '].includes(e.key)){e.preventDefault();e.stopPropagation();open()}}
 $('#selectTrip').replaceChildren(...Array.from($('#program').options,o=>o.cloneNode(true)))
 $('#begin').onclick=()=>{setProgram($('#selectTrip').value);close();startJourney()}
 $('#discover').onclick=()=>{close();explore()}
 $('#rest').onclick=()=>{close();dream()}
 $('#design').onclick=()=>{close();studio()}
 $('#listen').onclick=()=>$('#sound').click()
 $('#screen').onclick=()=>$('#full').click()
 $('#detail').onchange=e=>{$('#quality').value=e.target.value;$('#quality').dispatchEvent(new Event('change'))}
 $('#detail').value=$('#quality').value
 $('#quality').addEventListener('change',()=>$('#detail').value=$('#quality').value)
 addEventListener('keydown',e=>{
  if(e.ctrlKey||e.altKey||e.metaKey)return
  if(e.key==='Escape'){
   if(!home.hidden)close()
   else if($('#studio').hidden&&!document.body.classList.contains('clean')&&!document.fullscreenElement)open()
   return
  }
  if(!home.hidden){
   if([' ','Enter','ArrowLeft','ArrowRight','ArrowUp','ArrowDown'].includes(e.key)){e.stopImmediatePropagation();return}
   if(/^[jwdslpbakh1-9]$/i.test(e.key))close()
  }
 },true)
 if(!location.hash)open()
}
