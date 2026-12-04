import assert from 'node:assert/strict';

const project = 'demo-temu';
const base = `http://127.0.0.1:8080/v1/projects/${project}/databases/(default)/documents`;
const prefix = `projects/${project}/databases/(default)/documents`;
const key = 'fake-api-key';
const signup = `http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:signUp?key=${key}`;
const lookup = `http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:lookup?key=${key}`;
const v = x => x?.__timestamp ? {timestampValue:x.__timestamp} : typeof x === 'string' ? {stringValue:x} : typeof x === 'boolean' ? {booleanValue:x} : typeof x === 'number' ? {integerValue:String(x)} : Array.isArray(x) ? {arrayValue:{values:x.map(v)}} : {mapValue:{fields:Object.fromEntries(Object.entries(x).map(([k,y])=>[k,v(y)]))}};
const fields = x => Object.fromEntries(Object.entries(x).map(([k,y])=>[k,v(y)]));
const doc = p => `${prefix}/${p}`;
async function user(label) {
  const r=await fetch(signup,{method:'POST',headers:{'content-type':'application/json'},body:JSON.stringify({email:`${label}@example.test`,password:'password123',returnSecureToken:true})});
  const payload=await r.json(); assert.equal(r.status,200,JSON.stringify(payload)); const token=payload.idToken;
  const a=await fetch(lookup,{method:'POST',headers:{'content-type':'application/json'},body:JSON.stringify({idToken:token})});
  return {token,uid:(await a.json()).users[0].localId};
}
async function commit(token,writes) { const r=await fetch(`${base}:commit`,{method:'POST',headers:{authorization:`Bearer ${token}`,'content-type':'application/json'},body:JSON.stringify({writes})}); if(!r.ok)throw Error(`commit ${r.status}: ${await r.text()}`); return r; }
const create=(p,d)=>({update:{name:doc(p),fields:fields(d)},currentDocument:{exists:false}});
const update=(p,d,mask)=>({update:{name:doc(p),fields:fields(d)},updateMask:{fieldPaths:mask}});
const serverTime=(p,d)=>({...create(p,d),updateTransforms:[{fieldPath:'createdAt',setToServerValue:'REQUEST_TIME'}]});
async function read(p,token) { const r=await fetch(`${base}/${p}`,{headers:{authorization:`Bearer ${token}`}}); assert.equal(r.status,200,`read ${p}: ${await r.clone().text()}`); return r; }
const get=(p,token)=>fetch(`${base}/${p}`,{headers:{authorization:`Bearer ${token}`}});
async function denied(label,fn) { try { const r=await fn(); assert.equal(r.status,403,`${label}: ${r.status} ${await r.text()}`); } catch(e) { if(!String(e).includes('commit 403:')) throw e; } }

const [owner,claimant,stranger]=await Promise.all([user('owner'),user('claimant'),user('stranger')]);
const rid=`smoke_${crypto.randomUUID().replaceAll('-','')}`, cid=`claim_${crypto.randomUUID().replaceAll('-','')}`;
const rp=`reports/${rid}`, cp=`claims/${cid}`, ip=`${rp}/private/info`, qp=`${rp}/private/handover_${cid}`;
await commit(owner.token,[serverTime(rp,{type:'FOUND',ownerUid:owner.uid,ownerName:'Test Owner',category:'Wallet',title:'Smoke test wallet',description:'Brown wallet',location:'Library',eventTime:{__timestamp:new Date().toISOString()},status:'OPEN',handoverNote:''})]);
await commit(owner.token,[create(ip,{questions:['Color?','Mark?','Contents?'],answers:['brown','star','card']})]);
await read(ip,owner.token); await denied('private answers',()=>get(ip,claimant.token));
const claimData={reportId:rid,claimantUid:claimant.uid,claimantName:'Test Claimant',answers:['brown','star','card'],dropPointId:'library',score:0,status:'SUBMITTED'};
await denied('claimant-supplied score',()=>fetch(`${base}:commit`,{method:'POST',headers:{authorization:`Bearer ${claimant.token}`,'content-type':'application/json'},body:JSON.stringify({writes:[serverTime(cp,{...claimData,score:3})]})}));
await commit(claimant.token,[serverTime(cp,claimData)]);
await read(cp,claimant.token); await read(cp,owner.token); await denied('stranger claim read',()=>get(cp,stranger.token));
await denied('resolve before handover',()=>commit(owner.token,[update(rp,{status:'RESOLVED'},['status'])]));
await denied('stranger report update',()=>commit(stranger.token,[update(rp,{status:'MATCHED'},['status'])]));
await commit(owner.token,[update(cp,{status:'VERIFIED',score:3},['status','score']),update(rp,{status:'MATCHED',activeClaimId:cid},['status','activeClaimId'])]);
const qr='x'.repeat(48); await commit(owner.token,[create(qp,{token:qr,used:false})]);
await denied('claimant QR read',()=>get(qp,claimant.token));
await denied('wrong QR',()=>commit(claimant.token,[update(cp,{status:'SCANNED',scannedToken:'wrong'},['status','scannedToken'])]));
await commit(claimant.token,[update(cp,{status:'SCANNED',scannedToken:qr},['status','scannedToken'])]);
await commit(owner.token,[update(qp,{used:true},['used']),update(cp,{status:'COMPLETED'},['status','scannedToken']),update(rp,{status:'RESOLVED'},['status'])]);
assert.equal((await (await read(rp,owner.token)).json()).fields.status.stringValue,'RESOLVED');
await denied('QR replay',()=>commit(claimant.token,[update(cp,{status:'SCANNED',scannedToken:qr},['status','scannedToken'])]));
console.log('PASS: report, private ownership answers, claims, access control, status transitions, QR handover, completion, replay protection.');
