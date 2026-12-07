// The storage_key of an evidence file the app uploaded to Supabase Storage (bucket "evidence"):
//   <reporter id>/<timestamp>.<ext>        (supabase/README.md, section 6)
// The key must be in the signed-in reporter's own folder and its extension must match the file type.
const EXT_TYPES = { png: 'PNG', jpg: 'JPG', jpeg: 'JPG', pdf: 'PDF' };

// Returns the trimmed key when it is valid for this reporter and file type, otherwise null.
function evidenceKey(reporterId, key, fileType) {
  if (typeof key !== 'string') return null;
  const k = key.trim();
  const m = /^([0-9a-f-]{36})\/([A-Za-z0-9._-]+)\.(png|jpe?g|pdf)$/i.exec(k);
  if (!m || m[1].toLowerCase() !== String(reporterId).toLowerCase() || m[2].includes('..')) return null;
  const type = String(fileType || '').toUpperCase();
  if (EXT_TYPES[m[3].toLowerCase()] !== (type === 'JPEG' ? 'JPG' : type)) return null;
  return k;
}

module.exports = { evidenceKey };
