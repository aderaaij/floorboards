
import {load,sub,reason,bestPlanNoView,runPlan,random,greedy,shuffle,setSeed} from "./duel";
import type {Opt,Pool,Act} from "./duel";
const [place,file,hb,Bs,variant]=process.argv.slice(2);const B=+Bs;setSeed(7);
let all=load(file,place,h=>h.cost<=+hb&&h.air>=B);
if(variant==="plaster"){for(const h of all.h)h.view=h.view.map((x,k)=>k<5&&x===6?0:x)}
if(variant==="thunk"){all=(()=>{const rows=[];for(let i=0;i<all.n;i++){const r=Array.from(all.out.subarray(i*693,(i+1)*693),(x,v)=>v%77<37&&x>=100?-1:x);rows.push(r)}const {build}=require("./duel");return build(all.p,all.h,rows)})()}
const smart:number[]=[],rest:number[]=[];for(let i=0;i<all.n;i++)(greedy(all,i,B)<0?smart:rest).push(i);
shuffle(smart);shuffle(rest);
const ns=Math.min(1000,smart.length),nr=Math.min(1600-ns,rest.length);
const ix=[...smart.slice(0,ns),...rest.slice(0,nr)];const q:Pool=sub(all,ix);const n=q.n;
const U=()=>new Float64Array(n).fill(1/n);
const lo:Opt={beta:.1,eps:.02,kappa:1,learn:"all",cap:300},hi:Opt={beta:.1,eps:0,kappa:Infinity,learn:"all",cap:99999};
type Srch=(w:Float64Array)=>{f:Uint8Array,plan?:string[]};
const S:Record<string,Srch>={
 blind:w=>{const p=bestPlanNoView(q,w,B);const f=new Uint8Array(n);for(let i=0;i<n;i++)f[i]=runPlan(p,q,i)>=0?1:0;return{f,plan:p.map(a=>a.key)}},
 stepLow:w=>{const f=new Uint8Array(n);for(let i=0;i<n;i++)f[i]=reason(q,w,q,i,B,lo,i)>=0?1:0;return{f}},
 stepHigh:w=>{const f=new Uint8Array(n);const w2=w.map(x=>Math.max(x,1e-12)) as Float64Array;for(let i=0;i<n;i++)f[i]=reason(q,w2,q,i,B,hi)>=0?1:0;return{f}}};
const dot=(w:Float64Array,f:ArrayLike<number>)=>{let s=0,t=0;for(let i=0;i<n;i++){s+=w[i]*f[i];t+=w[i]}return s/t};
const eff=(w:Float64Array)=>{let t=0,h=0;for(const x of w)t+=x;for(const x of w)if(x>0)h-=x/t*Math.log(x/t);return Math.exp(h)};
const r1=(x:number)=>Math.round(x*1000)/10;
const res:any={place,B,hb:+hb,variant,legal:all.n,survivesGreedy:r1(smart.length/all.n),pool:n};
for(const m of ["blind"]){
 // literal answers back and forth
 let w=U();const seq:number[]=[];const alive=new Uint8Array(n).fill(1);const left:number[]=[];
 for(let r=0;r<7;r++){const {f}=S[m](w);seq.push(r1(dot(w,f)));for(let i=0;i<n;i++)if(f[i])alive[i]=0;left.push(alive.reduce((a,b)=>a+b,0));
  let c=0;for(let i=0;i<n;i++)if(!f[i])c++;seq.push(c?0:100);if(!c)break;for(let i=0;i<n;i++)w[i]=f[i]?0:1/c}
 // slow answers: multiplicative weights
 const T=m==="blind"?300:40,eta=m==="blind"?.25:.6;w=U();const avg=new Float64Array(n),cnt=new Float64Array(n);let play=0;const last:number[]=[];const kinds:Record<string,number>={};let jac=0,prev:Set<string>|null=null;
 for(let r=0;r<T;r++){const {f,plan}=S[m](w);const v=dot(w,f);play+=v/T;if(r>=T/2)last.push(v);let t=0;for(const x of w)t+=x;for(let i=0;i<n;i++){avg[i]+=w[i]/t/T;cnt[i]+=f[i]/T}
  if(plan){if(r>=T-6)console.error(plan.join(" "));const s=new Set(plan);if(prev&&r>=T/2){const c=[...s].filter(x=>prev!.has(x)).length;jac+=c/(s.size+prev.size-c)/(T/2)}prev=s;if(r>=T/2)for(const k of plan){const a=k.replace(/[\d_]+$/,"");kinds[a]=(kinds[a]??0)+1/(T/2)}}
  for(let i=0;i<n;i++)w[i]*=Math.exp(-eta*f[i])}
 const against=S[m](avg).f;const e=eff(avg);
 const order=[...avg.keys()].sort((a,b)=>avg[b]-avg[a]);
 let rr=0,gg=0,wt=0;const smp=order.slice(0,400);for(const i of smp){wt+=avg[i];let k=0;for(let z=0;z<20;z++)if(random(q,i,B)>=0)k++;rr+=avg[i]*k/20;if(greedy(q,i,B)>=0)gg+=avg[i]}
 const bl=S.blind(avg).f;const min=Math.min(...cnt);
 const feat:Record<string,Record<string,number>>={};for(let i=0;i<n;i++)for(const [k,v] of Object.entries(q.h[i].feat)){((feat[k]??={})[String(v)]??=0);feat[k][String(v)]+=avg[i]}
 const base:any={};for(let i=0;i<n;i++)for(const [k,v] of Object.entries(q.h[i].feat)){((base[k]??={})[String(v)]??=0);base[k][String(v)]+=1/n}
 const shift:any={};for(const k in feat){shift[k]=Object.entries(feat[k]).sort((a,b)=>b[1]-a[1]).slice(0,5).map(([v,x])=>v+":"+Math.round(x*100)+"%("+Math.round(base[k][v]*100)+")").join(" ")}
 res[m]={backAndForth:seq.join(" "),neverFoundYet:left.join(" "),valueLate:r1(last.reduce((a,b)=>a+b,0)/last.length),searcherVsAverageHider:r1(dot(avg,against)),bestSingleHideoutFound:r1(min),effHideouts:Math.round(e),topShare:r1(avg[order[0]]),samePlan:plan2(jac),kinds,blindVsAdapted:r1(dot(avg,bl)),greedyVsAdapted:r1(gg/wt),randomVsAdapted:r1(rr/wt),meanCost:Math.round(10*dot(avg,q.h.map(h=>h.cost)))/10,shift}
}
function plan2(x:number){return Math.round(x*100)/100}
console.log(JSON.stringify(res));
