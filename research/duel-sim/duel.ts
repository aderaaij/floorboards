
import { readFileSync, writeFileSync } from "fs";
const OUT="/private/tmp/claude-501/s/358556839280/scratchpad/mp-design/out/";
let seed=12345; export const rnd=()=>{seed=(seed*1664525+1013904223)>>>0;return seed/4294967296};
export const setSeed=(s:number)=>{seed=s>>>0};
const pick=<T>(a:T[])=>a[Math.floor(rnd()*a.length)];
export type Act={v:number,price:number,kind:string,key:string,more?:{v:number,price:number}[]};
export type St={g:number[],used:Set<string>};
export interface Place{id:string,V:number,start():St,acts(s:St):Act[],step(s:St,a:Act):St}
const use=(s:St,a:Act,g=s.g):St=>{const u=new Set(s.used);u.add(a.key);return{g,used:u}};
export const P:Record<string,Place>={
 haystack:{id:"haystack",V:693,start:()=>({g:[0,0],used:new Set()}),
  acts(s){const b=(s.g[0]*3+s.g[1])*77,o:Act[]=[];
   for(let i=0;i<37;i++){if(!s.used.has("s"+i))o.push({v:b+i,price:2,kind:"stab",key:"s"+i});if(!s.used.has("d"+i))o.push({v:b+37+i,price:6,kind:"dig",key:"d"+i});}
   if(!s.used.has("dog"))o.push({v:b+74,price:4,kind:"dog",key:"dog"});
   if(s.g[0]<2)o.push({v:b+75,price:8,kind:"cart",key:"cl"+s.g[0]});if(s.g[1]<2)o.push({v:b+76,price:8,kind:"cart",key:"cr"+s.g[1]});return o},
  step(s,a){return use(s,a,a.key.startsWith("cl")?[s.g[0]+1,s.g[1]]:a.key.startsWith("cr")?[s.g[0],s.g[1]+1]:s.g)}},
 barrel:{id:"barrel",V:330,start:()=>({g:[0],used:new Set()}),
  acts(s){const g=s.g[0],b=g*55,o:Act[]=[];
   for(let i=0;i<3;i++){if(!s.used.has("p"+i))o.push({v:b+i,price:2,kind:"rod",key:"p"+i});if(!s.used.has("c"+i))o.push({v:b+51+i,price:8,kind:"chop",key:"c"+i});}
   for(let i=0;i<24;i++){if(!s.used.has("k"+g+"_"+i))o.push({v:b+3+i,price:1,kind:"knock",key:"k"+g+"_"+i});if(!s.used.has("b"+i))o.push({v:b+27+i,price:6,kind:"prise",key:"b"+i});}
   if(g<5){const more=[];for(let k=g;k<5;k++)more.push({v:k*55+54,price:5*(k-g+1)});o.push({v:b+54,price:5,kind:"pour",key:"w"+g,more});}return o},
  step(s,a){return use(s,a,a.kind==="pour"?[s.g[0]+1]:s.g)}},
 well:{id:"well",V:164,start:()=>({g:[0,0,0,0,0],used:new Set()}),
  acts(s){const o:Act[]=[];
   for(let d=0;d<5;d++)if(s.g[d]<6){const more=[];for(let k=s.g[d];k<6;k++)more.push({v:d*6+k,price:4*(k-s.g[d]+1)});o.push({v:d*6+s.g[d],price:4,kind:"push",key:"u"+d+"_"+s.g[d],more});}
   for(let i=0;i<125;i++)if(!s.used.has("r"+i))o.push({v:30+i,price:2,kind:"rod",key:"r"+i});
   for(let i=0;i<3;i++)if(!s.used.has("h"+i))o.push({v:155+i,price:2,kind:"bush",key:"h"+i});
   for(let i=0;i<4;i++)if(!s.used.has("m"+i))o.push({v:158+i,price:4,kind:"pipe",key:"m"+i});
   if(!s.used.has("pot0")&&!s.used.has("pot1"))o.push({v:162,price:6,kind:"pot",key:"pot0"});
   if(!s.used.has("pot1"))o.push({v:163,price:13,kind:"pot",key:"pot1"});return o},
  step(s,a){if(a.kind!=="push")return use(s,a);const d=+a.key[1],g=[...s.g];g[d]++;return use(s,a,g)}},
};
export type H={cost:number,air:number,view:number[],seat:number[],seat2:number[],feat:any};
export type Pool={p:Place,h:H[],n:number,out:Int32Array,id:Int32Array}; // id: tokens numbered per variant, 0 = found
const intern:Record<string,Map<number,number>[]>={};
export function load(file:string,place:string,keep=(h:H)=>true):Pool{
 const p=P[place],h:H[]=[],rows:number[][]=[];
 for(const l of readFileSync(OUT+file,"utf8").split("\n")){if(!l)continue;const r=JSON.parse(l);if(r.place&&r.place!==place)continue;if(!keep(r))continue;
  if(r.out.length!==p.V)throw new Error("len "+r.out.length);rows.push(r.out);delete r.out;h.push(r);}
 return build(p,h,rows)}
