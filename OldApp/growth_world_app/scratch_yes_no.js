const fs = require('fs');
const path = require('path');

const enPath = path.join(process.cwd(), 'assets', 'translations', 'en.json');
const arPath = path.join(process.cwd(), 'assets', 'translations', 'ar.json');

const enJson = JSON.parse(fs.readFileSync(enPath, 'utf8'));
const arJson = JSON.parse(fs.readFileSync(arPath, 'utf8'));

if (!enJson.common) enJson.common = {};
if (!arJson.common) arJson.common = {};

enJson.common.yes = 'Yes';
enJson.common.no = 'No';

arJson.common.yes = 'نعم';
arJson.common.no = 'لا';

fs.writeFileSync(enPath, JSON.stringify(enJson, null, 2), 'utf8');
fs.writeFileSync(arPath, JSON.stringify(arJson, null, 2), 'utf8');
console.log('Added common.yes and common.no successfully.');
