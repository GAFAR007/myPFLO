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

A submission with the exact subject and heading `Website project questionnaire` also receives one private, server-generated PDF attachment. The PDF is built from the saved normalized contact record (including its reference and received date), grouped into contact/business, services/operations and website/brand details. The original submitted text remains in the plain email as well. The PDF is never published, uploaded to a public URL or constructed from a visitor-supplied file; it is generated in memory, limited to 1 MiB and sent as Brevo's base64 attachment. If rendering fails, the saved contact remains available, email status is `failed`, and the service does not automatically resend. Ordinary general enquiries retain the existing no-attachment email.

The pinned PDFKit and fontkit packages and bundled licensed Roboto fonts are installed by the normal `npm ci` build. Common Latin, Greek and Cyrillic glyphs are embedded; any unsupported character is represented by its Unicode code point in the PDF while the exact original text stays in the email. Tests can also decode the actual PDF with Poppler's `pdftotext` when installed locally.

Rate limits are bounded per process over ten-minute windows (5 per normalized sender email, 30 per direct peer IP, 100 global). Direct peer IP is intentional; untrusted forwarded headers are ignored. This is a small public portfolio baseline, not a distributed anti-abuse service. If traffic grows, introduce a trusted edge limiter without permitting arbitrary forwarded IP headers.

Run in `backend`:
```
npm test
```
Tests use synthetic addresses, an in-memory contact store and mocked HTTP responses. No live email is sent by tests.
