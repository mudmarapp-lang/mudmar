const fs = require('fs');
const path = require('path');

function updateFile(filePath, replacer) {
  const fullPath = path.join(__dirname, '../lib/features', filePath);
  if (!fs.existsSync(fullPath)) return;
  const content = fs.readFileSync(fullPath, 'utf8');
  const updated = replacer(content);
  if (content !== updated) {
    fs.writeFileSync(fullPath, updated, 'utf8');
    console.log('Updated ' + filePath);
  }
}

// 1. ListingCard
updateFile('listings/presentation/widgets/listing_card.dart', c => {
  return c.replace(`              decoration: BoxDecoration(
                color: AppColors.pageBg, // Placeholder color
                image: listing.mainImageUrl != null
                    ? DecorationImage(
                        image: NetworkImage(listing.mainImageUrl!),
                        fit: BoxFit.cover,
                      )
                    : null,
              ),
              child: Stack(
                children: [
                  if (listing.mainImageUrl == null)
                    const Center(
                      child: Icon(
                        Icons.business,
                        color: AppColors.textMuted,
                        size: 40,
                      ),
                    ),`,
`              decoration: const BoxDecoration(
                color: AppColors.pageBg, // Placeholder color
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (listing.mainImageUrl != null)
                    Image.network(
                      listing.mainImageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => const Center(
                        child: Icon(Icons.broken_image, color: AppColors.textMuted, size: 40),
                      ),
                    )
                  else
                    const Center(
                      child: Icon(
                        Icons.business,
                        color: AppColors.textMuted,
                        size: 40,
                      ),
                    ),`);
});

// 2. ListingDetailScreen
updateFile('listings/presentation/screens/listing_detail_screen.dart', c => {
  let res = c.replace(`                image: DecorationImage(
                  image: NetworkImage(listing.mainImageUrl!),
                  fit: BoxFit.cover,
                ),`, 
`                // Removed DecorationImage to use Image.network below`);
  
  res = res.replace(`              child: listing.mainImageUrl == null
                  ? const Center(`,
`              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (listing.mainImageUrl != null)
                    Image.network(
                      listing.mainImageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => const Center(
                        child: Icon(Icons.broken_image, color: AppColors.textMuted, size: 60),
                      ),
                    )
                  else
                    const Center(`);
  
  // Close the Stack
  res = res.replace(`                      ),
                    )
                  : null,
            ),`,
`                      ),
                    ),
                ],
              ),
            ),`);

  res = res.replace(`Image.network(listing.logoUrl!, fit: BoxFit.cover)`, 
`Image.network(listing.logoUrl!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Center(child: Icon(Icons.broken_image, color: AppColors.textMuted)))`);
  
  res = res.replace(/Image\.network\(\s*image\.url,\s*fit:\s*BoxFit\.cover,\s*\)/g, 
`Image.network(
                            image.url,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => const Center(
                              child: Icon(Icons.broken_image, color: AppColors.textMuted),
                            ),
                          )`);
  
  res = res.replace(/Image\.network\(\s*listing\.images\[index\]\.url,\s*fit:\s*BoxFit\.cover,\s*\)/g, 
`Image.network(
              listing.images[index].url,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => const Center(
                child: Icon(Icons.broken_image, color: AppColors.textMuted),
              ),
            )`);
            
  return res;
});

// 3. HomeScreen
updateFile('home/presentation/screens/home_screen.dart', c => {
  return c.replace(`              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                image: DecorationImage(
                  image: NetworkImage(image!),
                  fit: BoxFit.cover,
                ),
              ),`, 
`              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: AppColors.pageBg,
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.network(
                image!,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => const Center(
                  child: Icon(Icons.broken_image, color: AppColors.textMuted, size: 40),
                ),
              ),`);
});

// 4. CompareScreen
updateFile('compare/presentation/screens/compare_screen.dart', c => {
  return c.replace(`                            CircleAvatar(
                              radius: 30,
                              backgroundImage: NetworkImage(
                                item.mainImageUrl!,
                              ),
                            )`, 
`                            ClipOval(
                              child: Image.network(
                                item.mainImageUrl!,
                                width: 60,
                                height: 60,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) => Container(
                                  width: 60,
                                  height: 60,
                                  color: AppColors.cardBorder,
                                  child: const Icon(Icons.broken_image, color: AppColors.textMuted),
                                ),
                              ),
                            )`);
});

// 5. ReviewCard
updateFile('reviews/presentation/widgets/review_card.dart', c => {
  return c.replace(`                  CircleAvatar(
                    radius: 20,
                    backgroundColor: AppColors.cardBorder,
                    backgroundImage: review.user.avatar != null
                        ? NetworkImage(review.user.avatar!)
                        : null,
                    child: review.user.avatar == null
                        ? Text(
                            review.user.name[0].toUpperCase(),
                            style: AppTypography.textSm.copyWith(
                              fontWeight: AppTypography.fontBold,
                              color: AppColors.textMuted,
                            ),
                          )
                        : null,
                  ),`, 
`                  ClipOval(
                    child: Container(
                      width: 40,
                      height: 40,
                      color: AppColors.cardBorder,
                      child: review.user.avatar != null
                          ? Image.network(
                              review.user.avatar!,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) => Center(
                                child: Text(
                                  review.user.name[0].toUpperCase(),
                                  style: AppTypography.textSm.copyWith(
                                    fontWeight: AppTypography.fontBold,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ),
                            )
                          : Center(
                              child: Text(
                                review.user.name[0].toUpperCase(),
                                style: AppTypography.textSm.copyWith(
                                  fontWeight: AppTypography.fontBold,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ),
                    ),
                  ),`);
});