export function build(p:Place,h:H[],rows:ArrayLike<number>[]):Pool{
 const n=h.length,out=new Int32Array(n*p.V),id=new Int32Array(n*p.V);
 const maps=intern[p.id]??=Array.from({length:p.V},()=>new Map([[-1,0]]));
 for(let i=0;i<n;i++)for(let v=0;v<p.V;v++){const t=rows[i][v];out[i*p.V+v]=t;let k=maps[v].get(t);if(k===undefined){k=maps[v].size;maps[v].set(t,k)}id[i*p.V+v]=k}
 return{p,h,n,out,id}}
export function sub(q:Pool,ix:number[]):Pool{return build(q.p,ix.map(i=>q.h[i]),ix.map(i=>q.out.subarray(i*q.p.V,(i+1)*q.p.V)))}
export const viewDiff=(a:number[],b:number[],pl:string)=>{let d=0;
 if(pl==="barrel")return Math.abs(a[0]-b[0])*0.7+(a[1]!==b[1]?1.5:0)+(a[2]!==b[2]?2:0);
 if(pl==="well"){for(let k=0;k<5;k++)if(a[k]!==b[k])d+=(a[k]===0)!==(b[k]===0)?2:0.7;d+=Math.abs(a[5]-b[5])+Math.abs(a[6]-b[6])*0.4+(a[7]!==b[7]?((a[7]<0)!==(b[7]<0)?3:1):0);return d}
 for(let k=0;k<a.length;k++)if(a[k]!==b[k])d+=Math.abs(a[k]-b[k]);return d};
const stamp=new Float64Array(20000);const touched=new Int32Array(20000);
export type Opt={beta:number,eps:number,kappa:number,learn:"all"|"miss",cap:number,kinds?:string[],out?:{ix:number[],w:Float64Array}};
// Reasoning searcher. w0: weights over the hypotheses in q. truth: hideout i of pool t. Returns minutes when found, or -1.
export function reason(q:Pool,w0:Float64Array,t:Pool,i:number,B:number,o:Opt,skip=-1,trace?:string[]):number{
 const V=q.p.V;let ix:number[]=[];let w=new Float64Array(q.n);
 let mx=0;for(let k=0;k<q.n;k++){if(k===skip||w0[k]<=0)continue;w[k]=w0[k]*(o.kappa===Infinity?(sameView(q.h[k].view,t.h[i].view)?1:0):Math.exp(-o.kappa*viewDiff(q.h[k].view,t.h[i].view,q.p.id)));if(w[k]>mx)mx=w[k]}
 for(let k=0;k<q.n;k++)if(w[k]>mx*1e-7)ix.push(k);
 if(ix.length>o.cap){ix.sort((a,b)=>w[b]-w[a]);ix.length=o.cap}
 let s=q.p.start(),left=B;
 for(let turn=0;turn<60;turn++){
  let tot=0;for(const k of ix)tot+=w[k];if(!(tot>0)){for(const k of ix)w[k]=1;tot=ix.length||1}
  let best:Act|null=null,bs=-1;
  const acts=q.p.acts(s);
  for(const a of acts){if(a.price>left||(o.kinds&&!o.kinds.includes(a.kind)))continue;
   let nt=0;
   for(const k of ix){const id=q.id[k*V+a.v];if(stamp[id]===0)touched[nt++]=id;stamp[id]+=w[k]}
   const pf=stamp[0]/tot;let H=0;
   if(o.beta>0&&left-a.price>=2&&o.learn==="all")for(let z=0;z<nt;z++){const x=stamp[touched[z]]/tot;if(x>0)H-=x*Math.log(x)}
   for(let z=0;z<nt;z++)stamp[touched[z]]=0;
   let sc=(pf+o.beta*H)/a.price;
   if(a.more)for(let m=1;m<a.more.length;m++){const e=a.more[m];if(e.price>left)break;let f=0;for(const k of ix)if(q.id[k*V+e.v]===0)f+=w[k];sc=Math.max(sc,f/tot/e.price)}
   sc*=1+1e-6*rnd();
   if(sc>bs){bs=sc;best=a}}
  if(!best){if(o.out){o.out.ix=ix;o.out.w=w}return -1}
  if(trace)trace.push(best.key);
  left-=best.price;const got=t.id[i*V+best.v];
  if(got===0)return B-left;
  for(const k of ix){const id=q.id[k*V+best.v];if(o.learn==="all"?id!==got:id===0)w[k]*=o.eps}
  if(o.eps===0){ix=ix.filter(k=>w[k]>0)}
  s=q.p.step(s,best)}
 return -1}
