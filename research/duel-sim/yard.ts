// Whole yards: searchers and hiders over the barrel and the haystack together. Yards come from sim/yards.gd.
//   bun yard.ts <file.jsonl> <what> [json options]      what: skill | race | bait | ladder (both sides adapt)
// Options: B minutes, P prices, dim (all marks look alike), seed, n (pool), rounds.
import {readFileSync} from "fs";
let sd=1;export const rnd=()=>{sd=(sd*1664525+1013904223)>>>0;return sd/4294967296};export const setSeed=(s:number)=>{sd=s>>>0};
const pick=<T>(a:T[])=>a[Math.floor(rnd()*a.length)];
export const shuffle=<T>(a:T[])=>{for(let i=a.length-1;i>0;i--){const j=Math.floor(rnd()*(i+1));[a[i],a[j]]=[a[j],a[i]]}return a};
const HV=693,GV=47,V=HV+6*GV;
export const cfg={B:24,WALK:2,P:{stab:2,dig:5,dog:2,cart:5,rod:2,knock:1,prise:6,chop:7,pour:3} as Record<string,number>,dim:false};
export type H={where:number,air:number,cost:number,seat:number[],feat:any,vh:number[],vb:number[]};
export type Pool={n:number,h:H[],out:Int32Array,id:Int32Array};
const maps=Array.from({length:V},()=>new Map<number,number>([[-1,0]]));
let clean:{vh:number[],vb:number[],row:Int32Array};
const mk=(h:H[],rows:Int32Array[]):Pool=>{const n=h.length,out=new Int32Array(n*V),id=new Int32Array(n*V);
 for(let i=0;i<n;i++)for(let v=0;v<V;v++){const t=rows[i][v];out[i*V+v]=t;const m=maps[v];let k=m.get(t);if(k===undefined){k=m.size;m.set(t,k)}id[i*V+v]=k}return{n,h,out,id}};
const row=(r:any)=>{const o=new Int32Array(V);o.set(r.haystack.out,0);o.set(r.barrel.out,HV);return o};
const dimv=(v:number[])=>cfg.dim?v.map((x,i)=>i===0||i===16?x:Math.min(x,1)):v;
export function load(file:string,max=1e9):Pool{const h:H[]=[],rows:Int32Array[]=[];let first=true;
 for(const l of readFileSync(file,"utf8").split("\n")){if(!l)continue;const r=JSON.parse(l);
  if(r.untouched){if(!clean)clean={vh:dimv(r.untouched.haystack.view),vb:r.untouched.barrel.view,row:row(r.untouched)};continue}
  if(h.length>=max)break;rows.push(row(r));h.push({where:r.where==="haystack"?0:1,air:r.air,cost:r.cost,seat:r.seat,feat:r.feat,vh:dimv(r.haystack.view),vb:r.barrel.view})}
 return mk(h,rows)}
export const sub=(q:Pool,ix:number[]):Pool=>mk(ix.map(i=>q.h[i]),ix.map(i=>q.out.subarray(i*V,(i+1)*V) as Int32Array));
export const join=(a:Pool,b:Pool)=>mk([...a.h,...b.h],[...Array(a.n).keys()].map(i=>a.out.subarray(i*V,(i+1)*V) as Int32Array).concat([...Array(b.n).keys()].map(i=>b.out.subarray(i*V,(i+1)*V) as Int32Array)));
// the same hider, the other place untouched
export const strip=(q:Pool,ix:number[])=>mk(ix.map(i=>{const h=q.h[i];return h.where===0?{...h,vb:clean.vb,feat:{...h.feat,bait:"none"}}:{...h,vh:clean.vh,feat:{...h.feat,bait:"none"}}}),
 ix.map(i=>{const r=q.out.slice(i*V,(i+1)*V);if(q.h[i].where===0)r.set(clean.row.subarray(HV),HV);else r.set(clean.row.subarray(0,HV),0);return r}));
