import {send,ev,shot,sleep,done} from './c.mjs';
await click0();
async function click0(){}
const r=await ev(`(async()=>{const out=[];for(const q of ['?test=assay&hint=standards','?test=assay','?test=dissolution&hint=samples']){const csv='Sample ID,Area\\nStandard_01,1002.5\\nStandard_02,1004.1\\nAssay_Sample_01,998.2\\n';const r=await fetch('https://api.labquants.com/v1/import/read'+q,{method:'POST',headers:{'Content-Type':'application/octet-stream','X-File-Name':'t.csv'},body:new Blob([csv])});out.push([q,r.status,(await r.text()).slice(0,1500)])}return JSON.stringify(out)})()`);
console.log(r);
done();
