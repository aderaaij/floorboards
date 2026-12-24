
import {load,sub,build,reason,bestPlanNoView,runPlan,random,greedy,killPrice,shuffle,setSeed} from "./duel";
import type {Opt,Pool} from "./duel";
const [place,hb,Bs,variant]=process.argv.slice(2);const src=(variant==="expert"||variant==="dim")?place+"x":place;const B=+Bs;setSeed(5);
let all=load(src+"_big.jsonl",place,h=>h.cost<=+hb&&h.air>=B);
const fix=(q:Pool)=>{if(variant==="plaster")for(const h of q.h)h.view=h.view.map((x,k)=>k<5&&x===6?0:x);
 if(variant==="dim")for(const h of q.h)h.view=h.view.map(x=>Math.min(1,x));
 if(variant==="thunk")return build(q.p,q.h,Array.from({length:q.n},(_,i)=>q.out.slice(i*693,(i+1)*693).map((x,v)=>v%77<37&&x>=100?-1:x)));return q};
all=fix(all);
const ix=shuffle([...Array(all.n).keys()]);const nT=Math.min(2500,Math.floor(all.n*.3));
const T=sub(all,ix.slice(0,nT)),Q=sub(all,ix.slice(nT,nT+6000));
const pc=(x:number,n:number)=>n?Math.round(1000*x/n)/10:null;
type S={ix:Pool,o:Opt,name:string};
const mk=(tr:number[],val:number[]):S=>{const q=sub(Q,tr),w=new Float64Array(q.n).fill(1);let bo:any,bv=-1;
 for(const beta of [0,.05,.2,.5])for(const kappa of [.3,1,2]){const o:Opt={beta,eps:.02,kappa,learn:"all",cap:400};let f=0;for(const i of val)if(reason(q,w,T,i,B,o)>=0)f++;if(f>bv){bv=f;bo=o}}
 return{ix:q,o:bo,name:""}};
const run=(s:S,t:Pool,i:number)=>reason(s.ix,new Float64Array(s.ix.n).fill(1),t,i,B,s.o,-1);
// leave a training hideout out of its own hypotheses: match by reference
const runQ=(s:S,k:number)=>{const w=new Float64Array(s.ix.n).fill(1);const j=s.ix.h.indexOf(Q.h[k]);return reason(s.ix,w,Q,k,B,s.o,j)};
let ht=[...Array(T.n).keys()],hq=[...Array(Q.n).keys()];
const res:any={place,B,hb:+hb,variant,train:Q.n,test:T.n,levels:[]};const Ss:S[]=[],Hs:number[][]=[],plans:any[]=[];
for(let lv=0;lv<5;lv++){
 if(ht.length<20||hq.length<40){res.stopped=[ht.length,hq.length];break}
 const val=ht.slice(0,Math.min(120,Math.floor(ht.length/3))),te=ht.slice(val.length);
 const s=mk(hq,val);Ss.push(s);Hs.push(ht);
 const q=s.ix,plan=bestPlanNoView(q,new Float64Array(q.n).fill(1),B);plans.push(plan);
 let R=0,G=0,F=0,St=0,win=0,lose=0,mins=0,either=0;const f=new Set<number>();
 for(const i of te){const st=run(s,T,i);if(st>=0){St++;mins+=st;f.add(i)}const g=greedy(T,i,B);if(g>=0)G++;if(g>=0||st>=0)either++;if(runPlan(plan,T,i)>=0)F++;for(let k=0;k<20;k++){const r=random(T,i,B);if(r>=0)R+=.05;if(st>=0&&(r<0||st<r))win+=.05;else if(r>=0&&(st<0||r<st))lose+=.05}}
 // bets: one 3x3(x3) window; at once after the look, or after clues for B-6 minutes
 const inWin=(h:any,c:number[])=>[h.seat,h.seat2].some((s:number[])=>s.every((v,k)=>Math.abs(v-c[k])<=1));
 const cs=[...new Map(q.h.map(h=>[h.seat.join(),h.seat])).values()];const hit=cs.map(c=>Uint8Array.from(q.h,h=>inWin(h,c)?1:0));
 const bet=(ix:number[],w:ArrayLike<number>)=>{let b=0,bs=-1;for(let j=0;j<cs.length;j++){let f=0;for(const k of ix)if(hit[j][k])f+=w[k];if(f>bs){bs=f;b=j}}return cs[b]};
 const allK=[...Array(q.n).keys()],fixedBet=bet(allK,new Float64Array(q.n).fill(1));let b0=0,b1=0,b2=0,kp=0;
 const clue=({haystack:["stab","dog"],barrel:["knock","rod"],well:["rod","bush","pot"]} as any)[place];
 const tb=te.slice(0,600);for(const i of tb){if(inWin(T.h[i],fixedBet))b0++;const o1:any={...s.o,kinds:["none"],out:{}};reason(q,new Float64Array(q.n).fill(1),T,i,B,o1);if(inWin(T.h[i],bet(o1.out.ix,o1.out.w)))b1++;
  const o2:any={...s.o,beta:.5,kinds:clue,out:{}};if(reason(q,new Float64Array(q.n).fill(1),T,i,B-6,o2)>=0||inWin(T.h[i],bet(o2.out.ix,o2.out.w)))b2++}
 for(const i of ht)if(killPrice(T,i)>B)kp++;
 const bets=[pc(b0,tb.length),pc(b1,tb.length),pc(b2,tb.length)],never=pc(kp,ht.length);
 const feat:any={};for(const i of ht)for(const [k,v] of Object.entries(T.h[i].feat)){((feat[k]??={})[String(v)]??=0);feat[k][String(v)]+=100/ht.length}
 for(const k in feat)feat[k]=Object.entries(feat[k]).sort((a:any,b:any)=>b[1]-a[1]).slice(0,4).map(([v,x]:any)=>v+":"+Math.round(x)).join(" ");
 res.levels.push({bets,never,seats:Object.entries(ht.reduce((m:any,i)=>{const k=T.h[i].seat.join();m[k]=(m[k]??0)+100/ht.length;return m},{})).sort((a:any,b:any)=>b[1]-a[1]).slice(0,5).map(([k,v]:any)=>k+":"+Math.round(v)).join(" "),hiders:ht.length,trainedOn:hq.length,tested:te.length,random:pc(R,te.length),greedy:pc(G,te.length),blind:pc(F,te.length),step:pc(St,te.length),win:pc(win,te.length),lose:pc(lose,te.length),meanMinutes:Math.round(10*mins/St)/10,opt:[s.o.beta,s.o.kappa],plan:plan.map(a=>a.key).join(" "),cost:Math.round(ht.reduce((a,i)=>a+T.h[i].cost,0)/ht.length*10)/10,feat});
 // the hider keeps to what this searcher missed. From the first answer on also what following the traces misses.
 const base0=[...Array(T.n).keys()],base1=[...Array(Q.n).keys()];
 ht=base0.filter(i=>run(s,T,i)<0&&greedy(T,i,B)<0);hq=base1.filter(i=>runQ(s,i)<0&&greedy(Q,i,B)<0);
}
res.cross=Ss.map(s=>Hs.map(h=>pc(h.filter(i=>run(s,T,i)>=0).length,h.length)));
const names:any={};try{const t=fix(load("tests.jsonl",place));for(let i=0;i<t.n;i++)names[t.h[i].feat.name]=["kill "+killPrice(t,i),t.h[i].air<B?"air "+Math.round(t.h[i].air):"",greedy(t,i,B),...Ss.map(s=>run(s,t,i))].join("/")}catch(e){names.err=String(e)}
res.tests=names;console.log(JSON.stringify(res));
