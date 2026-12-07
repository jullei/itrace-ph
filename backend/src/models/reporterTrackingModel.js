const { withUser } = require('../config/db');
const { HttpError } = require('../errors');
const { evidenceKey } = require('../evidenceKey');

async function owned(db, reporterId, reportId, { lock = false } = {}) {
  const { rows } = await db.query(`SELECT r.* FROM reports r WHERE r.report_id=$1 AND r.reporter_id=$2 ${lock ? 'FOR UPDATE' : ''}`, [reportId, reporterId]);
  if (!rows.length) {
    const exists = await db.query('SELECT 1 FROM reports WHERE report_id=$1', [reportId]);
    if (exists.rowCount) throw new HttpError(403, 'access_blocked');
    throw new HttpError(404, 'not_found');
  }
  return rows[0];
}

async function list(reporter, { status, offset, limit }) {
 return withUser(reporter.id, async db => {
  const params=[reporter.id]; let where="reporter_id=$1 AND status NOT IN ('draft','withdrawn')";
  if(status){params.push(status);where+=` AND status=$${params.length}`;}
  const count=(await db.query(`SELECT count(*)::int AS total FROM reports WHERE ${where}`,params)).rows[0].total;
  params.push(limit,offset);
  const reports=(await db.query(`SELECT report_id,reference_no,title,status,submitted_at,updated_at AS last_saved_at,
    (SELECT count(*)::int FROM evidence_files e WHERE e.report_id=r.report_id) AS evidence_count,
    (SELECT due_at FROM information_requests i WHERE i.report_id=r.report_id AND i.responded_at IS NULL ORDER BY requested_at DESC LIMIT 1) AS response_deadline,
    c.name AS category FROM reports r LEFT JOIN incident_categories c ON c.category_id=r.category_id
    WHERE ${where} ORDER BY CASE WHEN status='needs_more_information' THEN 0 ELSE 1 END,updated_at DESC LIMIT $${params.length-1} OFFSET $${params.length}`,params)).rows;
  const drafts=status?[]:(await db.query(`SELECT report_id,title,updated_at AS last_saved_at,c.name AS category,
    (SELECT count(*)::int FROM evidence_files e WHERE e.report_id=r.report_id) AS evidence_count
    FROM reports r LEFT JOIN incident_categories c ON c.category_id=r.category_id WHERE reporter_id=$1 AND status='draft' ORDER BY updated_at DESC`,[reporter.id])).rows;
  const action=(await db.query("SELECT count(*)::int AS n FROM reports WHERE reporter_id=$1 AND status='needs_more_information'",[reporter.id])).rows[0].n;
  return {reports,drafts,total_count:count,action_needed_count:action,has_more:offset+reports.length<count};
 });
}
async function deleteDraft(reporter,id){return withUser(reporter.id,async db=>{const r=await db.query("DELETE FROM reports WHERE report_id=$1 AND reporter_id=$2 AND status='draft'",[id,reporter.id]);if(!r.rowCount){const e=await db.query('SELECT 1 FROM reports WHERE report_id=$1 AND reporter_id=$2',[id,reporter.id]);if(e.rowCount)throw new HttpError(409,'not_a_draft');throw new HttpError(404,'not_found');}return {deleted:true};});}
async function timeline(reporter,id){return withUser(reporter.id,async db=>{
 const r=await owned(db,reporter.id,id); if(r.status==='draft'||r.status==='withdrawn')throw new HttpError(404,'not_found');
 const events=(await db.query(`SELECT e.event_id,e.event_type,e.status_after,e.message,e.created_at,
   ir.request_id FROM v_status_timeline e LEFT JOIN information_requests ir ON ir.report_id=e.report_id AND e.event_type='info_requested' AND abs(extract(epoch from (ir.requested_at-e.created_at)))<3
   WHERE e.report_id=$1 ORDER BY e.event_id`,[id])).rows;
 const requests=(await db.query('SELECT request_id,reason,info_needed,guidance_message,requested_at,due_at,responded_at FROM information_requests WHERE report_id=$1 ORDER BY requested_at',[id])).rows;
 const details=(await db.query(`SELECT c.name AS category,r.incident_at,COALESCE(r.platform_other_text,r.incident_platform) AS "where",
   (SELECT string_agg(file_name,', ') FROM evidence_files e WHERE e.report_id=r.report_id) AS evidence_summary
   FROM reports r LEFT JOIN incident_categories c ON c.category_id=r.category_id WHERE r.report_id=$1`,[id])).rows[0];
 const rejection=(await db.query(`SELECT rr.name AS reason,x.explanation FROM report_rejections x JOIN rejection_reasons rr ON rr.reason_id=x.reason_id WHERE x.report_id=$1`,[id])).rows[0]||null;
 const evidence_count=(await db.query('SELECT count(*)::int AS n FROM evidence_files WHERE report_id=$1',[id])).rows[0].n;
 return {report:r,events,requests,details,rejection,evidence_count};
 });}
