/**
 * TEMU Production Data Audit — Read-only Firestore inspector
 *
 * Usage (from foundly/ directory):
 *   1. Get a token:  set TOKEN=<paste token here>
 *      OR set GOOGLE_TOKEN env var before running.
 *      Get it with:  firebase login:print-access-token  (firebase-tools >= 9)
 *                or: gcloud auth print-access-token
 *
 *   2. Run:  node tool/firestore_audit.mjs
 *
 * Output: firestore_audit_report.json  +  console summary
 *
 * This script is READ-ONLY. It never writes, deletes or modifies any document.
 */

import https from 'node:https';
import fs    from 'node:fs';

// ---------------------------------------------------------------------------
// Config
// ---------------------------------------------------------------------------
const PROJECT = 'campus-shuttle-7f64c';
const TOKEN   = process.env.TOKEN || process.env.GOOGLE_TOKEN;
const BASE    = `firestore.googleapis.com`;
const FS_PATH = `/v1/projects/${PROJECT}/databases/(default)/documents`;

if (!TOKEN) {
  console.error('ERROR: Set TOKEN env var to a valid Google OAuth2 access token.');
  console.error('  Get one with:  firebase login:print-access-token');
  console.error('             or: gcloud auth print-access-token');
  process.exit(1);
}

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------
function get(path) {
  return new Promise((resolve, reject) => {
    const opts = {
      hostname: BASE,
      path: FS_PATH + path,
      headers: { Authorization: `Bearer ${TOKEN}` },
    };
    https.get(opts, res => {
      let data = '';
      res.on('data', d => data += d);
      res.on('end', () => {
        if (res.statusCode === 403) { resolve({ _denied: true, status: 403 }); return; }
        if (res.statusCode === 404) { resolve({ _notFound: true, status: 404 }); return; }
        try { resolve(JSON.parse(data)); } catch { resolve({ _raw: data, status: res.statusCode }); }
      });
    }).on('error', reject);
  });
}

function listAll(col, pageSize = 300) {
  return get(`/${col}?pageSize=${pageSize}`);
}

function strField(fields, key) {
  return fields?.[key]?.stringValue ?? null;
}
function boolField(fields, key) {
  return fields?.[key]?.booleanValue ?? null;
}
function tsField(fields, key) {
  return fields?.[key]?.timestampValue ?? null;
}
function arrField(fields, key) {
  return (fields?.[key]?.arrayValue?.values ?? []).map(v =>
    v.stringValue ?? v.integerValue ?? v.booleanValue ?? JSON.stringify(v));
}
function docId(doc) {
  return (doc.name ?? '').split('/').pop();
}

