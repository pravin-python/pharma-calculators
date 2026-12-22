import {send,ev,shot,sleep,done,tree,click,key} from './c.mjs';
await click(1124,47); await sleep(800); // close import
await click(1120,89); await sleep(2500); // Example
await shot('assay_example');
console.log((await tree()).split('\n').filter(l=>/^(button|alertdialog|dialog)|saved|loaded|snack/i.test(l)).slice(0,20).join('\n'));
await click(1332,89); await sleep(3000); await shot('assay_export_pdf');
console.log('AFTER',(await tree()).split('\n').filter(l=>!/^\|(Back)/.test(l)).slice(0,12).join('\n'));
console.log(JSON.stringify(await ev('window.__lqS.map(x=>({u:x.u||x.xhr,s:x.s}))')));
done();
