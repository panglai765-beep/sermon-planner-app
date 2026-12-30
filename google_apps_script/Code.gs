/**
 * Sermon Planner Flutter App - Google Sheets Sync Script (with Subcategories)
 * Deploy as Web App: Execute as "Me", Who has access: "Anyone"
 */

const SHEETS_SCHEMA = {
  Categories: ['id', 'name', 'color_key', 'parent_id', 'sort_order', 'updated_at', 'is_deleted'],
  Sermons: ['id', 'title', 'category_id', 'subcategory_id', 'reference', 'quote', 'outline', 'notes', 'created_at', 'updated_at', 'is_highlighted', 'is_deleted'],
  Schedules: ['id', 'sermon_id', 'date', 'time', 'location', 'occasion', 'notes', 'status', 'updated_at', 'is_deleted']
};

function getOrInitSheet_(ss, name, headers) {
  let sheet = ss.getSheetByName(name);
  if (!sheet) {
    sheet = ss.insertSheet(name);
    sheet.appendRow(headers);
    sheet.setFrozenRows(1);
  } else if (sheet.getLastRow() === 0) {
    sheet.appendRow(headers);
    sheet.setFrozenRows(1);
  }
  return sheet;
}

function readTable_(ss, name, headers, idPrefix) {
  const sheet = getOrInitSheet_(ss, name, headers);
  const lastRow = sheet.getLastRow();
  if (lastRow <= 1) return [];
  const values = sheet.getRange(2, 1, lastRow - 1, headers.length).getValues();
  const nowIso = new Date().toISOString();
  const rows = [];

  for (let i = 0; i < values.length; i++) {
    const row = values[i];
    if (row.every(c => String(c).trim() === '')) continue;

    const obj = {};
    headers.forEach((h, idx) => {
      let val = row[idx];
      if (val instanceof Date) {
        if (h === 'date') {
          val = Utilities.formatDate(val, Session.getScriptTimeZone(), 'yyyy-MM-dd');
        } else if (h === 'time') {
          val = Utilities.formatDate(val, Session.getScriptTimeZone(), 'HH:mm');
        } else {
          val = val.toISOString();
        }
      }
      obj[h] = val === undefined || val === null ? '' : val;
    });

    if (!String(obj.id).trim()) {
      obj.id = idPrefix + '-' + (Date.now() + i);
      sheet.getRange(i + 2, 1).setValue(obj.id);
    }
    if (!String(obj.updated_at).trim()) {
      obj.updated_at = nowIso;
      const uIdx = headers.indexOf('updated_at');
      if (uIdx >= 0) sheet.getRange(i + 2, uIdx + 1).setValue(obj.updated_at);
    }
    if (headers.indexOf('created_at') >= 0 && !String(obj.created_at).trim()) {
      obj.created_at = nowIso;
      sheet.getRange(i + 2, headers.indexOf('created_at') + 1).setValue(obj.created_at);
    }
    obj.is_deleted = String(obj.is_deleted).toLowerCase() === 'true' || obj.is_deleted === 1 || obj.is_deleted === true;
    rows.push(obj);
  }
  return rows;
}

function writeTable_(ss, name, headers, items) {
  const sheet = getOrInitSheet_(ss, name, headers);
  sheet.clearContents();
  sheet.appendRow(headers);
  if (!items || items.length === 0) return;

  const matrix = items.map(item => headers.map(h => {
    const v = item[h];
    if (v === undefined || v === null) return '';
    return v;
  }));
  sheet.getRange(2, 1, matrix.length, headers.length).setValues(matrix);
}

function mergeItems_(remoteList, incomingList) {
  const map = {};
  (remoteList || []).forEach(r => { map[String(r.id)] = r; });
  (incomingList || []).forEach(inc => {
    const id = String(inc.id || '');
    if (!id) return;
    const cur = map[id];
    if (!cur || String(inc.updated_at || '') >= String(cur.updated_at || '')) {
      map[id] = inc;
    }
  });
  return Object.keys(map).map(k => map[k]);
}

function doGet() {
  const ss = SpreadsheetApp.getActiveSpreadsheet();
  const payload = {
    ok: true,
    categories: readTable_(ss, 'Categories', SHEETS_SCHEMA.Categories, 'cat'),
    sermons: readTable_(ss, 'Sermons', SHEETS_SCHEMA.Sermons, 'sermon'),
    schedules: readTable_(ss, 'Schedules', SHEETS_SCHEMA.Schedules, 'sched')
  };
  return ContentService.createTextOutput(JSON.stringify(payload))
    .setMimeType(ContentService.MimeType.JSON);
}

function doPost(e) {
  try {
    const ss = SpreadsheetApp.getActiveSpreadsheet();
    const body = JSON.parse(e.postData.contents || '{}');
    const action = body.action || 'sync';

    const remoteCats = readTable_(ss, 'Categories', SHEETS_SCHEMA.Categories, 'cat');
    const remoteSermons = readTable_(ss, 'Sermons', SHEETS_SCHEMA.Sermons, 'sermon');
    const remoteSchedules = readTable_(ss, 'Schedules', SHEETS_SCHEMA.Schedules, 'sched');

    if (action === 'pull') {
      return ContentService.createTextOutput(JSON.stringify({
        ok: true,
        categories: remoteCats,
        sermons: remoteSermons,
        schedules: remoteSchedules
      })).setMimeType(ContentService.MimeType.JSON);
    }

    if (action === 'push') {
      writeTable_(ss, 'Categories', SHEETS_SCHEMA.Categories, body.categories || []);
      writeTable_(ss, 'Sermons', SHEETS_SCHEMA.Sermons, body.sermons || []);
      writeTable_(ss, 'Schedules', SHEETS_SCHEMA.Schedules, body.schedules || []);
      return ContentService.createTextOutput(JSON.stringify({ ok: true }))
        .setMimeType(ContentService.MimeType.JSON);
    }

    const mergedCats = mergeItems_(remoteCats, body.categories || []);
    const mergedSermons = mergeItems_(remoteSermons, body.sermons || []);
    const mergedSchedules = mergeItems_(remoteSchedules, body.schedules || []);

    writeTable_(ss, 'Categories', SHEETS_SCHEMA.Categories, mergedCats);
    writeTable_(ss, 'Sermons', SHEETS_SCHEMA.Sermons, mergedSermons);
    writeTable_(ss, 'Schedules', SHEETS_SCHEMA.Schedules, mergedSchedules);

    return ContentService.createTextOutput(JSON.stringify({
      ok: true,
      categories: mergedCats,
      sermons: mergedSermons,
      schedules: mergedSchedules
    })).setMimeType(ContentService.MimeType.JSON);
  } catch (err) {
    return ContentService.createTextOutput(JSON.stringify({
      ok: false,
      error: String(err)
    })).setMimeType(ContentService.MimeType.JSON);
  }
}
