# Owner-approved website media

The founder CV is served at the canonical portfolio URL from an owner-approved public-safe PDF. The binary is deliberately excluded from public source history. Keep or restore the exact approved file here before a normal site build:

`Razak_Gafar_Founder_Technology_CV.pdf`

Expected SHA-256: `91efaadd6f5747a36bc120b3c80755e9532ac5463be1ef49628cb4544ff17550`.

Run `node scripts/verify_public_media.js` from the Flutter project before building. The Netlify build command also fails closed if the approved asset is missing or changed, preventing a later deployment from silently breaking the CV link. A fresh checkout needs the approved asset restored from its owner-managed master before deployment. Do not publish a different CV without approval and updating the expected digest.
