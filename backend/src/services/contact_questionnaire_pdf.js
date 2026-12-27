// Build a private, bounded PDF attachment from a saved questionnaire.
// No template, URL, image or file supplied by the client is ever fetched.
const path = require("node:path");
const PDFDocument = require("pdfkit");
const fontkit = require("fontkit");

const PROJECT_SUBJECT = "Website project questionnaire";
const MAX_BYTES = 1024 * 1024;
const fonts = path.resolve(__dirname, "../../assets/pdf-fonts");
const regular = path.join(fonts, "Roboto-Regular.ttf");
const bold = path.join(fonts, "Roboto-Bold.ttf");
const regularFont = fontkit.openSync(regular);
const groups = [
  ["01  Contact & business", ["Registered business name / trading name", "Public business registration number or details", "Business address", "Business phone", "Email address"]],
  ["02  Services & operations", ["Business activities and services", "Areas served", "Operating hours", "Company description"]],
  ["03  Website & brand", ["Preferred website language(s)", "Existing or preferred domain", "Brand preferences", "Logo, photos and other materials"]],
];
const fieldNames = ["First name", "Last name", ...groups.flatMap(([, fields]) => fields)];
const HEADER_GREEN = "#126044";
const INK = "#152821";
const MUTED = "#556761";

function isProjectQuestionnaire(message) {
  return message.subject === PROJECT_SUBJECT &&
    typeof message.message === "string" &&
    message.message.replace(/\r\n/g, "\n").startsWith(PROJECT_SUBJECT + "\n\n");
}

// Keep multiline services/hours together; never drop unrecognized or repeated
// text. The plain email also contains the exact original saved submission.
function parseQuestionnaire(raw) {
  const text = raw.replace(/\r\n?/g, "\n").slice(PROJECT_SUBJECT.length).trimStart();
  const fields = new Map();
  const additional = [];
  for (const block of text.split(/\n\n+/)) {
    const label = fieldNames.find(name => block.startsWith(name + ":"));
    if (label && !fields.has(label)) fields.set(label, block.slice(label.length + 1).trim() || "Not provided");
    else if (block.trim()) additional.push(block);
  }
  return { fields, additional };
}

