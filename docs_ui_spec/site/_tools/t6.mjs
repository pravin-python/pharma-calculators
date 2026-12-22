import {send,ev,shot,sleep,done,tree,click,key} from './c.mjs';
const T=async(n)=>{await sleep(1200);await shot(n);const t=(await tree()).split('\n');console.log('##',n);console.log(t.filter(l=>!l.startsWith('|LabQuantsCalc')&&!/^\|(About|Close)/.test(l)).slice(0,22).join('\n'))};
await click(982,719); await sleep(800); // Done
for(const [y,n] of [[157,'rail_a'],[207,'rail_b'],[257,'rail_c'],[307,'rail_d'],[357,'rail_e'],[407,'rail_f'],[457,'rail_g'],[507,'rail_h'],[618,'rail_panel']]){
  await click(36,y); await T(n);
}
done();
