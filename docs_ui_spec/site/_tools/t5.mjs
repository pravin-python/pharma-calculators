import {send,ev,shot,sleep,done,tree,click,key} from './c.mjs';
const t=(await tree()).split('\n'); console.log(t.slice(30).join('\n'));
await shot('theme_dialog');
done();
