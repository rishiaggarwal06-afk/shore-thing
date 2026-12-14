const pptxgen = require("pptxgenjs");
const { applyTheme } = require("/root/.claude/skills/synced/ebd53c17-f139-474c-9d5a-23c341765c8b_ec967708-cc4a-4870-bacc-76da3491f937/pptx/scripts/apply_theme.js");

const D = "/tmp/claude-0/scratchpad/deck/";
const THEME = {
  name: "Shore Thing",
  headFontFace: "Arial",
  bodyFontFace: "Arial",
  colors: {
    dk1: "3C4043", lt1: "FFFFFF", dk2: "23302F", lt2: "FFF2DC",
    accent1: "2E8C99", accent2: "F2A541", accent3: "EF8354", accent4: "F9DE6B",
    accent5: "5BBFC9", accent6: "8A7F6E", hlink: "2E8C99", folHlink: "2E8C99",
  },
};
const HEX = { ink: "3C4043", soft: "6B6258", panel: "FFF9F1", teal: "2E8C99", mango: "F2A541", coral: "EF8354", line: "E3D3B8" };

const pres = new pptxgen();
pres.layout = "LAYOUT_16x9"; // 10 x 5.625
pres.theme = { headFontFace: THEME.headFontFace, bodyFontFace: THEME.bodyFontFace };
pres.title = "Shore Thing: Final Pitch";
pres.author = "Leo, Rishi, JP";
const C = pres.SchemeColor;

pres.defineSlideMaster({
  title: "CONTENT",
  background: { color: C.background2 },
  objects: [
    { image: { path: D + "icon.png", x: 8.55, y: 0.2, w: 1.2, h: 1.2 } },
    { placeholder: { options: { name: "title", type: "title", x: 0.5, y: 0.3, w: 7.8, h: 0.75, fontSize: 30, bold: false, color: C.text1, valign: "middle", align: "left", margin: 0 }, text: "" } },
  ],
  slideNumber: { x: 9.25, y: 5.25, w: 0.4, h: 0.25, fontSize: 9, color: C.text1 },
});

// ---------- helpers ----------
function txt(slide, text, o) { slide.addText(text, Object.assign({ isTextBox: true, margin: 0, color: C.text1, fontSize: 14, valign: "top" }, o)); }
function photoBox(slide, x, y, w, h, label, name) {
  slide.addShape(pres.shapes.ROUNDED_RECTANGLE, { x, y, w, h, rectRadius: 0.12, fill: { color: HEX.panel }, line: { color: HEX.soft, width: 1.25, dashType: "dash" }, objectName: name });
  slide.addText([
    { text: "PHOTO NEEDED", options: { bold: true, fontSize: 12, color: C.accent3, breakLine: true } },
    { text: label, options: { fontSize: 11, color: C.text1 } },
  ], { x: x + 0.2, y: y + 0.2, w: w - 0.4, h: h - 0.4, isTextBox: true, align: "center", valign: "middle", margin: 0, objectName: name + " label" });
}
function phone(slide, path, x, y, w, aspect, name) {
  const h = w / aspect;
  slide.addImage({ path, x, y, w, h, rounding: false, objectName: name, shadow: { type: "outer", color: "8A7F6E", opacity: 0.35, blur: 6, offset: 2, angle: 90 } });
  return h;
}
function chip(slide, text, x, y, w) {
  slide.addShape(pres.shapes.ROUNDED_RECTANGLE, { x, y, w, h: 0.42, rectRadius: 0.21, fill: { color: HEX.panel }, line: { color: HEX.teal, width: 1 } });
  slide.addText(text, { x: x + 0.15, y, w: w - 0.3, h: 0.42, fontSize: 11, color: C.accent1, valign: "middle", isTextBox: true, margin: 0 });
}
function stat(slide, big, label, x, y, w, color, name) {
  slide.addText(big, { x, y, w, h: 0.62, fontSize: 32, bold: true, color: color, isTextBox: true, margin: 0, valign: "bottom", objectName: name });
  slide.addText(label, { x, y: y + 0.66, w, h: 0.6, fontSize: 11, color: C.text1, isTextBox: true, margin: 0, valign: "top" });
}

