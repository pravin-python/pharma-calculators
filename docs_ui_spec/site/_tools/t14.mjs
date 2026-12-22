import {send,ev,shot,sleep,done,tree,click,key} from './c.mjs';
const F=l=>l.filter(x=>!x.startsWith('|Back'));
await click(1222,89); await sleep(1500); await shot('import_dialog');
console.log('IMPORT',F((await tree()).split('\n')).slice(0,40).join('\n'));
done();