// ---------------------------------------------------------------------------
// Main audit
// ---------------------------------------------------------------------------
async function audit() {
  const report = {
    auditTime: new Date().toISOString(),
    project: PROJECT,
    users: [],
    reports: [],
    claims: [],
    notifications: [],
    orphanedPrivate: [],
    orphanedPublic: [],
    handoverTokens: [],
    inconsistencies: [],
  };

  console.log('\n[1/6] Fetching users collection...');
  const usersR = await listAll('users');
  const userDocs = usersR.documents ?? [];
  const userUids = new Set(userDocs.map(docId));
  console.log(`      ${userDocs.length} user(s)`);

  for (const d of userDocs) {
    const f = d.fields ?? {};
    report.users.push({
      id:        docId(d),
      name:      strField(f, 'name'),
      email:     strField(f, 'email'),
      role:      strField(f, 'role'),
      createdAt: tsField(f, 'createdAt'),
    });
  }

  // ---------------------------------------------------------------------------
  console.log('\n[2/6] Fetching reports collection...');
  const reportsR = await listAll('reports');
  const reportDocs = reportsR.documents ?? [];
  console.log(`      ${reportDocs.length} report(s)`);

  const reportIds = new Set(reportDocs.map(docId));

  for (const d of reportDocs) {
    const f = d.fields ?? {};
    const id = docId(d);
    const rec = {
      id,
      type:          strField(f, 'type'),
      ownerUid:      strField(f, 'ownerUid'),
      ownerName:     strField(f, 'ownerName'),
      status:        strField(f, 'status'),
      activeClaimId: strField(f, 'activeClaimId') || '',
      category:      strField(f, 'category'),
      title:         strField(f, 'title'),
      location:      strField(f, 'location'),
      createdAt:     tsField(f, 'createdAt'),
      hasPhoto:      !!(strField(f, 'photoThumb')),
      imageLabels:   arrField(f, 'imageLabels'),
      // sub-docs fetched below
      hasPrivateInfo:   false,
      hasPublicVerification: false,
      handoverTokens: [],
      ownerInUsers: false,
    };

    // Check owner exists in users collection
    rec.ownerInUsers = userUids.has(rec.ownerUid ?? '');

    // Fetch private/info
    const privInfo = await get(`/reports/${id}/private/info`);
    rec.hasPrivateInfo = !privInfo._notFound && !privInfo._denied;

    // Fetch public/verification
    const pubVerif = await get(`/reports/${id}/public/verification`);
    rec.hasPublicVerification = !pubVerif._notFound && !pubVerif._denied;

    // Fetch handover token docs (only possible if activeClaimId is set)
    if (rec.activeClaimId) {
      const tokenDoc = await get(
        `/reports/${id}/private/handover_${rec.activeClaimId}`);
      if (!tokenDoc._notFound && !tokenDoc._denied) {
        const tf = tokenDoc.fields ?? {};
        rec.handoverTokens.push({
          docId: `handover_${rec.activeClaimId}`,
          used:  boolField(tf, 'used'),
          tokenLen: (strField(tf, 'token') ?? '').length,
        });
      }
    }

    report.reports.push(rec);

    // Consistency checks
    if (rec.status === 'MATCHED' && !rec.activeClaimId) {
      report.inconsistencies.push({
        type: 'MATCHED_NO_ACTIVE_CLAIM',
        collection: 'reports', id,
        detail: 'status=MATCHED but activeClaimId is empty',
      });
    }
    if (rec.status === 'RESOLVED' && rec.activeClaimId) {
      // Expected — RESOLVED reports keep their activeClaimId for reference
    }
    if (rec.type !== 'LOST' && rec.type !== 'FOUND') {
      report.inconsistencies.push({
        type: 'INVALID_TYPE',
        collection: 'reports', id,
        detail: `unexpected type="${rec.type}"`,
      });
    }
  }

  // ---------------------------------------------------------------------------
  console.log('\n[3/6] Fetching claims collection...');
  const claimsR = await listAll('claims');
  const claimDocs = claimsR.documents ?? [];
  console.log(`      ${claimDocs.length} claim(s)`);

  for (const d of claimDocs) {
    const f = d.fields ?? {};
    const id = docId(d);
    const rec = {
      id,
      reportId:     strField(f, 'reportId'),
      claimantUid:  strField(f, 'claimantUid'),
      claimantName: strField(f, 'claimantName'),
      status:       strField(f, 'status'),
      score:        f?.score?.integerValue ?? null,
      dropPointId:  strField(f, 'dropPointId'),
      createdAt:    tsField(f, 'createdAt'),
      reportExists: reportIds.has(strField(f, 'reportId') ?? ''),
    };
    report.claims.push(rec);

    if (!rec.reportExists) {
      report.inconsistencies.push({
        type: 'ORPHANED_CLAIM',
        collection: 'claims', id,
        detail: `claimant=${rec.claimantUid} references non-existent report ${rec.reportId}`,
      });
    }
  }

  // ---------------------------------------------------------------------------
  console.log('\n[4/6] Fetching notifications collection...');
  const notifsR = await listAll('notifications');
  const notifDocs = notifsR.documents ?? [];
  console.log(`      ${notifDocs.length} notification(s)`);

  for (const d of notifDocs) {
    const f = d.fields ?? {};
    const id = docId(d);
    const rec = {
      id,
      recipientUid: strField(f, 'recipientUid'),
      fromUid:      strField(f, 'fromUid'),
      type:         strField(f, 'type'),
      title:        strField(f, 'title'),
      reportId:     strField(f, 'reportId'),
      read:         boolField(f, 'read'),
      createdAt:    tsField(f, 'createdAt'),
      reportExists: reportIds.has(strField(f, 'reportId') ?? ''),
    };
    report.notifications.push(rec);

    if (!rec.reportExists && rec.reportId) {
      report.inconsistencies.push({
        type: 'ORPHANED_NOTIFICATION',
        collection: 'notifications', id,
        detail: `references non-existent report ${rec.reportId}`,
      });
    }
  }

  // ---------------------------------------------------------------------------
  console.log('\n[5/6] Consistency cross-checks...');

  // Reports with MATCHED status: verify claims collection has a VERIFIED claim
  const verifiedClaimIds = new Set(
    report.claims.filter(c => c.status === 'VERIFIED' || c.status === 'SCANNED').map(c => c.id));
  for (const r of report.reports) {
    if (r.status === 'MATCHED') {
      if (r.activeClaimId && !verifiedClaimIds.has(r.activeClaimId)) {
        report.inconsistencies.push({
          type: 'MATCHED_CLAIM_NOT_VERIFIED',
          collection: 'reports', id: r.id,
          detail: `activeClaimId=${r.activeClaimId} exists but claim status is not VERIFIED/SCANNED`,
        });
      }
    }
  }

  // Reports whose ownerUid has no users/ document
  for (const r of report.reports) {
    if (!r.ownerInUsers && r.ownerUid) {
      report.inconsistencies.push({
        type: 'OWNER_NOT_IN_USERS',
        collection: 'reports', id: r.id,
        detail: `ownerUid=${r.ownerUid} has no users/${r.ownerUid} document`,
      });
    }
  }

  // ---------------------------------------------------------------------------
  console.log('\n[6/6] Writing report...');
  fs.writeFileSync('firestore_audit_report.json',
    JSON.stringify(report, null, 2), 'utf8');
  console.log('      Written: firestore_audit_report.json');

  // Console summary
  console.log('\n========== AUDIT SUMMARY ==========');
  console.log(`Users:         ${report.users.length}`);
  console.log(`Reports:       ${report.reports.length}`);
  console.log(`Claims:        ${report.claims.length}`);
  console.log(`Notifications: ${report.notifications.length}`);
  console.log(`Inconsistencies: ${report.inconsistencies.length}`);
  if (report.inconsistencies.length) {
    console.log('\nInconsistencies:');
    for (const i of report.inconsistencies) {
      console.log(`  [${i.type}] ${i.collection}/${i.id}: ${i.detail}`);
    }
  }
  console.log('====================================\n');
}

audit().catch(e => { console.error('Audit failed:', e); process.exit(1); });
