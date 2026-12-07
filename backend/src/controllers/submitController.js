// Controller: Slot 2 submit. Cleans the form's JSON, calls the model, shapes the response.
const submitModel = require('../models/submitModel');

const FILE_TYPES = { PNG: 'PNG', JPG: 'JPG', JPEG: 'JPG', PDF: 'PDF' };
const MAX_FILES = 5;

const text = (v) => (typeof v === 'string' && v.trim() !== '' ? v.trim() : null);
const bad = (res, field) => res.status(400).json({ error: 'invalid_input', field });

exports.options = async (_req, res, next) => {
  try { res.json(await submitModel.options()); } catch (e) { next(e); }
};

exports.submit = async (req, res, next) => {
  try {
    const b = req.body || {};
    const description = text(b.description);
    if (!description || description.length < 20 || description.length > 1000) return bad(res, 'description');

    const incidentAt = new Date(b.incident_at);
    if (!b.incident_at || Number.isNaN(incidentAt.getTime()) || incidentAt.getTime() > Date.now()) return bad(res, 'incident_at');

    const categoryId = Number.isInteger(b.category_id) ? b.category_id : null;
    const category = text(b.category);
    if (categoryId === null && !category) return bad(res, 'category');

    const cityId = Number.isInteger(b.city_id) ? b.city_id : null;

    let amount = null;
    if (b.amount_lost !== undefined && b.amount_lost !== null && b.amount_lost !== '') {
      amount = Number(b.amount_lost);
      if (!Number.isFinite(amount) || amount < 0) return bad(res, 'amount_lost');
    }

    const evidenceIn = Array.isArray(b.evidence) ? b.evidence : [];
    if (evidenceIn.length > MAX_FILES) return bad(res, 'evidence');
    const evidence = [];
    for (const f of evidenceIn) {
      const type = FILE_TYPES[String((f && f.file_type) || '').toUpperCase()];
      const size = f && f.file_size_bytes;
      const name = text(f && f.file_name);
      if (!name || !type || !Number.isInteger(size) || size < 1 || size > 10485760) return bad(res, 'evidence');
      evidence.push({ file_name: name.slice(0, 255), file_type: type, file_size_bytes: size });
    }

    const report = await submitModel.submit(req.reporter, {
      category_id: categoryId,
      category: category,
      category_other_text: text(b.category_other_text),
      incident_at: incidentAt.toISOString(),
      description,
      city_id: cityId,
      city: text(b.city),
      incident_platform: text(b.incident_platform),
      platform_other_text: text(b.platform_other_text),
      suspect_name: text(b.suspect_name),
      suspect_contact_number: text(b.suspect_contact_number),
      ewallet_provider: text(b.ewallet_provider),
      suspect_link: text(b.suspect_link),
      amount_lost: amount,
      evidence_note: text(b.evidence_note),
      evidence,
    });
    res.status(201).json({ report });
  } catch (e) { next(e); }
};