// ---------- 1. Problem ----------
pres.addSection({ title: "Pitch" });
let s = pres.addSlide({ masterName: "CONTENT", sectionTitle: "Pitch" });
s.addText("Beach info is scattered", { placeholder: "title" });
txt(s, "Shore-thing  ·  Leo, Rishi, JP", { x: 0.5, y: 0.1, w: 5, h: 0.22, fontSize: 9, fontFace: "Courier New" });
txt(s, "Ever driven to the beach and found bad weather, a $20 badge, or nowhere to park? The information exists, but it's spread across weather apps, town websites and Instagram.", { x: 0.5, y: 1.2, w: 5.0, h: 0.95, fontSize: 15 });
stat(s, "$32M", "Monmouth County beach revenue, 2025 (Asbury Park Press)", 0.5, 2.25, 1.55, C.accent1, "Stat revenue");
stat(s, "$145", "top 2026 season badge; prices vary by town (NJ.com)", 2.2, 2.25, 1.55, C.accent1, "Stat badge");
stat(s, "57%", "find beaches via friends, 55% via social (Beach.com)", 3.9, 2.25, 1.6, C.accent1, "Stat discovery");
s.addShape(pres.shapes.ROUNDED_RECTANGLE, { x: 0.5, y: 3.85, w: 5.0, h: 0.95, rectRadius: 0.12, fill: { color: HEX.panel }, line: { color: HEX.line, width: 0.75 }, objectName: "Quote card" });
s.addText([
  { text: "“Some of my friends complain about going surfing and it not being what they wanted.”", options: { italic: true, fontSize: 13, breakLine: true } },
  { text: "Student interview, one of 30+ conversations", options: { fontSize: 10, color: C.text1 } },
], { x: 0.7, y: 3.9, w: 4.6, h: 0.85, isTextBox: true, margin: 0, valign: "middle", color: C.text1 });
photoBox(s, 5.85, 1.6, 3.65, 3.2, "Your own photo of a disappointing beach day: rain, a packed lot, a closed beach or red flags", "Photo problem");
s.addNotes(`[Presenter: Leo, ~80 s]
Open with the question. Then: beach trips aren't cheap or simple. Monmouth County alone took in over $32 million from beaches last year, season badges reach $145, and every town has different prices and rules. People find beaches through friends and social media, but nobody puts fees, lifeguards, parking and conditions in one place. In our interviews the same story kept coming up: people drive out and the day isn't what they expected.
Macro evidence: the three stats. Micro evidence: the interview quote.`);

// ---------- 2. Solution ----------
s = pres.addSlide({ masterName: "CONTENT", sectionTitle: "Pitch" });
s.addText("Know your beach before you go", { placeholder: "title" });
txt(s, "A free iPhone app for beachgoers planning a day trip or vacation: families, students, surfers and snorkelers.", { x: 0.5, y: 1.2, w: 4.1, h: 0.75, fontSize: 14 });
const steps = [
  ["1", "Pick a beach", "on the map, by search, or filter by activity (calm swimming, snorkeling, surf…)"],
  ["2", "See the essentials", "entry fee, lifeguards, waves, parking, food and restrooms"],
  ["3", "Check conditions", "live 7-day forecast plus the best month to go"],
];
steps.forEach(([n, head, body], i) => {
  const y = 2.05 + i * 0.78;
  s.addShape(pres.shapes.OVAL, { x: 0.5, y, w: 0.46, h: 0.46, fill: { color: HEX.teal }, line: { color: HEX.teal }, objectName: "Step " + n });
  s.addText(n, { x: 0.5, y, w: 0.46, h: 0.46, fontSize: 15, bold: true, color: "FFFFFF", align: "center", valign: "middle", isTextBox: true, margin: 0 });
  s.addText([
    { text: head, options: { bold: true, fontSize: 14, breakLine: true } },
    { text: body, options: { fontSize: 11.5 } },
  ], { x: 1.12, y: y - 0.04, w: 3.45, h: 0.72, isTextBox: true, margin: 0, color: C.text1, valign: "top" });
});
chip(s, "Bird-in-hand: a teammate from the Jersey Shore + Rishi's wave-safety research", 0.5, 4.5, 4.15);
const pw = 1.5, asp = 600 / 1304;
phone(s, D + "1-map.jpg", 4.85, 1.6, pw, asp, "Screenshot map");
phone(s, D + "3-beach-page.jpg", 6.45, 1.6, pw, asp, "Screenshot beach page");
phone(s, D + "4-forecast.jpg", 8.05, 1.6, pw, asp, "Screenshot forecast");
s.addNotes(`[Presenter: Rishi, ~85 s]
Shore Thing is a free iPhone app. You pick a beach on the map or filter by what you want to do, you see the practical stuff (fees, lifeguards, waves, parking, food, restrooms), and you check a live 7-day forecast and the best month to go. 50 beaches in 12 regions so far, starting with the Jersey Shore.
Class concept: bird-in-hand. We built from what we already had: [teammate] grew up on the Jersey Shore, and Rishi has done research on wave safety.
[UPDATE if needed: confirm which teammate is from the Jersey Shore.]`);

