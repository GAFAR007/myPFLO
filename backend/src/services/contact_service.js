const ContactMessage = require("../models/contact_message");
const { serializeDocument } = require("../utils/serialize_document");
const { createNotifier, isEmail } = require("./contact_notification");

function badRequest(message) {
  const error = new Error(message);
  error.statusCode = 400;
  throw error;
}
function field(payload, key, length, required = false, multiline = false) {
  if (payload[key] == null && !required) return null;
  if (typeof payload[key] !== "string") badRequest("Invalid " + key + ".");
  const value = payload[key].trim();
  if (value.length > length || (required && !value) ||
      (!multiline && /[\r\n\x00-\x1f\x7f]/.test(value)) ||
      (multiline && /[\x00-\x08\x0b\x0c\x0e-\x1f\x7f]/.test(value))) {
    badRequest("Invalid " + key + ".");
  }
  return value || null;
}
function normalizeContact(payload) {
  if (!payload || typeof payload !== "object" || Array.isArray(payload)) badRequest("Invalid enquiry.");
  // Validate untrimmed email too: no embedded or trailing newline/header input.
  if (!isEmail(payload.email)) badRequest("Enter a valid email address.");
  return {
    firstName: field(payload, "firstName", 100, true),
    lastName: field(payload, "lastName", 100),
    email: payload.email.toLowerCase(),
    subject: field(payload, "subject", 200),
    message: field(payload, "message", 20000, true, true),
  };
}
function createContactService({ store = ContactMessage, notify = createNotifier() } = {}) {
  return {
    async createContactMessage(payload) {
      const fields = normalizeContact(payload);
      const document = await store.create({ ...fields, notificationStatus: "pending" });
      const saved = serializeDocument(document);
      let result;
      try {
        result = await notify(saved);
      } catch {
        result = { status: "unknown" };
      }
      try {
        await store.updateOne({ _id: document._id }, { $set: {
          notificationStatus: result.status,
          notificationProviderId: result.providerId || null,
          notificationAttemptedAt: new Date(),
        } });
      } catch {
        // The enquiry was already stored. Do not encourage duplicate submissions.
        console.warn("Could not update contact notification status.");
      }
      if (result.status !== "accepted") {
        console.warn("Contact enquiry saved; email notification status:", result.status);
      }
      return { ...saved, notificationStatus: result.status };
    },
  };
}
module.exports = { ...createContactService(), createContactService, normalizeContact };
