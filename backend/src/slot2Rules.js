// Slot 2 pure rules (no database): form validation and file checks. Unit-tested without a DB.
const PLATFORMS = ['Facebook', 'Facebook Marketplace', 'GCash', 'Telegram', 'SMS', 'Other'];
const MAX_FILE_BYTES = 10 * 1024 * 1024;

// Reads the JSON body of the form into the column values; trims text, empty -> null.
function clean(body) {
  const text = (v, max) => {
    if (v === undefined || v === null) return null;
    const s = String(v).trim();
    return s === '' ? null : s.slice(0, max);
  };
  const platform = text(body.platform, 100);
  const amountRaw = body.amountLost === undefined || body.amountLost === null || body.amountLost === '' ? null : Number(body.amountLost);
  return {
    categoryId: body.categoryId ? Number(body.categoryId) : null,
    categoryOther: text(body.categoryOther, 100),
    incidentAt: text(body.incidentAt, 40),
    description: text(body.description, 1000),
    cityId: body.cityId ? Number(body.cityId) : null,
    platform,
    platformOther: platform === 'Other' ? text(body.platformOther, 100) : null,
    suspectContact: body.suspectContact ? String(body.suspectContact).replace(/\D/g, '').slice(0, 15) || null : null,
    ewallet: text(body.ewallet, 50),
    suspectName: text(body.suspectName, 100),
    suspectLink: text(body.suspectLink, 300),
    amountLost: Number.isFinite(amountRaw) ? amountRaw : null,
    evidenceNote: text(body.evidenceNote, 500),
  };
}

// Draft saving is lenient; only values that could break a column rule are refused.
function validateDraft(f) {
  const errors = {};
  if (f.platform && !PLATFORMS.includes(f.platform)) errors.platform = 'Choose a platform from the list.';
  if (f.suspectContact && !/^[0-9]{7,15}$/.test(f.suspectContact)) errors.suspectContact = 'Enter 7 to 15 digits.';
  if (f.amountLost !== null && f.amountLost < 0) errors.amountLost = 'Amount cannot be negative.';
  if (f.incidentAt && Number.isNaN(Date.parse(f.incidentAt))) errors.incidentAt = 'Enter a valid date and time.';
  return errors;
}

// Submit needs the required fields (wireframe: date and time, description 20+, city, incident type).
// `categories` is the list of {category_id, requires_specification}.
function validateSubmit(f, categories) {
  const errors = validateDraft(f);
  const cat = categories.find((c) => c.category_id === f.categoryId);
  if (!cat) errors.categoryId = 'Select the incident type.';
  else if (cat.requires_specification && !f.categoryOther) errors.categoryOther = 'Enter the incident type.';
  if (!f.incidentAt) errors.incidentAt = 'Tell us when it happened.';
  else if (!errors.incidentAt && Date.parse(f.incidentAt) > Date.now() + 5 * 60 * 1000) errors.incidentAt = 'The date cannot be in the future.';
  if (!f.description || f.description.length < 20) errors.description = 'Add at least 20 characters.';
  if (!f.cityId) errors.cityId = 'Select where it happened.';
  if (f.platform === 'Other' && !f.platformOther) errors.platformOther = 'Enter the platform.';
  return errors;
}

// File type is decided from the first bytes, not from the name or header the app sent.
function sniffType(buf) {
  if (buf.length >= 8 && buf.subarray(0, 8).equals(Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]))) return { type: 'PNG', ext: 'png' };
  if (buf.length >= 3 && buf[0] === 0xff && buf[1] === 0xd8 && buf[2] === 0xff) return { type: 'JPG', ext: 'jpg' };
  if (buf.length >= 5 && buf.subarray(0, 5).toString('latin1') === '%PDF-') return { type: 'PDF', ext: 'pdf' };
  return null;
}

// Keeps a safe display name: no folders, no control characters.
function safeName(name) {
  const base = String(name || 'file').split(/[\\/]/).pop().replace(/[\u0000-\u001f]/g, '').trim();
  return (base || 'file').slice(0, 255);
}

module.exports = { PLATFORMS, MAX_FILE_BYTES, clean, validateDraft, validateSubmit, sniffType, safeName };
