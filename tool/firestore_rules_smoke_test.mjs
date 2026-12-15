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
const signin = `http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=${key}`;
async function user(label) {
  // Sign up; if the emulator already has the account from a previous run, sign in instead.
  let r=await fetch(signup,{method:'POST',headers:{'content-type':'application/json'},body:JSON.stringify({email:`${label}@example.test`,password:'password123',returnSecureToken:true})});
  if(r.status===400){const e=await r.json();if(e?.error?.message==='EMAIL_EXISTS'){r=await fetch(signin,{method:'POST',headers:{'content-type':'application/json'},body:JSON.stringify({email:`${label}@example.test`,password:'password123',returnSecureToken:true})});}}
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
const claimAlertId=`${owner.uid}_claim_new_${cid}`;
const claimAlert={recipientUid:owner.uid,fromUid:claimant.uid,fromName:'Test Claimant',fromEmail:'',type:'CLAIM_NEW',title:'Ownership claim received',body:'Open your found report to review the private answers.',reportId:rid,otherReportId:cid,score:0,read:false};
await commit(claimant.token,[serverTime(`notifications/${claimAlertId}`,claimAlert)]);
await denied('legacy CLAIM notification',()=>commit(claimant.token,[serverTime(`notifications/${owner.uid}_claim_${rid}_${claimant.uid}`,{...claimAlert,type:'CLAIM',otherReportId:'',claimStatus:'PENDING'})]));
await denied('resolve before handover',()=>commit(owner.token,[update(rp,{status:'RESOLVED'},['status'])]));
await denied('stranger report update',()=>commit(stranger.token,[update(rp,{status:'MATCHED'},['status'])]));
await denied('matched without active claim',()=>commit(owner.token,[update(rp,{status:'MATCHED'},['status'])]));
await denied('verify without matching report',()=>commit(owner.token,[update(cp,{status:'VERIFIED',score:3},['status','score'])]));
const secondId=`claim_second_${crypto.randomUUID().replaceAll('-','')}`;
await commit(stranger.token,[serverTime(`claims/${secondId}`,{...claimData,claimantUid:stranger.uid,claimantName:'Test Stranger'})]);
await denied('bind mismatched claim',()=>commit(owner.token,[update(cp,{status:'VERIFIED',score:3},['status','score']),update(rp,{status:'MATCHED',activeClaimId:secondId},['status','activeClaimId'])]));
await commit(owner.token,[update(cp,{status:'VERIFIED',score:3},['status','score']),update(rp,{status:'MATCHED',activeClaimId:cid},['status','activeClaimId'])]);
await denied('second verified claim',()=>commit(owner.token,[update(`claims/${secondId}`,{status:'VERIFIED',score:3},['status','score'])]));
await denied('reopen with active claim',()=>commit(owner.token,[update(rp,{status:'OPEN'},['status'])]));
const matchedClaimId=`claim_matched_${crypto.randomUUID().replaceAll('-','')}`;
await denied('claim on matched report',()=>commit(stranger.token,[serverTime(`claims/${matchedClaimId}`,{...claimData,claimantUid:stranger.uid,claimantName:'Test Stranger'})]));
await denied('resolve before QR scan',()=>commit(owner.token,[update(rp,{status:'RESOLVED'},['status'])]));
const qr='x'.repeat(48); await commit(owner.token,[create(qp,{token:qr,used:false})]);
await denied('rotate unused QR',()=>commit(owner.token,[update(qp,{token:'y'.repeat(48),used:false},['token','used'])]));
await denied('QR for non-active claim',()=>commit(owner.token,[create(`${rp}/private/handover_${secondId}`,{token:qr,used:false})]));
await denied('claimant QR read',()=>get(qp,claimant.token));
await denied('wrong QR',()=>commit(claimant.token,[update(cp,{status:'SCANNED',scannedToken:'wrong'},['status','scannedToken'])]));
await commit(claimant.token,[update(cp,{status:'SCANNED',scannedToken:qr},['status','scannedToken'])]);
await denied('resolve before owner confirmation',()=>commit(owner.token,[update(rp,{status:'RESOLVED'},['status'])]));
await commit(owner.token,[update(qp,{used:true},['used']),update(cp,{status:'COMPLETED'},['status','scannedToken']),update(rp,{status:'RESOLVED'},['status'])]);
assert.equal((await (await read(rp,owner.token)).json()).fields.status.stringValue,'RESOLVED');
await denied('QR replay',()=>commit(claimant.token,[update(cp,{status:'SCANNED',scannedToken:qr},['status','scannedToken'])]));
const resolvedClaimId=`claim_resolved_${crypto.randomUUID().replaceAll('-','')}`;
await denied('claim on resolved report',()=>commit(stranger.token,[serverTime(`claims/${resolvedClaimId}`,{...claimData,claimantUid:stranger.uid,claimantName:'Test Stranger'})]));
// ===========================================================================
// Additional regression scenarios
// ===========================================================================

// ---------------------------------------------------------------------------
// Scenario A: stranger attempts to self-promote their own claim to VERIFIED
// (Branch 1 of claim/update requires reportOwner == request.auth.uid)
// ---------------------------------------------------------------------------
// stranger already has a claim (secondId) in state SUBMITTED — created above.
await denied('stranger self-promotes claim to VERIFIED',
  () => commit(stranger.token, [
    update(`claims/${secondId}`, {status: 'VERIFIED', score: 3}, ['status', 'score'])
  ])
);

// ---------------------------------------------------------------------------
// Scenario B: claimant attempts to set `used` on the handover token doc
// (private/handover_* update requires reportOwner == request.auth.uid)
// ---------------------------------------------------------------------------
// qp = reports/{rid}/private/handover_{cid}; used is already true after completion.
// The claimant has no write access to private/ at all.
await denied('claimant sets used field on token doc',
  () => commit(claimant.token, [
    update(qp, {token: qr, used: false}, ['token', 'used'])
  ])
);

// ---------------------------------------------------------------------------
// Scenario C: owner attempts to revert used: true → false
// EXPECTED BEHAVIOUR: denied (one-time-use guarantee).
// KNOWN DEFECT: the current rule contains:
//   (request.resource.data.used == false || resource.data.used == false)
// Because request.resource.data.used == false is true, this branch passes
// and the write is ALLOWED — exposing the bug.
// This test is intentionally written to expect 403.
// It will FAIL against the current rules, proving the defect.
// ---------------------------------------------------------------------------
await denied('owner reverts used: true to false (must be denied)',
  () => commit(owner.token, [
    update(qp, {token: qr, used: false}, ['token', 'used'])
  ])
);

// ---------------------------------------------------------------------------
// Scenario D-F: partial-completion tests
// These require a fresh fixture in the SCANNED state.
// ---------------------------------------------------------------------------
const rid2  = `smoke2_${crypto.randomUUID().replaceAll('-','')}`;
const cid2  = `claim2_${crypto.randomUUID().replaceAll('-','')}`;
const rp2   = `reports/${rid2}`;
const cp2   = `claims/${cid2}`;
const qp2   = `${rp2}/private/handover_${cid2}`;
const qr2   = 'z'.repeat(48);

// Set up report + claim + verification fixture
await commit(owner.token, [serverTime(rp2, {type:'FOUND',ownerUid:owner.uid,ownerName:'Test Owner',category:'Wallet',title:'Partial completion test',description:'Brown wallet',location:'Library',eventTime:{__timestamp:new Date().toISOString()},status:'OPEN',handoverNote:''})]);
await commit(owner.token, [create(`${rp2}/private/info`, {questions:['Color?','Mark?','Contents?'], answers:['brown','star','card']})]);
await commit(claimant.token, [serverTime(cp2, {reportId:rid2,claimantUid:claimant.uid,claimantName:'Test Claimant',answers:['brown','star','card'],dropPointId:'library',score:0,status:'SUBMITTED'})]);
// Owner verifies claim and matches report
await commit(owner.token, [
  update(cp2, {status:'VERIFIED', score:3}, ['status','score']),
  update(rp2, {status:'MATCHED', activeClaimId:cid2}, ['status','activeClaimId'])
]);
// Owner creates token
await commit(owner.token, [create(qp2, {token:qr2, used:false})]);
// Claimant scans — brings claim to SCANNED
await commit(claimant.token, [
  update(cp2, {status:'SCANNED', scannedToken:qr2}, ['status','scannedToken'])
]);
// State is now: claim=SCANNED, report=MATCHED, token used=false

// ---------------------------------------------------------------------------
// Scenario D: claim COMPLETED without report RESOLVED in the same batch
// (Branch 3 requires getAfter(report).status == 'RESOLVED')
// ---------------------------------------------------------------------------
await denied('claim COMPLETED without report RESOLVED',
  () => commit(owner.token, [
    update(qp2, {used: true}, ['used']),
    update(cp2, {status:'COMPLETED'}, ['status','scannedToken'])
    // report NOT updated — getAfter(report).status is still 'MATCHED'
  ])
);

// ---------------------------------------------------------------------------
// Scenario E: report RESOLVED without claim COMPLETED or token used
// (Report update to RESOLVED requires getAfter(claim).status == 'COMPLETED')
// ---------------------------------------------------------------------------
await denied('report RESOLVED without claim COMPLETED',
  () => commit(owner.token, [
    update(rp2, {status:'RESOLVED'}, ['status'])
    // claim still SCANNED, token still used=false
  ])
);

// ---------------------------------------------------------------------------
// Scenario F: claimant attempts to complete handover (set claim COMPLETED)
// (Branch 3 requires reportOwner == request.auth.uid; claimant is not owner)
// ---------------------------------------------------------------------------
await denied('claimant attempts to complete handover',
  () => commit(claimant.token, [
    update(qp2, {used: true}, ['used']),
    update(cp2, {status:'COMPLETED'}, ['status','scannedToken']),
    update(rp2, {status:'RESOLVED'}, ['status'])
  ])
);

// Confirm fixture 2 report is still in MATCHED (none of the above succeeded)
assert.equal(
  (await (await read(rp2, owner.token)).json()).fields.status.stringValue,
  'MATCHED',
  'fixture 2 report should still be MATCHED after all denied writes'
);

console.log('PASS: report, private ownership answers, claims, notification rules, access control, QR-only resolution, completion, replay protection, regression scenarios A-F (C expected to fail — used revert defect).');