// ---------- 3. Traction ----------
s = pres.addSlide({ masterName: "CONTENT", sectionTitle: "Pitch" });
s.addText("Traction: built, tested and iterating", { placeholder: "title" });
stat(s, "43", "people using the app right now", 0.5, 1.15, 2.1, C.accent1, "Stat users");
stat(s, "Submitted", "to the App Store; beta live on TestFlight", 2.75, 1.15, 2.35, C.accent1, "Stat app store");
stat(s, "10 / 10", "students interviewed said they'd use it on their next beach trip", 0.5, 2.5, 2.1, C.accent2, "Stat interviews");
stat(s, "8 / 10", "prototype testers would use it again; 2 already planning trips with it", 2.75, 2.5, 2.35, C.accent2, "Stat testers");
s.addShape(pres.shapes.ROUNDED_RECTANGLE, { x: 0.5, y: 3.9, w: 4.6, h: 0.95, rectRadius: 0.12, fill: { color: HEX.panel }, line: { color: HEX.line, width: 0.75 }, objectName: "Partner card" });
s.addText([
  { text: "Ocean County Public Affairs called it “a real need”", options: { bold: true, fontSize: 12.5, breakLine: true } },
  { text: "and 196 beach businesses have been contacted about featured listings", options: { fontSize: 11.5 } },
], { x: 0.7, y: 3.98, w: 4.25, h: 0.8, isTextBox: true, margin: 0, color: C.text1, valign: "middle" });
// before / after
txt(s, "v1 (Nov 9)", { x: 5.4, y: 1.6, w: 1.7, h: 0.25, fontSize: 11, bold: true, align: "center" });
txt(s, "Now", { x: 7.6, y: 1.6, w: 1.7, h: 0.25, fontSize: 11, bold: true, align: "center", color: C.accent1 });
phone(s, D + "old_map.jpg", 5.52, 1.9, 1.45, 446 / 886, "Screenshot v1");
phone(s, D + "1-map.jpg", 7.8, 1.9, 1.33, asp, "Screenshot now");
s.addShape(pres.shapes.RIGHT_ARROW, { x: 7.12, y: 3.15, w: 0.5, h: 0.35, fill: { color: HEX.mango }, line: { color: HEX.mango }, objectName: "Arrow" });
txt(s, "Testers said v1 felt cluttered: we cut the banners, gave the map the whole screen, made any beach 2 taps away and added a live forecast", { x: 5.4, y: 4.82, w: 3.75, h: 0.45, fontSize: 10, color: C.text1 });
s.addNotes(`[Presenter: JP, ~90 s]
This isn't a mock-up. 43 people are using the app right now, it's been submitted to the App Store and the beta is on TestFlight.
Customer development: 10 of 10 students we interviewed said they'd use it, 8 of 10 prototype testers would use it again and two are already planning trips with it. Ocean County Public Affairs called it a real need.
MVP and iteration: on the right is our first version from November 9 and today's. Testers said it felt cluttered, so we removed the banners, gave the map the whole screen, made every beach two taps away and added a live forecast.
[UPDATE: user count, and "Approved / live on the App Store" if Apple approves before the presentation.]`);

