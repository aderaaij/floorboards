
import {load,sub,reason,bestPlanNoView,runPlan,random,greedy,killPrice,shuffle,setSeed,P,viewDiff} from "./duel";
import type {Opt} from "./duel";
const [place,file,hb,...bs]=process.argv.slice(2);setSeed(99);const res:any={place,rows:[]};
const all=load(file,place,h=>h.cost<=+hb);res.pool=all.n;
for(const Bs of bs){const B=+Bs;
 const ok=shuffle([...Array(all.n).keys()].filter(i=>all.h[i].air>=B));
 const nT=Math.min(500,Math.floor(ok.length/4)),nV=Math.min(150,Math.floor(ok.length/8));
 const test=sub(all,ok.slice(0,nT)),val=sub(all,ok.slice(nT,nT+nV)),tr=sub(all,ok.slice(nT+nV,nT+nV+2000));
 const w=new Float64Array(tr.n).fill(1);let bo:Opt|null=null,bv=-1;
 for(const beta of [0,.05,.15,.4])for(const kappa of [0,.3,1,2]){for(const eps of [.02,.2]){const o:Opt={beta,eps,kappa,learn:"all",cap:400};let f=0;for(let i=0;i<val.n;i++)if(reason(tr,w,val,i,B,o)>=0)f++;if(f>bv){bv=f;bo=o}}}
 let bl:Opt|null=null;bv=-1;for(const kappa of [0,.3,1,2]){const o:Opt={beta:0,eps:.001,kappa,learn:"miss",cap:2000};let f=0;for(let i=0;i<val.n;i++)if(reason(tr,w,val,i,B,o)>=0)f++;if(f>bv){bv=f;bl=o}}
 const plan=bestPlanNoView(tr,w,B);
 let R=0,G=0,F=0,L=0,S=0,win=0,lose=0,kill=0,only=0;const kinds:Record<string,number>={};
 for(let i=0;i<test.n;i++){const rs=[];for(let k=0;k<20;k++)rs.push(random(test,i,B));R+=rs.filter(x=>x>=0).length/20;
  if(greedy(test,i,B)>=0)G++;if(runPlan(plan,test,i)>=0)F++;if(reason(tr,w,test,i,B,bl!)>=0)L++;const tc:string[]=[];const s=reason(tr,w,test,i,B,bo!,-1,tc);if(s>=0)S++;
  for(const k of tc)kinds[k.replace(/[\d_]+$/,"")]=(kinds[k.replace(/[\d_]+$/,"")]??0)+1;
  for(const r of rs){if(s>=0&&(r<0||s<r))win+=1/20;else if(r>=0&&(s<0||r<s))lose+=1/20}
  if(killPrice(test,i)>B)kill++}
 const pc=(x:number)=>Math.round(1000*x/test.n)/10;
 // bets: a window of 3x3(x3) named after the free look only
 const inWin=(h:any,c:number[])=>[h.seat,h.seat2].some((s:number[])=>s.every((v,k)=>Math.abs(v-c[k])<=1));
 const cs:number[][]=[];const seen=new Set<string>();for(const h of tr.h){const k=h.seat.join();if(!seen.has(k)){seen.add(k);cs.push(h.seat)}}
 const hit=cs.map(c=>tr.h.map(h=>inWin(h,c)));
 const bet=(ws:Float64Array)=>{let b=0,bs=-1;cs.forEach((c,j)=>{let f=0;for(let k=0;k<tr.n;k++)if(hit[j][k])f+=ws[k];if(f>bs){bs=f;b=j}});return b};
 const fixed=bet(w);let b0=0,b1=0,br=0;const kap=bl!.kappa||.3;
 if(B===+bs[0])for(let i=0;i<test.n;i++){if(inWin(test.h[i],cs[fixed]))b0++;br+=cs.filter(c=>inWin(test.h[i],c)).length/cs.length;const ws=new Float64Array(tr.n);for(let k=0;k<tr.n;k++)ws[k]=Math.exp(-kap*viewDiff(tr.h[k].view,test.h[i].view,place));if(inWin(test.h[i],cs[bet(ws)]))b1++}
 res.rows.push({B,eligible:ok.length,train:tr.n,test:test.n,random:pc(R),greedy:pc(G),blindPlan:pc(F),planAfterLook:pc(L),stepwise:pc(S),beatsRandom:pc(win),losesToRandom:pc(lose),notCatchable:pc(kill),bet:B===+bs[0]?[pc(br),pc(b0),pc(b1)]:undefined,opt:[bo!.beta,bo!.kappa,bo!.eps,bl!.kappa],plan:plan.map(a=>a.key).join(" "),kinds});
}
console.log(JSON.stringify(res));