export type S={here:number,gl:number,gr:number,g:number,used:Set<string>};
export type A={v:number,price:number,kind:string,key:string,p:number};
const start=():S=>({here:-1,gl:0,gr:0,g:0,used:new Set()});
export function acts(s:S):A[]{const o:A[]=[];const P=cfg.P;
 const w0=s.here===1?cfg.WALK:0,w1=s.here===0?cfg.WALK:0,b=(s.gl*3+s.gr)*77,c=HV+s.g*GV;
 const add=(v:number,kind:string,key:string,p:number)=>{if(!s.used.has(key))o.push({v,price:P[kind]+(p?w1:w0),kind,key,p})};
 for(let i=0;i<33;i++){add(b+i,"stab","s"+i,0);add(b+33+i,"dig","d"+i,0)}
 add(b+66,"dog","dog"+s.gl+s.gr,0);if(s.gl<2)add(b+67,"cart","cl"+s.gl,0);if(s.gr<2)add(b+68,"cart","cr"+s.gr,0);
 for(let i=0;i<3;i++){add(c+i,"rod","r"+i,1);add(c+43+i,"chop","c"+i,1)}
 for(let i=0;i<20;i++){add(c+3+i,"knock","k"+s.g+"_"+i,1);add(c+23+i,"prise","p"+i,1)}
 if(s.g<5)add(c+46,"pour","w"+s.g,1);return o}
const step=(s:S,a:A):S=>{const u=new Set(s.used);u.add(a.key);return{here:a.p,gl:s.gl+ +a.key.startsWith("cl"),gr:s.gr+ +a.key.startsWith("cr"),g:s.g+ +(a.kind==="pour"),used:u}};
export const diff=(a:H,b:H)=>{let d=Math.abs(a.vb[0]-b.vb[0])*.7+(a.vb[1]!==b.vb[1]?1.5:0)+(a.vb[2]!==b.vb[2]?2:0);
 for(let k=0;k<a.vh.length;k++)if(a.vh[k]!==b.vh[k])d+=Math.min(2,Math.abs(a.vh[k]-b.vh[k]));return d};
export type Opt={beta:number,eps:number,kappa:number,cap:number,kinds?:string[]};
const stamp=new Float64Array(60000),touched=new Int32Array(60000);
// Reasoning searcher: hypotheses q with weights w0, the truth is hideout i of t. Minutes when found, or -1.
export function reason(q:Pool,w0:ArrayLike<number>,t:Pool,i:number,o:Opt,skip=-1,D?:Float32Array,trace?:A[]):number{
 const w=new Float64Array(q.n);let ix:number[]=[],mx=0;
 for(let k=0;k<q.n;k++){if(k===skip||w0[k]<=0)continue;w[k]=w0[k]*Math.exp(-o.kappa*(D?D[i*q.n+k]:diff(q.h[k],t.h[i])));if(w[k]>mx)mx=w[k]}
 for(let k=0;k<q.n;k++)if(w[k]>mx*1e-7)ix.push(k);if(ix.length>o.cap){ix.sort((a,b)=>w[b]-w[a]);ix.length=o.cap}
 let s=start(),left=cfg.B,cough=false;const air=t.h[i].air;
 for(let turn=0;turn<60;turn++){let tot=0;for(const k of ix)tot+=w[k];if(!(tot>0)){for(const k of ix)w[k]=1;tot=ix.length||1}
  let best:A|null=null,bs=-1;
  for(const a of acts(s)){if(a.price>left||(o.kinds&&!o.kinds.includes(a.kind)))continue;let nt=0;
   for(const k of ix){const id=q.id[k*V+a.v];if(stamp[id]===0)touched[nt++]=id;stamp[id]+=w[k]}
   let h=0;if(o.beta>0&&left-a.price>=2)for(let z=0;z<nt;z++){const x=stamp[touched[z]]/tot;if(x>0)h-=x*Math.log(x)}
   let sc=(stamp[0]/tot+o.beta*h)/a.price;for(let z=0;z<nt;z++)stamp[touched[z]]=0;
   sc*=1+1e-6*rnd();if(sc>bs){bs=sc;best=a}}
  if(!best)return -1;if(trace)trace.push(best);left-=best.price;const got=t.id[i*V+best.v];if(got===0)return cfg.B-left;
  const el=cfg.B-left;const now=!cough&&air<=el;
  for(const k of ix){if(q.id[k*V+best.v]!==got)w[k]*=o.eps;if(now){if(q.h[k].where!==t.h[i].where)w[k]*=1e-6;if(q.h[k].air>el)w[k]*=.2}else if(!cough&&q.h[k].air<=el&&q.h[k].air>el-best.price)w[k]*=o.eps}
  if(now)cough=true;s=step(s,best)}
 return -1}