// ---------- 4. Business model ----------
s = pres.addSlide({ masterName: "CONTENT", sectionTitle: "Pitch" });
s.addText("Business model: local businesses pay", { placeholder: "title" });
s.addShape(pres.shapes.ROUNDED_RECTANGLE, { x: 0.5, y: 1.2, w: 4.3, h: 1.55, rectRadius: 0.12, fill: { color: HEX.panel }, line: { color: HEX.line, width: 0.75 }, objectName: "Pricing card" });
s.addText([
  { text: "$12 / month", options: { bold: true, fontSize: 26, color: C.accent1, breakLine: true } },
  { text: "per business for a featured “Local spot” on its beach page (surf shops, rentals, beach bars). Monthly card subscription, cancel any time. Beachgoers pay nothing; no ads, no data sold.", options: { fontSize: 11.5 } },
], { x: 0.7, y: 1.3, w: 3.95, h: 1.35, isTextBox: true, margin: 0, color: C.text1, valign: "top" });
txt(s, "Margin", { x: 0.5, y: 2.95, w: 4.3, h: 0.3, fontSize: 14, bold: true });
s.addText([
  { text: "Costs today: $50–100 a month (map + weather data, Apple developer account)", options: { bullet: true, breakLine: true } },
  { text: "≈ $11.35 kept per partner after card fees, so 9 partners cover all costs", options: { bullet: true, breakLine: true } },
  { text: "Costs are mostly fixed, so margin grows with every partner: 40 partners ≈ $480/mo vs ≈ $150 costs", options: { bullet: true } },
], { x: 0.5, y: 3.3, w: 4.3, h: 1.6, fontSize: 11.5, color: C.text1, isTextBox: true, margin: 0, paraSpaceAfter: 5, valign: "top" });
s.addChart(pres.charts.BAR, [{ name: "Interested", labels: ["A: no price shown", "B: $12/month shown"], values: [8, 5] }], {
  x: 5.15, y: 1.45, w: 4.35, h: 3.0, barDir: "col",
  showTitle: true, title: "A/B price test: businesses interested (%)", titleFontSize: 12, titleColor: "3C4043", titleFontFace: "+mn-lt",
  chartColors: ["2E8C99", "F2A541"], showValue: true, dataLabelPosition: "outEnd", dataLabelFontSize: 12, dataLabelColor: "3C4043", dataLabelFormatCode: '0"%"',
  catAxisLabelColor: "3C4043", catAxisLabelFontSize: 11, catAxisLabelFontFace: "+mn-lt", valAxisHidden: true, valAxisMinVal: 0, valAxisMaxVal: 12,
  valGridLine: { style: "none" }, catGridLine: { style: "none" }, showLegend: false, dataLabelFontFace: "+mn-lt", objectName: "AB chart",
});
txt(s, "98 businesses per group, emailed Nov 2026. Preliminary: replies still coming in.", { x: 5.15, y: 4.5, w: 4.35, h: 0.45, fontSize: 10, color: C.text1 });
s.addNotes(`[Presenter: Rishi, ~90 s]
Beachgoers use it free: no ads, no data sold. We make money from local businesses, $12 a month for a featured listing on their beach's page, billed monthly by card.
To test the price we ran an A/B test: 196 beach businesses, half saw no price, half saw $12 a month. [UPDATE with final numbers: X% vs Y% interested.]
Margin: we run on $50 to $100 a month. After card fees we keep about $11.35 per partner, so nine partners cover all costs. Costs are mostly fixed, so margin grows with each partner; at 40 partners that's about $480 a month against roughly $150 in costs once we're on paid map and weather plans.
Class concept: affordable loss. We only spend what we can afford to lose while we prove demand.
[PRELIMINARY NUMBERS: the 8% and 5% in the chart are placeholders. Replace with the real results.]`);

// ---------- 5. Go-to-market ----------
s = pres.addSlide({ masterName: "CONTENT", sectionTitle: "Pitch" });
s.addText("Go-to-market: start on the Jersey Shore", { placeholder: "title" });
txt(s, "Beachhead: Jersey Shore day-trippers (students and families from NJ, NY and PA) before summer 2027. A niche with little direct competition.", { x: 0.5, y: 1.15, w: 5.3, h: 0.65, fontSize: 13.5 });
const ch = [
  ["Friends and campus", "57% find beaches through friends. All 43 current users came by word of mouth, with $0 ad spend.", HEX.teal],
  ["Short social video", "55% use social media for beaches; two-thirds of Gen Z travelers plan on social.", HEX.mango],
  ["Local partners", "Ocean County's tourism office already engaged; featured businesses share their listing.", HEX.coral],
];
ch.forEach(([h, b, col], i) => {
  const y = 1.95 + i * 0.86;
  s.addShape(pres.shapes.OVAL, { x: 0.5, y: y + 0.05, w: 0.38, h: 0.38, fill: { color: col }, line: { color: col }, objectName: "Channel dot " + (i + 1) });
  s.addText([
    { text: h, options: { bold: true, fontSize: 13.5, breakLine: true } },
    { text: b, options: { fontSize: 11.5 } },
  ], { x: 1.05, y, w: 4.75, h: 0.78, isTextBox: true, margin: 0, color: C.text1, valign: "top" });
});
chip(s, "Evidence: 10/10 interviews · 8/10 testers · A/B price test", 0.5, 4.6, 4.3);
photoBox(s, 6.15, 1.6, 3.35, 3.2, "You showing the app to someone, or your QR code / flyer shared on campus or at a beach", "Photo GTM");
s.addNotes(`[Presenter: Leo, ~85 s]
We start where we know best: the Jersey Shore, with students and families from New Jersey, New York and Pennsylvania who drive down for the day, launching before Memorial Day 2027. It's a niche with little direct competition.
Channels match how people already find beaches: friends (57%), so campus and word of mouth, which is how all 43 of our current users found us, with zero ad spend; short social videos, since 55% use social media for this and two-thirds of Gen Z travelers plan on social; and local partners like Ocean County's tourism office and the businesses we feature, who share their listing.
Evidence it works: interviews, testers, and the A/B price test on the last slide.`);

