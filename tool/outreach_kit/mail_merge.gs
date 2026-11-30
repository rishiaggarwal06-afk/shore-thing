/**
 * Shore Thing partner outreach: Gmail mail merge for Google Sheets.
 *
 * Setup (once):
 *   1. Open sheets.new, then File → Import → Upload → tool/outreach/shortlist.csv
 *      → "Replace current sheet".
 *   2. Extensions → Apps Script. Delete what's there, paste this whole file, Save.
 *   3. Change SIGNATURE_ADDRESS below to your mailing address (a PO box is fine).
 *   4. Run "testToMyself" first: it sends you one example email to check.
 *      (Google asks for permission the first time: allow it.)
 *   5. Run "sendBatch". It sends up to DAILY_MAX emails and writes the time in the "sent" column.
 *      Run it again tomorrow (or Triggers → Add trigger → sendBatch, daily) until done.
 *
 * Free Gmail accounts can send to about 100 people a day from a script; 50 a day is
 * gentler and less likely to land in spam.
 */

const DAILY_MAX = 50;
const FROM_NAME = 'Rishi at Shore Thing';
const SIGNATURE_ADDRESS = 'YOUR MAILING ADDRESS HERE';

const SUBJECT = 'Featuring {{business}} on the {{beach}} page of our beach app?';

// Short, no-price version (Nov 30): one email for everyone, to gauge interest.
const BODY =
  'Hi {{business}} team,\n\n' +
  'I\'m Rishi, a student at the University of Virginia. My team built Shore Thing, a free iPhone app ' +
  'that helps people plan a beach day: fees, lifeguards, parking, a live 7-day forecast and what\'s ' +
  'nearby, for 50 beaches in 12 regions, including {{beach}}. 43 people are using it, and it\'s now in ' +
  'App Store review.\n\n' +
  'We\'re adding a "Local spots" section to each beach page so visitors can find places like yours. ' +
  'Would you like {{business}} featured on the {{beach}} page? A one-word reply is perfect.\n\n' +
  'Thanks,\nRishi\nShore Thing · shorethingva26@gmail.com\n{{address}}\n\n' +
  'If you\'d rather not hear from us, reply "no thanks" and we won\'t email again.';

function fill_(text, row) {
  return text
    .replace(/{{business}}/g, row.business)
    .replace(/{{beach}}/g, row.beach)
    .replace(/{{address}}/g, SIGNATURE_ADDRESS);
}

function bodyFor_(row) {
  return fill_(BODY, row);
}

function readSheet_() {
  const sheet = SpreadsheetApp.getActiveSheet();
  const values = sheet.getDataRange().getValues();
  const header = values[0].map(String);
  for (const col of ['sent', 'reply']) {
    if (!header.includes(col)) {
      header.push(col);
      sheet.getRange(1, header.length).setValue(col);
    }
  }
  const idx = Object.fromEntries(header.map((h, i) => [h, i]));
  const rows = values.slice(1).map((v, i) => ({
    line: i + 2,
    group: String(v[idx.group]),
    beach: String(v[idx.beach]),
    business: String(v[idx.business]),
    email: String(v[idx.email]).trim(),
    sent: v[idx.sent] || '',
  }));
  return { sheet, idx, rows };
}

/** Sends one example of each email to you, so you can check them first. */
function testToMyself() {
  const me = Session.getActiveUser().getEmail();
  const { rows } = readSheet_();
  const row = rows[0];
  if (row) GmailApp.sendEmail(me, '[TEST] ' + fill_(SUBJECT, row), bodyFor_(row), { name: FROM_NAME });
}

/** Sends the next batch, alternating A and B, and records the time sent. */
function sendBatch() {
  if (SIGNATURE_ADDRESS.indexOf('YOUR') === 0) {
    throw new Error('Set SIGNATURE_ADDRESS at the top of the script first.');
  }
  const { sheet, idx, rows } = readSheet_();
  const queue = rows.filter(r => !r.sent && r.email);
  const limit = Math.min(DAILY_MAX, MailApp.getRemainingDailyQuota());
  let sent = 0;
  while (sent < limit && queue.length) {
    const row = queue.shift();
    GmailApp.sendEmail(row.email, fill_(SUBJECT, row), bodyFor_(row), {
      name: FROM_NAME,
      replyTo: 'shorethingva26@gmail.com',
    });
    sheet.getRange(row.line, idx.sent + 1).setValue(new Date());
    sent++;
    Utilities.sleep(1500);
  }
  Logger.log('Sent ' + sent + '. Left: ' + queue.length + '.');
}