async function evidence(reporter,id){return withUser(reporter.id,async db=>{const r=await owned(db,reporter.id,id);if(r.status==='draft')throw new HttpError(404,'not_found');const files=(await db.query('SELECT evidence_id,file_name,file_type,uploaded_at,request_id,(request_id IS NOT NULL) AS added_after_request FROM evidence_files WHERE report_id=$1 ORDER BY uploaded_at,file_name',[id])).rows;return {report:r,files};});}
async function outcome(reporter,id){return withUser(reporter.id,async db=>{const r=await owned(db,reporter.id,id);if(r.status!=='resolved')throw new HttpError(409,'not_resolved');const o=(await db.query('SELECT outcome_message,resolved_at FROM report_resolutions WHERE report_id=$1',[id])).rows[0];const category=(await db.query('SELECT name FROM incident_categories WHERE category_id=$1',[r.category_id])).rows[0]?.name||'';return {report:{...r,category},outcome:o||{}};});}
async function withdraw(reporter,id){return withUser(reporter.id,async db=>{const r=await owned(db,reporter.id,id,{lock:true});if(r.status!=='submitted')throw new HttpError(409,'cannot_withdraw');await db.query("UPDATE reports SET status='withdrawn',withdrawn_at=now() WHERE report_id=$1",[id]);return {withdrawn:true};});}
async function request(reporter,id){return withUser(reporter.id,async db=>{const r=await owned(db,reporter.id,id);if(r.status!=='needs_more_information')throw new HttpError(409,'no_longer_needed');const q=(await db.query('SELECT request_id,reason,info_needed,guidance_message,requested_at,due_at,responded_at FROM information_requests WHERE report_id=$1 AND responded_at IS NULL ORDER BY requested_at DESC LIMIT 1',[id])).rows[0];if(!q)throw new HttpError(409,'no_longer_needed');if(new Date(q.due_at)<=new Date())throw new HttpError(409,'deadline_passed');return {report:r,request:q};});}
async function submitResponse(reporter,id,{requestId,note,files}){return withUser(reporter.id,async db=>{const r=await owned(db,reporter.id,id,{lock:true});const q=(await db.query('SELECT * FROM information_requests WHERE request_id=$1 AND report_id=$2 FOR UPDATE',[requestId,id])).rows[0];if(r.status!=='needs_more_information'||!q||q.responded_at)throw new HttpError(409,'no_longer_needed');if(new Date(q.due_at)<=new Date())throw new HttpError(409,'deadline_passed');if(!files.length&&!note.trim())throw new HttpError(400,'empty_response');
 for(const f of files){const name=String(f.file_name||'').trim(),type=String(f.file_type||'').toUpperCase(),size=Number(f.file_size_bytes);if(!name||!['PNG','JPG','JPEG','PDF'].includes(type)||!Number.isInteger(size)||size<1||size>10485760)throw new HttpError(400,'invalid_evidence');const key=evidenceKey(reporter.id,f.storage_key,type);if(!key)throw new HttpError(400,'invalid_evidence');const ext=type==='JPEG'?'JPG':type;await db.query(`INSERT INTO evidence_files(report_id,request_id,file_name,file_type,file_size_bytes,storage_key,uploaded_by) VALUES($1,$2,$3,$4,$5,$6,$7)`,[id,requestId,name.slice(0,255),ext,size,key,reporter.id]);}
 await db.query('UPDATE information_requests SET responded_at=now(),response_text=$2 WHERE request_id=$1',[requestId,note.trim()||null]);
 const fresh=(await db.query('SELECT status FROM reports WHERE report_id=$1',[id])).rows[0];return {reference:r.reference_no,file_count:files.length,status:fresh.status};
 });}
async function notifications(reporter){return withUser(reporter.id,async db=>(await db.query(`SELECT n.notification_id,n.type,n.title,n.body,n.report_id,n.alert_id,n.read_at,n.created_at FROM notifications n WHERE n.recipient_id=$1 ORDER BY n.created_at DESC LIMIT 100`,[reporter.id])).rows);}
async function markAllRead(reporter){return withUser(reporter.id,async db=>(await db.query('UPDATE notifications SET read_at=now() WHERE recipient_id=$1 AND read_at IS NULL',[reporter.id])).rowCount);}
async function markRead(reporter,id){return withUser(reporter.id,async db=>{await db.query('UPDATE notifications SET read_at=now() WHERE notification_id=$1 AND recipient_id=$2',[id,reporter.id]);return {read:true};});}
async function notificationDetail(reporter,id){return withUser(reporter.id,async db=>{const n=(await db.query(`SELECT n.notification_id,n.type,n.title,n.body,n.alert_id,n.created_at,a.summary,a.title AS alert_title FROM notifications n LEFT JOIN scam_alerts a ON a.alert_id=n.alert_id WHERE n.notification_id=$1 AND n.recipient_id=$2`,[id,reporter.id])).rows[0];if(!n)throw new HttpError(404,'not_found');return {notification:{...n,detail_title:n.alert_title||n.title,detail_body:n.summary||n.body,steps:n.type==='scam_alert'?['Do not open suspicious links.','Never share your password or OTP.','Keep screenshots and transaction details.']:[]}};});}
module.exports={list,deleteDraft,timeline,evidence,outcome,withdraw,request,submitResponse,notifications,markAllRead,markRead,notificationDetail};
