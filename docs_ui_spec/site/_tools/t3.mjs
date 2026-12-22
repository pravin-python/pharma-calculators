import {send,ev,shot,sleep,done,tree,click,key} from './c.mjs';
await click(36,36); await sleep(1500); await shot('rail_logo');
console.log('LOGO', (await tree()).split('\n').slice(0,25).join('\n'));
await click(36,769); await sleep(1500); await shot('rail_more');
console.log('MORE', (await tree()).split('\n').slice(0,30).join('\n'));
done();
