import {send,ev,shot,sleep,done,tree,click,key} from './c.mjs';
const F=l=>l.filter(x=>!x.startsWith('|LabQuantsCalc'));
await click(634,456); await sleep(600); // Close dialog
await click(36,89); await sleep(800);
await click(1100,31); await sleep(600);
await send('Input.insertText',{text:'karl'}); await sleep(1200);
await shot('search_karl');
console.log('SEARCH',F((await tree()).split('\n')).slice(0,40).join('\n'));
done();