// Roboto covers Latin (including Nigerian accented letters and Naira), Cyrillic
// and Greek. Rare unsupported glyphs are represented explicitly (not silently
// dropped), and the original Unicode remains in the accompanying text email.
function printable(value) {
  return Array.from(String(value ?? "Not provided").replace(/\r\n?/g, "\n"))
    .map(c => c === "\n" || c === "\t" ? (c === "\t" ? "    " : c)
      : regularFont.hasGlyphForCodePoint(c.codePointAt(0)) ? c
      : "[U+" + c.codePointAt(0).toString(16).toUpperCase().padStart(4, "0") + "]").join("");
}
function safeReference(id) {
  return String(id || "saved").replace(/[^A-Za-z0-9_-]/g, "_").slice(0, 64) || "saved";
}
function formatDate(value) {
  const d = new Date(value);
  return Number.isFinite(d.getTime()) ? d.toISOString().slice(0, 10) + "  " + d.toISOString().slice(11, 16) + " UTC" : "Recorded submission";
}
function generateQuestionnairePdf(message) {
  if (!isProjectQuestionnaire(message) || message.message.length > 20000) {
    return Promise.reject(new Error("Invalid saved questionnaire"));
  }
  return new Promise((resolve, reject) => {
    const doc = new PDFDocument({ size: "A4", margins: { top: 66, bottom: 57, left: 47, right: 47 }, autoFirstPage: false, bufferPages: true, info: { Title: "Website project questionnaire", Author: "Gafar Technologies", Subject: "Private client project submission" } });
    const chunks = [];
    let bytes = 0;
    doc.on("data", chunk => {
      bytes += chunk.length;
      if (bytes <= MAX_BYTES) chunks.push(chunk);
      else doc.destroy(new Error("Questionnaire PDF exceeds attachment limit"));
    });
    doc.once("error", reject);
    doc.once("end", () => resolve({ content: Buffer.concat(chunks), name: "website-questionnaire-" + safeReference(message.id) + ".pdf" }));
    doc.registerFont("Body", regular);
    doc.registerFont("Heading", bold);
    const width = 501;
    const x = 47;
    doc.on("pageAdded", () => {
      doc.save().rect(0, 0, doc.page.width, 6).fill(HEADER_GREEN).restore();
      doc.font("Heading").fontSize(10).fillColor(HEADER_GREEN).text("GAFAR TECHNOLOGIES", x, 26, { lineBreak: false });
      doc.font("Body").fontSize(9).fillColor(MUTED).text("CLIENT INTAKE  /  PRIVATE", x, 26, { width, align: "right", lineBreak: false });
      doc.moveTo(x, 46).lineTo(x + width, 46).lineWidth(0.5).strokeColor("#D9E5DE").stroke();
      doc.x = x; doc.y = 66;
    });
    doc.addPage();
    doc.font("Heading").fontSize(25).fillColor(INK).text("Website project questionnaire", x, undefined, { width });
    doc.moveDown(0.2).font("Body").fontSize(10).fillColor(MUTED).text("Client-supplied details  •  Review before preparing a proposal", { width });
    doc.moveDown(0.75);
    doc.font("Heading").fontSize(10).fillColor(HEADER_GREEN).text("SUBMISSION REFERENCE  " + printable(safeReference(message.id)), { width });
    doc.font("Body").fontSize(9).fillColor(MUTED).text("Received: " + formatDate(message.createdAt ?? Date.now()), { width });
    doc.moveDown(0.8);
    const { fields, additional } = parseQuestionnaire(message.message);
    function ensureRoom(points) {
      if (doc.y + points > doc.page.height - doc.page.margins.bottom) doc.addPage();
    }
    function section(title) {
      ensureRoom(64);
      const y = doc.y;
      doc.rect(x, y, width, 24).fill("#E9F4ED");
      doc.font("Heading").fontSize(11).fillColor(HEADER_GREEN).text(title, x + 9, y + 6, { width: width - 18, lineBreak: false });
      doc.x = x;
      doc.y = y + 32;
    }
    function row(label, value) {
      const content = printable(value);
      const labelWidth = 185;
      const valueWidth = width - labelWidth - 14;
      doc.font("Heading").fontSize(10);
      const labelHeight = doc.heightOfString(label, { width: labelWidth });
      doc.font("Body").fontSize(10.5);
      const valueHeight = doc.heightOfString(content, { width: valueWidth, lineGap: 2 });
      // Keep compact short fields side by side. Large descriptions stay in
      // normal document flow, allowing PDFKit to paginate without clipping.
      if (valueHeight <= 45 && labelHeight <= 45) {
        const height = Math.max(labelHeight, valueHeight);
        ensureRoom(height + 12);
        const y = doc.y;
        doc.font("Heading").fontSize(10).fillColor(INK).text(label, x, y, { width: labelWidth });
        doc.font("Body").fontSize(10.5).fillColor(INK).text(content, x + labelWidth + 14, y, { width: valueWidth, lineGap: 2 });
        doc.x = x; doc.y = y + height + 5;
      } else {
        ensureRoom(36);
        doc.font("Heading").fontSize(10).fillColor(INK).text(label, x, undefined, { width });
        doc.moveDown(0.15).font("Body").fontSize(10.5).fillColor(INK).text(content, x, undefined, { width, lineGap: 2 });
        doc.moveDown(0.2);
      }
      doc.moveTo(x, doc.y).lineTo(x + width, doc.y).lineWidth(0.3).strokeColor("#DFE8E1").stroke();
      doc.y += 7;
    }
    for (const [title, labels] of groups) {
      section(title);
      if (title.startsWith("01")) {
        row("Contact name", [message.firstName, message.lastName].filter(Boolean).join(" "));
        row("Contact email (reply-to)", message.email);
      }
      for (const label of labels) row(label, fields.get(label) || "Not provided");
      doc.moveDown(0.45);
    }
    // Preserve mismatched form-provided names for review, rather than letting
    // them replace the normalized, server-validated contact identity.
    const suppliedName = [fields.get("First name"), fields.get("Last name")].filter(Boolean).join(" ");
    const actualName = [message.firstName, message.lastName].filter(Boolean).join(" ");
    if (suppliedName && suppliedName !== actualName) additional.unshift("Name supplied within questionnaire: " + suppliedName);
    if (additional.length) {
      section("04  Additional submitted details");
      row("Additional information", additional.join("\n\n"));
    }
    const range = doc.bufferedPageRange();
    for (let i = range.start; i < range.start + range.count; i++) {
      doc.switchToPage(i);
      const footerY = doc.page.height - 37;
      doc.moveTo(x, footerY - 7).lineTo(x + width, footerY - 7).lineWidth(0.5).strokeColor("#D9E5DE").stroke();
      // Footer is outside content margins; temporarily allow that fixed region
      // so PDFKit cannot create an extra page while drawing page numbers.
      const bottom = doc.page.margins.bottom;
      doc.page.margins.bottom = 0;
      doc.font("Body").fontSize(8).fillColor(MUTED).text("Gafar Technologies  •  Confidential client submission", x, footerY, { lineBreak: false });
      doc.text("Page " + (i + 1) + " of " + range.count, x, footerY, { width, align: "right", lineBreak: false });
      doc.page.margins.bottom = bottom;
    }
    doc.end();
  });
}
module.exports = { isProjectQuestionnaire, generateQuestionnairePdf, parseQuestionnaire };
