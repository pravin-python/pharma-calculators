import {send,ev,shot,sleep,done,tree,click,key} from './c.mjs';
await shot('sidebar_list_open');
const t=(await tree()).split('\n');console.log(t.filter(l=>!l.startsWith('|LabQuantsCalc')).slice(0,40).join('\n'));
done();
