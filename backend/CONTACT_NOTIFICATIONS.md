# Portfolio contact notifications
Both contact modes use `POST /api/contact`. The database remains the source of truth. After a successful insert, the server can notify the configured company inbox through Brevo's transactional email API. No visitor controls the recipient or sender. The visitor's validated email is used only as Reply-To.

Configure the **portfolio backend service** privately with:
```
EMAIL_PROVIDER=brevo
BREVO_API_KEY=<authorized key, stored privately>
EMAIL_FROM=<verified sender email for the authorized Brevo account>
CONTACT_NOTIFICATION_TO=razak@gafarstechnologies.com
```
Do not copy credentials from another service without authorization. No credential belongs in source control or the web build. Leaving the optional settings unset keeps database-only submission behavior.

The route returns HTTP 201 after saving, with `notificationStatus`:
- `accepted`: Brevo accepted the request; this does not prove inbox delivery.
- `failed`: Brevo rejected the request.
- `unknown`: network/server error or unexpected confirmation, so delivery may have happened.
- `not_configured`: notification disabled or incomplete configuration.

The saved contact records the latest notification outcome and provider message ID (when available). A pending status means that the outcome was not persisted. Do not blindly resubmit or retry an unknown outcome: first consult provider delivery logs and the original saved contact reference. If mail fails or status persistence fails, the user still receives confirmation that the enquiry was saved, rather than a misleading retry prompt.

Rate limits are bounded per process over ten-minute windows (5 per normalized sender email, 30 per direct peer IP, 100 global). Direct peer IP is intentional; untrusted forwarded headers are ignored. This is a small public portfolio baseline, not a distributed anti-abuse service. If traffic grows, introduce a trusted edge limiter without permitting arbitrary forwarded IP headers.

Run in `backend`:
```
npm test
```
Tests use synthetic addresses, an in-memory contact store and mocked HTTP responses. No live email is sent by tests.
