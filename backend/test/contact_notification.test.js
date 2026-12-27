const test = require("node:test");
const assert = require("node:assert/strict");
const request = require("supertest");
const express = require("express");
const { createContactRouter } = require("../src/routes/contact");
const { createContactService } = require("../src/services/contact_service");
const { createNotifier } = require("../src/services/contact_notification");
const { errorHandler } = require("../src/middleware/error_handler");

const config = {
  EMAIL_PROVIDER: "brevo", BREVO_API_KEY: "fixture-only",
  CONTACT_NOTIFICATION_TO: "business@example.test", EMAIL_FROM: "sender@example.test",
};

function fixture(fetchImpl, conf = config, { failUpdate = false, failSave = false } = {}) {
  const saved = [];
  const requests = [];
  const notify = createNotifier({ config: conf, fetchImpl: async (url, options) => {
    requests.push({ url, options });
    return fetchImpl(url, options);
  } });
  const store = {
    async create(fields) {
      if (failSave) throw new Error("test database unavailable");
      const message = { _id: String(saved.length + 1), ...fields };
      saved.push(message);
      return message;
    },
    async updateOne(filter, update) {
      if (failUpdate) throw new Error("test status update unavailable");
      const message = saved.find(item => item._id === filter._id);
      Object.assign(message, update.$set);
    },
  };
  const service = createContactService({ store, notify });
  const app = express();
  app.use(express.json());
  app.use("/api/contact", createContactRouter({ contactService: service }));
  app.use(errorHandler);
  return { app, saved, requests };
}

const base = { firstName: "Ada", lastName: "Test", email: "ada@example.test", message: "Hello" };

test("both enquiry modes save then notify the fixed server destination; only validated reply-to", async () => {
  const f = fixture(async () => ({ ok: true, json: async () => ({ messageId: "fixture-id" }) }));
  for (const message of ["A general message", "Website project details:\nPage count: 3"]) {
    const r = await request(f.app).post("/api/contact").send({
      ...base, message, to: "attacker@example.test", headers: { bcc: "attacker@example.test" },
    });
    assert.equal(r.status, 201);
    assert.equal(r.body.notificationStatus, "accepted");
  }
  assert.equal(f.saved.length, 2);
  assert.equal(f.requests.length, 2);
  for (const item of f.requests) {
    assert.equal(item.url, "https://api.brevo.com/v3/smtp/email");
    const body = JSON.parse(item.options.body);
    assert.deepEqual(body.to, [{ email: config.CONTACT_NOTIFICATION_TO }]);
    assert.deepEqual(body.replyTo, { email: base.email });
    assert.equal(body.sender.email, config.EMAIL_FROM);
    assert.equal(body.subject, "New portfolio enquiry");
    assert.ok(body.textContent.includes(base.email));
    assert.equal(body.htmlContent, undefined);
    assert.equal(body.bcc, undefined);
  }
  assert.ok(f.saved.every(x => x.notificationStatus === "accepted"));
});

test("mail rejection or timeout preserves one saved contact, HTTP201 and explicit status; no retry", async () => {
  for (const failure of [
    { fetch: async () => ({ ok: false, status: 400 }), expected: "failed" },
    { fetch: async () => { throw new Error("timeout"); }, expected: "unknown" },
    { fetch: async () => ({ ok: false, status: 503 }), expected: "unknown" },
  ]) {
    const f = fixture(failure.fetch);
    const r = await request(f.app).post("/api/contact").send(base);
    assert.equal(r.status, 201);
    assert.equal(r.body.notificationStatus, failure.expected);
    assert.equal(f.saved.length, 1);
    assert.equal(f.requests.length, 1);
    assert.equal(f.saved[0].notificationStatus, failure.expected);
  }
});

test("disabled provider preserves submission without sending", async () => {
  const f = fixture(async () => { throw new Error("must not call"); }, {});
  const r = await request(f.app).post("/api/contact").send(base);
  assert.equal(r.status, 201);
  assert.equal(r.body.notificationStatus, "not_configured");
  assert.equal(f.saved.length, 1);
  assert.equal(f.requests.length, 0);
});

test("status persistence failure doesn't resend; DB create failure sends nothing", async () => {
  const f = fixture(async () => ({ ok: true, json: async () => ({ messageId: "accepted" }) }), config, { failUpdate: true });
  const r = await request(f.app).post("/api/contact").send(base);
  assert.equal(r.status, 201);
  assert.equal(f.saved.length, 1);
  assert.equal(f.requests.length, 1);
  const failed = fixture(async () => ({}), config, { failSave: true });
  assert.equal((await request(failed.app).post("/api/contact").send(base)).status, 500);
  assert.equal(failed.requests.length, 0);
});

test("invalid input including header injection or oversized content never saved or notified", async () => {
  const f = fixture(async () => ({}));
  for (const invalid of [
    { email: "a@example.test\r\nBcc: victim@example.test" },
    { email: "invalid" }, { firstName: ["Ada"] },
    { subject: "a".repeat(201) }, { message: "a".repeat(20001) },
    { lastName: "a\nb" }, { message: "" },
  ]) {
    assert.equal((await request(f.app).post("/api/contact").send({ ...base, ...invalid })).status, 400);
  }
  assert.equal(f.saved.length, 0);
  assert.equal(f.requests.length, 0);
});

test("rate limit prevents repeated form abuse even with forged forwarding headers", async () => {
  const f = fixture(async () => ({ ok: true, json: async () => ({ messageId: "accepted" }) }));
  for (let i = 0; i < 5; i++) {
    assert.equal((await request(f.app).post("/api/contact").send(base)).status, 201);
  }
  const r = await request(f.app).post("/api/contact").set("X-Forwarded-For", "203.0.113.11").send(base);
  assert.equal(r.status, 429);
  assert.equal(f.saved.length, 5);
  assert.equal(f.requests.length, 5);
});

test("fresh contacts omit legacy migration ID; migrated contacts retain their IDs", () => {
  const ContactMessage = require("../src/models/contact_message");
  const first = new ContactMessage(base).toObject();
  const second = new ContactMessage({ ...base, message: "Second enquiry" }).toObject();
  assert.equal(Object.hasOwn(first, "legacySupabaseId"), false);
  assert.equal(Object.hasOwn(second, "legacySupabaseId"), false);
  const legacy = new ContactMessage({ ...base, legacySupabaseId: "legacy-fixture-id" }).toObject();
  assert.equal(legacy.legacySupabaseId, "legacy-fixture-id");
});

test("generic repeatable business activities survive storage and notification with original enquiry semantics", async () => {
  const f = fixture(async () => ({ ok: true, json: async () => ({ messageId: "fixture-id" }) }));
  const activities = Array.from({ length: 8 }, (_, i) => `${i + 1}. Activity ${i + 1}: ${"x".repeat(575)}`).join("\n");
  const message = `Website project questionnaire\n\nRegistered business name / trading name: Example Company\n\nBusiness activities and services: ${activities}\n\nPreferred website language(s): English`;
  const r = await request(f.app).post("/api/contact").send({ ...base, subject: "Website project questionnaire", message });
  assert.equal(r.status, 201);
  assert.equal(f.saved.length, 1);
  assert.equal(f.saved[0].message, message);
  assert.equal(f.requests.length, 1);
  const notification = JSON.parse(f.requests[0].options.body);
  assert.ok(notification.textContent.includes(activities));
  assert.deepEqual(notification.to, [{ email: config.CONTACT_NOTIFICATION_TO }]);
});
