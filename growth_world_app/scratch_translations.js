const fs = require('fs');
const path = require('path');

const arPath = path.join(__dirname, 'assets', 'translations', 'ar.json');
const enPath = path.join(__dirname, 'assets', 'translations', 'en.json');

const ar = JSON.parse(fs.readFileSync(arPath, 'utf8'));
const en = JSON.parse(fs.readFileSync(enPath, 'utf8'));

if (!ar.validation) ar.validation = {};
if (!en.validation) en.validation = {};

ar.validation.invalidPhone = "رقم هاتف غير صالح";
en.validation.invalidPhone = "Invalid phone number";

fs.writeFileSync(arPath, JSON.stringify(ar, null, 2));
fs.writeFileSync(enPath, JSON.stringify(en, null, 2));