// ---------- 6. Differentiation ----------
s = pres.addSlide({ masterName: "CONTENT", sectionTitle: "Pitch" });
s.addText("Why Shore Thing beats the alternatives", { placeholder: "title" });
const Y = { text: "Yes", c: "2E8C99" }, P = { text: "Partly", c: "B07A1E" }, N = { text: "No", c: "9A8F80" };
const rows = [
  ["Fees, lifeguards and parking in one place", Y, N, N, P, Y],
  ["Live beach forecast (waves, water temp)", Y, N, Y, N, N],
  ["Filter beaches by activity", Y, N, P, N, N],
  ["Best month to go", Y, N, N, P, N],
  ["Many beaches in one app", Y, Y, Y, Y, N],
  ["Free", Y, Y, P, Y, Y],
];
const head = ["", "Shore Thing", "Google Maps", "Surfline", "TripAdvisor", "Town websites"];
const tableRows = [head.map((h, i) => ({ text: h, options: { bold: true, fontSize: 11, color: i === 1 ? "FFFFFF" : "3C4043", fill: { color: i === 1 ? "2E8C99" : "FFF9F1" }, align: i ? "center" : "left" } }))];
rows.forEach((r) => tableRows.push(r.map((v, i) => i === 0
  ? { text: v, options: { fontSize: 11, color: "3C4043", fill: { color: "FFF9F1" } } }
  : { text: v.text, options: { fontSize: 11, bold: i === 1, color: v.c, align: "center", fill: { color: i === 1 ? "E4F2F3" : "FFF9F1" } } })));
s.addTable(tableRows, { x: 0.5, y: 1.25, w: 6.6, colW: [2.05, 0.85, 0.85, 0.8, 1.08, 0.92], rowH: 0.42, border: { type: "solid", pt: 0.75, color: "E3D3B8" }, valign: "middle", fontFace: "Arial", objectName: "Comparison table" });
s.addShape(pres.shapes.ROUNDED_RECTANGLE, { x: 7.4, y: 1.6, w: 2.1, h: 3.25, rectRadius: 0.12, fill: { color: HEX.panel }, line: { color: HEX.line, width: 0.75 }, objectName: "5x card" });
s.addText([
  { text: "5 tabs → 1", options: { bold: true, fontSize: 22, color: C.accent1, breakLine: true } },
  { text: "Today: weather app + town site + maps + Instagram + surf report.", options: { fontSize: 11.5, breakLine: true } },
  { text: " ", options: { fontSize: 6, breakLine: true } },
  { text: "With Shore Thing: one search, under a minute.", options: { fontSize: 11.5, bold: true } },
], { x: 7.55, y: 1.75, w: 1.8, h: 2.95, isTextBox: true, margin: 0, color: C.text1, valign: "top" });
txt(s, "Based on each service's public features, Nov 2026. Surfline's full forecasts need a paid plan.", { x: 0.5, y: 4.35, w: 6.6, h: 0.4, fontSize: 10, color: C.text1 });
s.addNotes(`[Presenter: JP, ~85 s]
What do people use today? Google Maps shows where a beach is but not what it costs or what the water's like. Surfline is great for surfers but built around surf forecasts, with the full version behind a paywall. TripAdvisor has reviews, not conditions. Town websites have fees and rules, but only for one town.
Shore Thing is the only one that puts the practical details and the conditions together, for many beaches, for free. Instead of five tabs (weather app, town site, maps, Instagram, surf report) it's one search. That's our 5x: one place instead of five, in under a minute.
[Optional: time a friend planning a beach day with and without the app to back the "under a minute" claim.]`);