export function plan(q:Pool,w:ArrayLike<number>){const alive=Float64Array.from(w);let s=start(),left=cfg.B;const p:A[]=[];
 for(;;){let best:A|null=null,bs=0;for(const a of acts(s)){if(a.price>left)continue;let f=0;for(let k=0;k<q.n;k++)if(alive[k]>0&&q.id[k*V+a.v]===0)f+=alive[k];if(f/a.price>bs){bs=f/a.price;best=a}}
  if(!best)return p;p.push(best);left-=best.price;for(let k=0;k<q.n;k++)if(q.id[k*V+best.v]===0)alive[k]=0;s=step(s,best)}}
export const runPlan=(p:A[],t:Pool,i:number)=>{let c=0;for(const a of p){c+=a.price;if(t.id[i*V+a.v]===0)return c}return -1};
export function random(t:Pool,i:number){let s=start(),left=cfg.B;for(;;){const ok=acts(s).filter(a=>a.price<=left&&t.out[i*V+a.v]!==-2);if(!ok.length)return -1;
 let p=s.here<0?(rnd()<.5?0:1):rnd()<.12?1-s.here:s.here;let o=ok.filter(a=>a.p===p);if(!o.length)o=ok;const kinds=[...new Set(o.map(a=>a.kind))];const k=pick(kinds);const a=pick(o.filter(a=>a.kind===k));
 left-=a.price;if(t.id[i*V+a.v]===0)return cfg.B-left;s=step(s,a)}}
// Follows what shows, the most disturbed place first, and what it leads to. Then the usual spots.
const SH=[[6,10],[5,11],[4,12],[3,13],[2,14],[1,15],[1,15],[1,15],[1,15]];
const line=(side:number,n:number)=>side===0?n-1:side===1?8+n:18+n-1; // left rows 0-8, right rows 9-17, columns 18-32
export function follow(t:Pool,i:number){let s=start(),left=cfg.B,res=0;const h=t.h[i];
 const go=(key:string)=>{const a=acts(s).find(a=>a.key===key);if(!a||a.price>left)return null;const o=t.out[i*V+a.v];if(o===-2)return null;left-=a.price;s=step(s,a);if(o===-1&&!res)res=cfg.B-left;return o};
 const marks:[number,string][]=[];let ts=0;h.vh.forEach((k,j)=>{if(!k||j<17)return;const x=j%17,y=(j/17)|0,sh=SH[y-1]??[1,15];ts+=Math.min(k,2);let top=1;while(top<=9&&(SH[top-1][0]>x||SH[top-1][1]<x))top++;
  const dl=x-sh[0],dr=sh[1]-x,du=y-top,b=Math.min(dl,dr,du);marks.push([k*100+y,"s"+(b===dl?line(0,y):b===dr?line(1,y):line(2,x))])});marks.sort((a,b)=>b[0]-a[0]);
 const tb=h.vb[1]*2+h.vb[2]*3+Math.abs(h.vb[0]-clean.vb[0])/2;
 const hay=()=>{for(const [,k] of marks){const o=go(k);if(res)return;if(o!==null&&(o>=1000&&o<2000||o%20>=2)&&!s.used.has("d"+k.slice(1))&&left>=cfg.P.dig){go("d"+k.slice(1));if(res)return}}};
 const bar=()=>{for(const c of [1,0,2]){const o=go("r"+c);if(res)return;if(o!==null&&o<12){go("c"+c);if(res)return}}
  for(const y of [9,5,7,3])for(const e of [0,10]){const o=go("k"+s.g+"_"+(e+y));if(o===1){go("p"+(e+y));if(res)return}}};
 if(ts===tb?rnd()<.5:ts>tb){hay();if(!res)bar()}else{bar();if(!res)hay()}
 if(!res)for(const k of [line(0,6),line(1,6),line(2,8),line(0,5),line(1,5),line(2,7),line(2,9),line(0,8),line(1,8)]){go("s"+k);if(res)break}
 return res||-1}
