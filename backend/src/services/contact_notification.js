// Brevo is optional; a saved enquiry never depends on email availability.
const { isProjectQuestionnaire, generateQuestionnairePdf } = require("./contact_questionnaire_pdf");
const EMAIL = /^[A-Z0-9.!#$%&'*+/=?^_`{|}~-]+@[A-Z0-9](?:[A-Z0-9-]*[A-Z0-9])?(?:\.[A-Z0-9](?:[A-Z0-9-]*[A-Z0-9])?)+$/i;
function isEmail(value) {
  return typeof value === "string" && value.length <= 254 && EMAIL.test(value);
}
function createNotifier({ config = process.env, fetchImpl = globalThis.fetch } = {}) {
  return async function notify(message) {
    const to = config.CONTACT_NOTIFICATION_TO;
    const from = config.EMAIL_FROM;
    const key = config.BREVO_API_KEY;
    if (config.EMAIL_PROVIDER !== "brevo" || !isEmail(to) ||
        !isEmail(from) || !key) return { status: "not_configured" };

    let attachment;
    const project = isProjectQuestionnaire(message);
    // Generate only the saved project submission. If local rendering fails,
    // preserve the standard saved/failed status without sending a partial email.
    if (project) {
      try {
        const pdf = await generateQuestionnairePdf(message);
        attachment = [{ name: pdf.name, content: pdf.content.toString("base64") }];
      } catch {
        return { status: "failed" };
      }
    }
    try {
      const response = await fetchImpl("https://api.brevo.com/v3/smtp/email", {
        method: "POST",
        redirect: "error",
        signal: AbortSignal.timeout(5000),
        headers: { "api-key": key, "Content-Type": "application/json", accept: "application/json" },
        body: JSON.stringify({
          sender: { email: from, name: "Gafar Technologies Portfolio" },
          to: [{ email: to }],
          replyTo: { email: message.email },
          subject: project ? "New website project questionnaire" : "New portfolio enquiry",
          ...(attachment ? { attachment } : {}),
          textContent: [
            "Contact reference: " + message.id,
            "Name: " + [message.firstName, message.lastName].filter(Boolean).join(" "),
            "Email: " + message.email,
            "Subject: " + (message.subject || "General enquiry"),
            "",
            message.message,
          ].join("\n"),
        }),
      });
      if (!response.ok) return { status: response.status >= 500 ? "unknown" : "failed" };
      const result = await response.json();
      return typeof result.messageId === "string" && result.messageId.length <= 512
        ? { status: "accepted", providerId: result.messageId }
        : { status: "unknown" };
    } catch {
      // The provider might have accepted before a timeout. Never retry blindly.
      return { status: "unknown" };
    }
  };
}
module.exports = { createNotifier, isEmail };
