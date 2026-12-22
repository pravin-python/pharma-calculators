import {send,ev,shot,sleep,done,tree,click,key} from './c.mjs';
const F=l=>l.filter(x=>!x.startsWith('|LabQuantsCalc'));
await click(172,330); await sleep(2500); await shot('calc_kf_page');
console.log('KF',F((await tree()).split('\n')).slice(0,60).join('\n'));
console.log(await ev(`JSON.stringify(Object.entries(localStorage).map(([k,v])=>[k,v.slice(0,150)]))`));
done();
