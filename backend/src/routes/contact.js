const express = require("express");
const { normalizeContact } = require("../services/contact_service");

// Bound public form abuse without trusting visitor-supplied forwarding headers.
// In shared-proxy deployments the IP quota also protects the joint gateway.
function createContactRouter({ contactService, now = Date.now }) {
  const router = express.Router();
  const buckets = new Map();
  const windowMs = 10 * 60 * 1000;
  let windowStarted = now();

  function allow(ip, email) {
    if (now() - windowStarted >= windowMs) {
      buckets.clear();
      windowStarted = now();
    }
    const keys = [["global", 100], ["ip:" + ip, 30], ["email:" + email, 5]];
    if (keys.some(([key, maximum]) => (buckets.get(key) || 0) >= maximum)) return false;
    for (const [key] of keys) buckets.set(key, (buckets.get(key) || 0) + 1);
    return true;
  }

  router.post("/", async (req, res, next) => {
    try {
      const fields = normalizeContact(req.body);
      if (!allow(req.ip, fields.email)) {
        res.set("Retry-After", "600");
        return res.status(429).json({ error: "Too many enquiries. Please try again later." });
      }
      const message = await contactService.createContactMessage(fields);
      res.status(201).json({ message, notificationStatus: message.notificationStatus || "unknown" });
    } catch (error) {
      next(error);
    }
  });

  return router;
}

module.exports = { createContactRouter };
