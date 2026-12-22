import {send,ev,shot,sleep,done,tree,click,key} from './c.mjs';
const F=l=>l.filter(x=>!x.startsWith('|LabQuantsCalc'));
// scroll sidebar bottom to see other sections
await send('Input.dispatchMouseEvent',{type:'mouseWheel',x:190,y:500,deltaX:0,deltaY:6000});
await sleep(800); await shot('sidebar_list_bottom');
// close sidebar, go top
await click(36,618); await sleep(600);
// what it does
await click(258,330); await sleep(1200); await shot('what_it_does');
console.log('WID',F((await tree()).split('\n')).slice(0,20).join('\n'));
done();
