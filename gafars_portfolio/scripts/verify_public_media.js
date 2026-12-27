const fs = require("node:fs");
const crypto = require("node:crypto");
const path = require("node:path");
const file = path.resolve(__dirname, "../web/media/Razak_Gafar_Founder_Technology_CV.pdf");
const expected = "91efaadd6f5747a36bc120b3c80755e9532ac5463be1ef49628cb4544ff17550";
if (!fs.existsSync(file) || crypto.createHash("sha256").update(fs.readFileSync(file)).digest("hex") !== expected) {
  console.error("Owner-approved founder CV missing or changed. Restore the exact public media asset before publishing.");
  process.exitCode = 1;
} else {
  console.log("Approved public founder CV verified.");
}
