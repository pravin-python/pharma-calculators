import {send,ev,shot,sleep,done,tree,click,key} from './c.mjs';
await click(36,769); await sleep(800); await click(150,770); await sleep(1200);
await click(1230,510); await sleep(1800); await shot('privacy_policy');
console.log((await tree()).split('\n').filter(l=>/^(button|alert|dialog)/.test(l)).join('\n'));
console.log(await ev('location.href'));
done();
