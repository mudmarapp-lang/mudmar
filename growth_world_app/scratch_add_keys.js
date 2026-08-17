const fs = require('fs');
const path = require('path');

function walkDir(dir, callback) {
  fs.readdirSync(dir).forEach(f => {
    let dirPath = path.join(dir, f);
    let isDirectory = fs.statSync(dirPath).isDirectory();
    isDirectory ? walkDir(dirPath, callback) : callback(path.join(dir, f));
  });
}

const libDir = path.join(process.cwd(), 'lib');
const enPath = path.join(process.cwd(), 'assets', 'translations', 'en.json');
const arPath = path.join(process.cwd(), 'assets', 'translations', 'ar.json');

const keys = new Set();
walkDir(libDir, (f) => {
  if (f.endsWith('.dart')) {
    const fileContent = fs.readFileSync(f, 'utf8');
    const regex = /tr\(['"](owner\.[a-zA-Z0-9_]+)['"]\)/g;
    let match;
    while ((match = regex.exec(fileContent)) !== null) {
      keys.add(match[1].replace('owner.', ''));
    }
  }
});

const enJson = JSON.parse(fs.readFileSync(enPath, 'utf8'));
const arJson = JSON.parse(fs.readFileSync(arPath, 'utf8'));

if (!enJson.owner) enJson.owner = {};
if (!arJson.owner) arJson.owner = {};

// Add some defaults from user's logs
const defaultValues = {
  dashboard: 'Dashboard',
  listings: 'Listings',
  add: 'Add',
  switchToOwner: 'Switch to Owner Mode',
  switchToOwnerDesc: 'Manage your listings and view analytics',
  switchToMember: 'Switch to Member Mode',
  switchToMemberDesc: 'Browse and book spaces',
};

keys.forEach(k => {
  if (!enJson.owner[k]) {
    // Basic auto-formatting camel case to Title Case
    const formatted = defaultValues[k] || k.replace(/([A-Z])/g, ' $1').replace(/^./, str => str.toUpperCase());
    enJson.owner[k] = formatted;
  }
  if (!arJson.owner[k]) {
    arJson.owner[k] = enJson.owner[k] + ' (AR)';
  }
});

fs.writeFileSync(enPath, JSON.stringify(enJson, null, 2), 'utf8');
fs.writeFileSync(arPath, JSON.stringify(arJson, null, 2), 'utf8');
console.log('Added keys:', Array.from(keys));
