const test = require("node:test");
const assert = require("node:assert/strict");
const { spawnSync } = require("node:child_process");
const { createNotifier } = require("../src/services/contact_notification");
const { generateQuestionnairePdf, isProjectQuestionnaire } = require("../src/services/contact_questionnaire_pdf");
const { createContactService } = require("../src/services/contact_service");
const config = { EMAIL_PROVIDER: "brevo", BREVO_API_KEY: "fixture-only", CONTACT_NOTIFICATION_TO: "business@example.test", EMAIL_FROM: "sender@example.test" };
const subject = "Website project questionnaire";
const fields = {
  firstName: "Adé", lastName: "Ọlá", email: "ada@example.test", subject,
  message: [
    subject, "First name: Adé", "Last name: Ọlá",
    "Registered business name / trading name: Example Creative Co.",
    "Public business registration number or details: TEST-001",
    "Business address: Lagos, Nigeria", "Business phone: +2348000000000",
    "Email address: ada@example.test",
    "Business activities and services: 1. Consulting\n2. Web design\n3. Technology",
    "Areas served: Lagos and online", "Operating hours: Mon–Fri: 09:00–17:00\nSat: Closed",
    "Company description: A sample business with a budget of ₦5000. Literal <script> (text) \\ not markup.",
    "Preferred website language(s): English and Yoruba", "Existing or preferred domain: example.test",
    "Brand preferences: Green, modern and clear", "Logo, photos and other materials: Ready to share",
  ].join("\n\n"),
};
test("PDF uses saved normalized contact, one private attached PDF, no fetch or extra send", async () => {
  let saved, calls = 0, body;
  const store = { async create(record) {
    saved = { ...record, _id: "fixture-123", createdAt: new Date("2026-12-27T21:00:00Z") };
    return saved;
  }, async updateOne() {} };
  const send = createNotifier({ config, fetchImpl: async (url, opts) => {
    assert.ok(saved);
    assert.equal(url, "https://api.brevo.com/v3/smtp/email");
    calls++;
    body = JSON.parse(opts.body);
    return { ok: true, json: async () => ({ messageId: "fixture" }) };
  } });
  const service = createContactService({ store, notify: send });
  const result = await service.createContactMessage({ ...fields, email: "ADA@example.test", to: "wrong@example.test" });
  assert.equal(result.notificationStatus, "accepted");
  assert.equal(calls, 1);
  assert.deepEqual(body.to, [{ email: config.CONTACT_NOTIFICATION_TO }]);
  assert.deepEqual(body.replyTo, { email: "ada@example.test" });
  assert.equal(body.subject, "New website project questionnaire");
  assert.ok(body.textContent.includes(fields.message));
  assert.equal(body.attachment.length, 1);
  assert.deepEqual(Object.keys(body.attachment[0]).sort(), ["content", "name"]);
  assert.equal(body.attachment[0].name, "website-questionnaire-fixture-123.pdf");
  const bytes = Buffer.from(body.attachment[0].content, "base64");
  assert.equal(bytes.subarray(0, 5).toString(), "%PDF-");
  assert.ok(bytes.length < 1024 * 1024);
  const extract = spawnSync("pdftotext", ["-layout", "-", "-"], { input: bytes });
  if (!extract.error) {
    assert.equal(extract.status, 0);
    const text = extract.stdout.toString().replace(/\s+/g, " ");
    for (const expected of ["Website project questionnaire", "fixture-123", "Adé Ọlá", "ada@example.test", "Example Creative Co.", "2. Web design", "₦5000", "Mon–Fri", "<script> (text)", "Ready to share"]) assert.ok(text.includes(expected), "missing " + expected);
  }
});
test("long multi-page PDF preserves final rows, Unicode fallback and extras", async () => {
  const long = { ...fields, id: "long", message: fields.message + "\n\nAdditional comments: " + "Long item text. ".repeat(900) + "END-MARKER 😀" };
  const pdf = await generateQuestionnairePdf(long);
  assert.ok(pdf.content.length < 1024 * 1024);
  const extract = spawnSync("pdftotext", ["-layout", "-", "-"], { input: pdf.content });
  if (!extract.error) {
    assert.equal(extract.status, 0);
    const text = extract.stdout.toString();
    assert.match(text, /END-MARKER/);
    assert.match(text, /U\+1F600/);
    assert.match(text, /Page 2 of/);
  }
});
test("general enquiry classification and provider failure do not attach or retry", async () => {
  for (const message of [{ ...fields, subject: "General enquiry" }, { ...fields, message: "Ordinary enquiry" }]) {
    assert.equal(isProjectQuestionnaire(message), false);
    let calls = 0;
    const send = createNotifier({ config, fetchImpl: async (_url, opts) => {
      calls++;
      const body = JSON.parse(opts.body);
      assert.equal(body.attachment, undefined);
      assert.equal(body.subject, "New portfolio enquiry");
      return { ok: false, status: 503 };
    } });
    assert.equal((await send(message)).status, "unknown");
    assert.equal(calls, 1);
  }
  let calls = 0;
  const send = createNotifier({ config, fetchImpl: async () => { calls++; throw Error("timeout"); } });
  assert.equal((await send(fields)).status, "unknown");
  assert.equal(calls, 1);
});
