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
 *      (47 businesses fit in one day.)
 *   6. Every day or two, run "checkReplies": it marks "replied" in the "reply" column for anyone
 *      who has written back. Open those emails and change it to yes / maybe / no.
 *   7. After FOLLOW_UP_DAYS, run "sendFollowUps": one short nudge to anyone who hasn't replied,
 *      written in the "followup" column. Only one follow-up per business, ever.
 *
 * Run this from the shorethingva26@gmail.com Google account, so the emails come from
 * Shore Thing's address and the replies land in the inbox that checkReplies searches.
 *
 * Free Gmail accounts can send to about 100 people a day from a script; 50 a day is
 * gentler and less likely to land in spam.
 */

const DAILY_MAX = 50;
const FOLLOW_UP_DAYS = 5;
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

// One short nudge, sent once, to businesses that haven't replied after FOLLOW_UP_DAYS.
const FOLLOW_UP_BODY =
  'Hi {{business}} team,\n\n' +
  'Just bringing this back to the top of your inbox: would you like {{business}} featured on the ' +
  '{{beach}} page of Shore Thing, our free beach app? A yes or no is perfect, and either answer helps.\n\n' +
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
  for (const col of ['sent', 'reply', 'followup']) {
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
    reply: String(v[idx.reply] || '').trim(),
    followup: v[idx.followup] || '',
  }));
  return { sheet, idx, rows };
}

/** Sends you one example of the email, so you can check it first. */
function testToMyself() {
  const me = Session.getActiveUser().getEmail();
  const { rows } = readSheet_();
  const row = rows[0];
  if (row) GmailApp.sendEmail(me, '[TEST] ' + fill_(SUBJECT, row), bodyFor_(row), { name: FROM_NAME });
}

/** Sends the next batch (up to DAILY_MAX) and records the time each one was sent. */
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

/**
 * Looks in this Gmail inbox for a reply from each business that was emailed, and writes
 * "replied" in the reply column (it never overwrites what you've typed there).
 */
function checkReplies() {
  const { sheet, idx, rows } = readSheet_();
  let found = 0;
  for (const row of rows) {
    if (!row.sent || row.reply || !row.email) continue;
    const threads = GmailApp.search('from:' + row.email + ' newer_than:60d', 0, 1);
    if (threads.length) {
      sheet.getRange(row.line, idx.reply + 1).setValue('replied');
      found++;
    }
  }
  Logger.log('New replies: ' + found + '. Open them and change "replied" to yes / maybe / no.');
}

/** One follow-up to businesses with no reply FOLLOW_UP_DAYS after the first email. */
function sendFollowUps() {
  if (SIGNATURE_ADDRESS.indexOf('YOUR') === 0) {
    throw new Error('Set SIGNATURE_ADDRESS at the top of the script first.');
  }
  checkReplies(); // don't nudge anyone who already answered
  const { sheet, idx, rows } = readSheet_();
  const due = Date.now() - FOLLOW_UP_DAYS * 24 * 60 * 60 * 1000;
  const queue = rows.filter(r => r.sent && !r.reply && !r.followup && r.email && new Date(r.sent).getTime() < due);
  const limit = Math.min(DAILY_MAX, MailApp.getRemainingDailyQuota());
  let sent = 0;
  while (sent < limit && queue.length) {
    const row = queue.shift();
    // "Re:" + the same subject, so it shows up in the same conversation as the first email.
    GmailApp.sendEmail(row.email, 'Re: ' + fill_(SUBJECT, row), fill_(FOLLOW_UP_BODY, row), {
      name: FROM_NAME,
      replyTo: 'shorethingva26@gmail.com',
    });
    sheet.getRange(row.line, idx.followup + 1).setValue(new Date());
    sent++;
    Utilities.sleep(1500);
  }
  Logger.log('Follow-ups sent: ' + sent + '. Still waiting: ' + queue.length + '.');
}

/** Counts for the pitch deck: emailed, replied, and yes / maybe / no. */
function summary() {
  const { rows } = readSheet_();
  const sent = rows.filter(r => r.sent);
  const count = word => sent.filter(r => r.reply.toLowerCase() === word).length;
  const replied = sent.filter(r => r.reply).length;
  Logger.log('Emailed: ' + sent.length + '. Replied: ' + replied + '. Yes: ' + count('yes') +
    ', maybe: ' + count('maybe') + ', no: ' + count('no') + '.');
}