// ---------- 7. Ask ----------
s = pres.addSlide({ masterName: "CONTENT", sectionTitle: "Pitch" });
s.addText("The ask: $10,000 to own summer 2027", { placeholder: "title" });
txt(s, "Non-dilutive funding (pitch competitions, university and small-business grants, or friends and family), so the team keeps full ownership while we prove the model.", { x: 0.5, y: 1.15, w: 4.5, h: 0.85, fontSize: 13 });
s.addChart(pres.charts.BAR, [{ name: "Use of funds", labels: ["Summer launch marketing", "12 months of operating costs", "More beaches + data checks", "Android version", "Partner sales kit", "Reserve"], values: [4000, 2000, 1500, 1000, 500, 1000] }], {
  x: 0.4, y: 2.05, w: 4.8, h: 2.95, barDir: "bar", showTitle: true, title: "Use of funds", titleFontSize: 12, titleColor: "3C4043", titleFontFace: "+mn-lt",
  chartColors: ["2E8C99"], showValue: true, dataLabelPosition: "outEnd", dataLabelFormatCode: '"$"#,##0', dataLabelFontSize: 10, dataLabelColor: "3C4043", dataLabelFontFace: "+mn-lt",
  catAxisLabelColor: "3C4043", catAxisLabelFontSize: 10, catAxisLabelFontFace: "+mn-lt", catAxisOrientation: "maxMin", valAxisHidden: true, valAxisMaxVal: 5200,
  valGridLine: { style: "none" }, catGridLine: { style: "none" }, showLegend: false, objectName: "Use of funds chart",
});
s.addShape(pres.shapes.ROUNDED_RECTANGLE, { x: 5.5, y: 1.6, w: 4.0, h: 3.25, rectRadius: 0.12, fill: { color: HEX.panel }, line: { color: HEX.line, width: 0.75 }, objectName: "Milestones card" });
txt(s, "Where it gets us: liftoff", { x: 5.7, y: 1.75, w: 3.6, h: 0.35, fontSize: 15, bold: true });
s.addText([
  { text: "Memorial Day 2027: launch across the Jersey Shore", options: { bullet: true, breakLine: true } },
  { text: "End of summer: 2,000 users and 40 paying partners", options: { bullet: true, breakLine: true } },
  { text: "≈ $480/mo revenue vs ≈ $150 costs: self-sustaining, no further funding needed", options: { bullet: true, breakLine: true } },
  { text: "Then: Florida and the Outer Banks, using the same playbook", options: { bullet: true } },
], { x: 5.7, y: 2.2, w: 3.65, h: 2.5, fontSize: 12, color: C.text1, isTextBox: true, margin: 0, paraSpaceAfter: 7, valign: "top" });
txt(s, "Know your beach before you go.  Thank you!", { x: 5.5, y: 4.95, w: 4.0, h: 0.3, fontSize: 12, italic: true, align: "right" });
s.addNotes(`[Presenter: all, ~90 s, end with questions]
We're asking for $10,000 in non-dilutive funding (pitch competitions, grants, or friends and family), so we keep full ownership while we prove the model.
40% goes to the summer launch: social video, campus promotion and beach-town flyers. $2,000 covers a full year of paid map and weather data. The rest adds beaches and checks the data, builds the Android version, and makes a simple sales kit for partners, with $1,000 in reserve.
Where it gets us: launch across the Jersey Shore by Memorial Day 2027, and by the end of summer 2,000 users and 40 paying partners. That's about $480 a month against about $150 in costs, so the business sustains itself with no more funding. Then we take the same playbook to Florida and the Outer Banks.
Class concept: affordable loss. $10K is the most we need to reach liftoff.
[ADJUST: targets and budget split are our estimates; change them if the team prefers different goals.]`);

(async () => {
  await pres.writeFile({ fileName: D + "Shore-Thing-Final-Pitch.pptx" });
  await applyTheme(D + "Shore-Thing-Final-Pitch.pptx", THEME);
  console.log("done");
})();
