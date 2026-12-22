import {send,ev,shot,sleep,done,tree} from './c.mjs';
await ev(`document.querySelector('flt-semantics-placeholder')?.click()`);
await sleep(2500);
console.log((await tree()).split('\n').slice(0,60).join('\n'));
done();
