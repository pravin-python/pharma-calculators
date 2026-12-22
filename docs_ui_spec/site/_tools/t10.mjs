import {send,ev,shot,sleep,done,tree,click,key} from './c.mjs';
const F=l=>l.filter(x=>!x.startsWith('|LabQuantsCalc'));
await ev(`(function(){if(window.__lqS)return;window.__lqS=[];const f=window.fetch;window.fetch=async function(u,o){const rec={u:String(u&&u.url||u),b:o&&typeof o.body==='string'?o.body:null,m:o&&o.method};window.__lqS.push(rec);const r=await f.apply(this,arguments);try{rec.s=r.status;rec.r=await r.clone().text()}catch(e){}return r};const X=XMLHttpRequest.prototype.open;XMLHttpRequest.prototype.open=function(m,u){window.__lqS.push({xhr:u,m});return X.apply(this,arguments)}})()`);
await click(500,205); await sleep(800); // star
await click(1348,31); await sleep(800); // clear search
await shot('after_fav');
console.log('FAV',F((await tree()).split('\n')).slice(10,30).join('\n'));
console.log(await ev(`JSON.stringify(Object.entries(localStorage).map(([k,v])=>[k,v.slice(0,200)]))`));
await click(1148,40);
done();