const sameView=(a:number[],b:number[])=>{for(let k=0;k<a.length;k++)if(a[k]!==b[k])return false;return true};
export const bestPlanNoView=(q:Pool,w:Float64Array,B:number)=>{ // greedy cover, then swaps are left out
 const V=q.p.V,alive=new Float64Array(w);let s=q.p.start(),left=B;const plan:Act[]=[];
 while(true){let best:Act|null=null,bs=0;
  for(const a of q.p.acts(s)){const ms=a.more??[{v:a.v,price:a.price}];
   for(const e of ms){if(e.price>left)break;let f=0;for(let k=0;k<q.n;k++)if(alive[k]>0&&q.id[k*V+e.v]===0)f+=alive[k];const sc=f/e.price;if(sc>bs){bs=sc;best=a}}}
  if(!best){break}
  plan.push(best);left-=best.price;for(let k=0;k<q.n;k++)if(q.id[k*V+best.v]===0)alive[k]=0;s=q.p.step(s,best)}
 return plan};
export const runPlan=(plan:Act[],t:Pool,i:number)=>{let c=0;for(const a of plan){c+=a.price;if(t.id[i*t.p.V+a.v]===0)return c}return -1};
export function random(t:Pool,i:number,B:number){let s=t.p.start(),left=B;for(;;){const by:Record<string,Act[]>={};for(const a of t.p.acts(s))if(a.price<=left)(by[a.kind]??=[]).push(a);const ks=Object.keys(by);if(!ks.length)return -1;const a=pick(by[pick(ks)]);left-=a.price;if(t.id[i*t.p.V+a.v]===0)return B-left;s=t.p.step(s,a)}}
const SH=[[6,10],[5,11],[4,12],[3,13],[2,14],[1,15],[1,15],[1,15],[1,15]];
export function greedy(t:Pool,i:number,B:number){let s=t.p.start(),left=B;const V=t.p.V,view=t.h[i].view;let res=0;
 const go=(key:string)=>{const a=t.p.acts(s).find(a=>a.key===key);if(!a||a.price>left)return null;left-=a.price;s=t.p.step(s,a);const o=t.out[i*V+a.v];if(o===-1)res=B-left;return o};
 if(t.p.id==="haystack"){const m:[number,string][]=[];
  view.forEach((k,j)=>{if(!k)return;const x=j%17,y=(j/17)|0,sh=SH[y-1]??[1,15];const dl=x-sh[0],dr=sh[1]-x;let top=1;while(top<=9&&(SH[top-1][0]>x||SH[top-1][1]<x))top++;const du=y-top;const b=Math.min(dl,dr,du);m.push([k*100+y,"s"+(b===dl?y:b===dr?10+y:20+x)])});
  m.sort((a,b)=>b[0]-a[0]);for(const [,k] of [...m,...["s6","s16","s5","s15","s7","s17","s28","s27","s29"].map(k=>[0,k] as [number,string])]){go(k);if(res)return res}}
 else if(t.p.id==="barrel"){for(const c of [1,0,2]){const o=go("p"+c);if(res)return res;if(o!==null&&o<11){go("c"+c);if(res)return res}}
  for(const y of [9,5,10,7,3,8,6,4,2])for(const e of [0,12]){const o=go("k0_"+(e+y));if(o===1){go("b"+(e+y));if(res)return res}}}
 else{const ds=[0,1,2,3,4].filter(d=>view[d]>0).sort((a,b)=>view[b]-view[a]);const open=new Set(ds);
  for(let l=0;l<6;l++)for(const d of ds)if(open.has(d)){const o=go("u"+d+"_"+l);if(res)return res;if(o!==null&&(o<0||o%2===0))open.delete(d)}
  if(view[7]>=0){go("m3");if(res)return res}
  for(let b=0;b<3;b++){if(go("h"+b)===1){go("m"+b);if(res)return res}}go("pot0");if(res)return res}
 return -1}
export function killPrice(t:Pool,i:number){const o=(v:number)=>t.out[i*t.p.V+v]===-1;let b=99;const up=(p:number)=>{if(p<b)b=p};
 if(t.p.id==="haystack"){for(let l=0;l<3;l++)for(let r=0;r<3;r++){const s=(l*3+r)*77,c=8*(l+r);if(o(s)&&o(s+1)&&o(s+40)){up(c);continue}for(let k=0;k<37;k++){if(o(s+k))up(c+2);if(o(s+37+k))up(c+6)}}}
 else if(t.p.id==="barrel"){for(let g=0;g<6;g++){const s=g*55;if(o(s+54))up(5*g+5);for(let k=0;k<3;k++){if(o(s+k))up(5*g+2);if(o(s+51+k))up(5*g+8)}for(let k=0;k<24;k++)if(o(s+27+k))up(5*g+6)}}
 else{for(let d=0;d<5;d++)for(let l=0;l<6;l++)if(o(d*6+l))up(4*(l+1));for(let k=0;k<125;k++)if(o(30+k))up(2);for(let k=0;k<4;k++)if(o(158+k))up(4);if(o(162))up(6);if(o(163))up(13)}
 return b}
export const shuffle=<T>(a:T[])=>{for(let i=a.length-1;i>0;i--){const j=Math.floor(rnd()*(i+1));[a[i],a[j]]=[a[j],a[i]]}return a};
