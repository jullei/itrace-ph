// Model: Slot 2 submit. All SQL for filing a report as a Reporting User.
// The database triggers decide what is valid (description length, Other needs text, evidence rules,
// reference number ITP-YYYY-NNNN, title = first 50 characters of the description).
const crypto = require('crypto');
const { query, withUser } = require('../config/db');

async function options() {
  const categories = await query(
    'SELECT category_id, name, requires_specification FROM incident_categories ORDER BY sort_order, name'
  );
  const cities = await query('SELECT city_id, name FROM cities ORDER BY name');
  return { categories: categories.rows, cities: cities.rows };
}

// Looks up an id by name when the form sends a name instead of an id.
async function lookupId(db, table, idColumn, name) {
  const { rows } = await db.query(`SELECT ${idColumn} AS id FROM ${table} WHERE lower(name) = lower($1)`, [name]);
  return rows[0] ? rows[0].id : null;
}

function safeName(name) {
  return String(name).replace(/[^A-Za-z0-9._-]+/g, '_').slice(0, 120);
}

// Files are not uploaded yet (no storage). Only the file's details are saved, with a clearly marked
// placeholder storage_key. When storage exists, replace the key with the real object path.
async function submit(reporter, input) {
  return withUser(reporter.id, async (db) => {
    const categoryId = input.category_id ?? (input.category ? await lookupId(db, 'incident_categories', 'category_id', input.category) : null);
    const cityId = input.city_id ?? (input.city ? await lookupId(db, 'cities', 'city_id', input.city) : reporter.cityId);

    // A report is created as a draft first: evidence can only be attached while it is a draft.
    const created = await db.query(
      `INSERT INTO reports (reporter_id, status, category_id, category_other_text, incident_at, description, city_id,
                            incident_platform, platform_other_text, suspect_name, suspect_contact_number,
                            ewallet_provider, suspect_link, amount_lost, evidence_note)
       VALUES ($1, 'draft', $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14)
       RETURNING report_id`,
      [reporter.id, categoryId, input.category_other_text, input.incident_at, input.description, cityId,
       input.incident_platform, input.platform_other_text, input.suspect_name, input.suspect_contact_number,
       input.ewallet_provider, input.suspect_link, input.amount_lost, input.evidence_note]
    );
    const reportId = created.rows[0].report_id;

    for (const f of input.evidence) {
      const id = crypto.randomUUID();
      await db.query(
        `INSERT INTO evidence_files (evidence_id, report_id, file_name, file_type, file_size_bytes, storage_key, uploaded_by)
         VALUES ($1, $2, $3, $4, $5, $6, $7)`,
        [id, reportId, f.file_name, f.file_type, f.file_size_bytes, `pending-upload/${reportId}/${id}-${safeName(f.file_name)}`, reporter.id]
      );
    }

    // Submitting assigns the reference number and notifies the officers of the city.
    const { rows } = await db.query(
      `UPDATE reports SET status = 'submitted' WHERE report_id = $1
       RETURNING report_id, reference_no, title, status, submitted_at`,
      [reportId]
    );
    return rows[0];
  });
}

module.exports = { options, submit };
