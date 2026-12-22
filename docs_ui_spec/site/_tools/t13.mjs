import {send,ev,shot,sleep,done,tree,click,key} from './c.mjs';
const F=l=>l.filter(x=>!x.startsWith('|LabQuantsCalc'));
await send('Emulation.clearDeviceMetricsOverride'); await sleep(2500);
await click(36,357); await sleep(1500);
const t=(await tree()).split('\n'); const i=t.findIndex(l=>/Assay by HPLC/.test(l)); console.log(t[i]);
await click(172,315); await sleep(2500);
await shot('calc_assay_hplc');
console.log('ASSAY',F((await tree()).split('\n')).filter(l=>/^button|^menu|^tab/.test(l)).slice(0,40).join('\n'));
done();