const pc=(x:number,n:number)=>n?Math.round(1000*x/n)/10:0;
const lo=(o:Partial<Opt>={}):Opt=>({beta:.1,eps:.02,kappa:.5,cap:400,...o});
export function tune(q:Pool,t:Pool,ix:number[]){let bo=lo(),bv=-1;const w=new Float64Array(q.n).fill(1);for(const beta of [.03,.1,.3])for(const kappa of [.15,.5,1]){const o=lo({beta,kappa});let f=0;for(const i of ix)if(reason(q,w,t,i,o)>=0)f++;if(f>bv){bv=f;bo=o}}return bo}
const tally=(m:Record<string,number>,k:string,x=1)=>{m[k]=(m[k]??0)+x};
const top=(m:Record<string,number>,n=6,s=100)=>Object.entries(m).sort((a,b)=>b[1]-a[1]).slice(0,n).map(([k,v])=>k+":"+Math.round(v*s*10)/10).join(" ");

if(import.meta.main){const [file,what,js]=process.argv.slice(2);const opt:any=js?JSON.parse(js):{};if(opt.B)cfg.B=opt.B;if(opt.WALK!==undefined)cfg.WALK=opt.WALK;if(opt.P)Object.assign(cfg.P,opt.P);if(opt.dim)cfg.dim=true;setSeed(opt.seed??3);
 const all=load(file);const res:any={what,B:cfg.B,...opt,yards:all.n};
 if(what==="skill"||what==="bait"){const ix=shuffle([...Array(all.n).keys()]);const nt=Math.min(opt.t??800,all.n>>2),nv=120;const T=sub(all,ix.slice(0,nt)),VV=sub(all,ix.slice(nt,nt+nv)),Q=sub(all,ix.slice(nt+nv,nt+nv+(opt.n??5000)));
  const w=new Float64Array(Q.n).fill(1),o=tune(Q,VV,[...Array(VV.n).keys()]),pl=plan(Q,w);res.opt=[o.beta,o.kappa];
  const rows:any[]=[];for(let i=0;i<T.n;i++){let r=0;for(let k=0;k<20;k++)if(random(T,i)>=0)r+=.05;rows.push({r,f:follow(T,i)>=0,p:runPlan(pl,T,i)>=0,s:reason(Q,w,T,i,o),h:T.h[i]})}
  const line=(R:any[])=>({n:R.length,random:pc(R.reduce((a,x)=>a+x.r,0),R.length),follow:pc(R.filter(x=>x.f).length,R.length),plan:pc(R.filter(x=>x.p).length,R.length),reason:pc(R.filter(x=>x.s>=0).length,R.length),minutes:Math.round(R.filter(x=>x.s>=0).reduce((a,x)=>a+x.s,0)/Math.max(1,R.filter(x=>x.s>=0).length)*10)/10});
  res.all=line(rows);res.good=line(rows.filter(x=>!x.f&&!x.p));res.inHay=line(rows.filter(x=>x.h.where===0));res.inBarrel=line(rows.filter(x=>x.h.where===1));
  res.goodHay=line(rows.filter(x=>x.h.where===0&&!x.f&&!x.p));res.goodBarrel=line(rows.filter(x=>x.h.where===1&&!x.f&&!x.p));
  if(what==="bait"){ // the same hiders with and without the work in the other place; the searcher expects both
   const bx=[...Array(all.n).keys()].filter(i=>all.h[i].feat.bait!=="none"),qx=ix.slice(nt+nv).filter(i=>all.h[i].feat.bait!=="none").slice(0,1500);
   const Q2=join(Q,strip(all,qx)),w2=new Float64Array(Q2.n).fill(1),tx=ix.slice(0,nt).filter(i=>all.h[i].feat.bait!=="none"),W=sub(all,tx),N=strip(all,tx);
   const g:any={};for(let i=0;i<W.n;i++){const a=reason(Q2,w2,W,i,o)>=0,b=reason(Q2,w2,N,i,o)>=0,fa=follow(W,i)>=0,fb=follow(N,i)>=0;const h=W.h[i];for(const k of ["all",h.where?"barrel":"haystack",(h.where?"barrel":"haystack")+"+"+h.feat.bait]){const x=g[k]??={n:0,w:0,o:0,fw:0,fo:0,saved:0,betrayed:0};x.n++;x.w+=+a;x.o+=+b;x.fw+=+fa;x.fo+=+fb;x.saved+=+(b&&!a);x.betrayed+=+(a&&!b)}}
   for(const k in g){const x=g[k];g[k]={n:x.n,reasonWith:pc(x.w,x.n),reasonWithout:pc(x.o,x.n),followWith:pc(x.fw,x.n),followWithout:pc(x.fo,x.n),savedByBait:pc(x.saved,x.n),betrayed:pc(x.betrayed,x.n)}}res.bait=g}}
 if(what==="race"){ // slow answers on both sides: weights over the hideouts fall whenever one is found
  const n=Math.min(opt.n??1500,all.n);const q=sub(all,shuffle([...Array(all.n).keys()]).slice(0,n));const o=lo({beta:opt.beta??.1,kappa:opt.kappa??.5,cap:300});
  const D=new Float32Array(n*n);for(let i=0;i<n;i++)for(let k=0;k<i;k++)D[i*n+k]=D[k*n+i]=diff(q.h[i],q.h[k]);
  let w=new Float64Array(n).fill(1);const T=opt.rounds??24,eta=opt.eta??.5,avg=new Float64Array(n),found=new Float64Array(n);const seq:number[]=[],share:number[]=[],kinds:Record<string,number>={},firsts:Record<string,number>={};
  for(let r=0;r<T;r++){let t=0,f=0,hy=0;for(const x of w)t+=x;const hit=new Uint8Array(n);
   for(let i=0;i<n;i++){const tc:A[]=[];const c=reason(q,w,q,i,o,i,D,tc)>=0;hit[i]=+c;f+=w[i]/t*+c;if(!q.h[i].where)hy+=w[i]/t;if(r>=T/2){avg[i]+=w[i]/t/(T/2);found[i]+=+c/(T/2);for(const a of tc)tally(kinds,a.kind,w[i]/t/(T/2)*a.price/cfg.B);tally(firsts,tc[0].key,w[i]/t/(T/2))}}
   seq.push(pc(f,1));share.push(pc(hy,1));for(let i=0;i<n;i++)w[i]*=Math.exp(-eta*hit[i])}
  let ent=0;for(const x of avg)if(x>0)ent-=x*Math.log(x);const seats:any={},bait:any={},base:any={},inn:any={},cost:any={};
  let rr=0,ff=0,pp=0;const pl=plan(q,avg);const at=q.h.map((h,i)=>i).filter(i=>avg[i]>0);
  for(const i of at){const h=q.h[i],b=(h.where?"B ":"H ");tally(seats,b+h.seat.join(","),avg[i]);tally(bait,b+h.feat.bait,avg[i]);tally(base,b+h.feat.bait,1/n);tally(inn,b+(h.feat.hose?"hose":h.feat.board?"board":"plain"),avg[i]);tally(cost,String(Math.floor(h.cost/8)*8),avg[i]);
   ff+=avg[i]*+(follow(q,i)>=0);pp+=avg[i]*+(runPlan(pl,q,i)>=0);for(let k=0;k<10;k++)rr+=avg[i]*.1*+(random(q,i)>=0)}
  res.found=seq.join(" ");res.hayShare=share.join(" ");res.late=pc(seq.slice(T/2).reduce((a,b)=>a+b,0)/(T/2)/100,1);res.random=pc(rr,1);res.follow=pc(ff,1);res.plan=pc(pp,1);res.effective=Math.round(Math.exp(ent));res.seats=top(seats,8);res.bait=top(bait,8);res.base=top(base,8);res.kind=top(inn);res.cost=top(cost);res.minutesOn=top(kinds,9);res.firstAction=top(firsts,8);
  const never=[...found.keys()].filter(i=>found[i]===0);res.neverFound=pc(never.length,n);}
 if(what==="ladder"){ // both sides adapt: hiders drift to what was missed, in the searcher's experience (Q) and among those tested (T) alike
  const ix=shuffle([...Array(all.n).keys()]),nt=Math.min(opt.t??700,all.n>>2);const T=sub(all,ix.slice(0,nt)),Q=sub(all,ix.slice(nt,nt+(opt.n??2200)));
  const wT=new Float64Array(T.n).fill(1),wQ=new Float64Array(Q.n).fill(1),eta=opt.eta??1.5,rounds=opt.rounds??6;const cum=(w:Float64Array)=>w.reduce((a,b)=>a+b,0);res.rows=[];
  const fT=[...Array(T.n).keys()].map(i=>+(follow(T,i)>=0)),fQ=[...Array(Q.n).keys()].map(i=>+(follow(Q,i)>=0)),rT=[...Array(T.n).keys()].map(i=>{let r=0;for(let k=0;k<20;k++)r+=.05*+(random(T,i)>=0);return r});
  const bx=[...Array(T.n).keys()].filter(i=>T.h[i].feat.bait!=="none"),Tw=strip(T,bx); // the same hiders without their bait
  let o=lo({cap:300,beta:.3,kappa:.3});
  for(let r=0;r<rounds;r++){if(r%2===0){let bv=-1,bo=o;const val=[...Array(Math.min(150,Q.n)).keys()];for(const beta of [.1,.3])for(const kappa of [.15,.5]){const c=lo({cap:300,beta,kappa});let f=0;for(const i of val)if(wQ[i]>0)f+=wQ[i]*+(reason(Q,wQ,Q,i,c,i)>=0);if(f>bv){bv=f;bo=c}}o=bo}
   const pl=plan(Q,wQ),tot=cum(wT);let R=0,F=0,P=0,X=0,hay=0,mins=0,HF=0,BF=0,un=0,uf=0,ba=0,bf=0;const seat:any={},bait:any={},kinds:any={},cost={c:0,a:0,j:0};
   const hit:number[]=[];for(let i=0;i<T.n;i++){const tc:A[]=[];const m=reason(Q,wQ,T,i,o,-1,undefined,tc),s=+(m>=0),p=+(runPlan(pl,T,i)>=0),x=wT[i]/tot,h=T.h[i];R+=x*s;F+=x*fT[i];P+=x*p;X+=x*rT[i];if(s)mins+=x*m;if(h.where===0){hay+=x;HF+=x*s}else BF+=x*s;
    if(h.feat.bait==="none"){un+=x;uf+=x*s}else{ba+=x;bf+=x*s}tally(seat,(h.where?"B":"H")+h.seat.join(","),x);cost.c+=x*h.cost;for(const a of tc)tally(kinds,a.kind,x*a.price);cost.a+=x*tc.length;cost.j+=x*h.feat.jobs;hit.push(.7*s+.15*fT[i]+.15*p)}
   const tw:any={};bx.forEach((i,j)=>{const a=1-(+(reason(Q,wQ,T,i,o)>=0)),b=1-(+(reason(Q,wQ,Tw,j,o)>=0));for(const k of ["all",T.h[i].where?"barrel":"haystack"]){const x=tw[k]??={w:0,a:0,b:0};x.w+=wT[i];x.a+=wT[i]*a;x.b+=wT[i]*b}});for(const k in tw)tw[k]=[pc(tw[k].w-tw[k].a,tw[k].w),pc(tw[k].w-tw[k].b,tw[k].w)];
   let ent=0;for(const k in seat)ent-=seat[k]*Math.log(seat[k]);let km=0;for(const k in kinds)km+=kinds[k];
   res.rows.push({r,random:pc(X,1),follow:pc(F,1),plan:pc(P,1),reason:pc(R,1),minutes:Math.round(mins/R*10)/10,hayShare:pc(hay,1),foundHay:pc(HF,hay),foundBarrel:pc(BF,1-hay),noBait:pc(un,1),foundNoBait:pc(uf,un),foundBait:pc(bf,ba),twins:tw,seats:Math.round(Math.exp(ent)),top:top(seat,3),cost:Math.round(cost.c*10)/10,actions:Math.round(cost.a*10)/10,jobs:Math.round(cost.j*10)/10,kinds:top(kinds,9,100/km),o:[o.beta,o.kappa],firstPlan:pl.slice(0,5).map(a=>a.key).join(" ")});
   if(r===rounds-1)break;
   for(let i=0;i<T.n;i++)wT[i]*=Math.exp(-eta*hit[i]);for(let i=0;i<Q.n;i++){const s=+(reason(Q,wQ.slice(),Q,i,o,i)>=0);hit[i]=.7*s+.15*fQ[i]+.15*+(runPlan(pl,Q,i)>=0)}for(let i=0;i<Q.n;i++)wQ[i]*=Math.exp(-eta*hit[i])}
  res.rows=res.rows.map((x:any)=>JSON.stringify(x))}
 console.log(JSON.stringify(res,null,1))}
