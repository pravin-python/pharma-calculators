import {send,ev,shot,sleep,done,tree,click,key} from './c.mjs';
const T=async(n)=>{await sleep(1200);await shot(n);const t=(await tree()).split('\n');console.log('##',n);console.log(t.filter(l=>!l.startsWith('|LabQuantsCalc')).slice(0,40).join('\n'))};
await click(150,770); await T('about_dialog');
await key('Escape'); await sleep(800);
await click(36,719); await T('rail_darkmode');
await click(36,719); await sleep(800);
await click(36,669); await T('rail_theme');
done();
