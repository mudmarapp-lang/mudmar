const fs = require('fs');
const path = require('path');

const filePath = path.join(__dirname, '..', 'lib', 'features', 'listings', 'presentation', 'screens', 'listing_detail_screen.dart');
const content = fs.readFileSync(filePath, 'utf8');

// Find the start of the _GuestReviewsSection class
const classStart = content.indexOf('class _GuestReviewsSection extends ConsumerWidget {');
if (classStart === -1) {
  console.log('Class not found!');
  process.exit(1);
}

// Extract everything from classStart to the closing brace on line 1025.
// In the current file, line 1025 is "}\r\n" or "}\n" right before "  Widget _buildFooterInfo() {"
const buildFooterInfoStart = content.indexOf('  Widget _buildFooterInfo() {');
if (buildFooterInfoStart === -1) {
  console.log('buildFooterInfo not found!');
  process.exit(1);
}

// Find the precise end of the class which is right before _buildFooterInfo()
const classContent = content.substring(classStart, buildFooterInfoStart);

// Remove classContent from the original position
const newContent = content.substring(0, classStart) + content.substring(buildFooterInfoStart) + '\n\n' + classContent;

fs.writeFileSync(filePath, newContent);
console.log('Successfully moved _GuestReviewsSection outside _ListingDetailContent');
