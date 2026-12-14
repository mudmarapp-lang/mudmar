import 'package:Mudmar_app/features/listings/domain/entities/listing_entity.dart';

enum CompareHighlightKey {
  cheapest,
  mostBranches,
  highestRating,
  nearest,
  bestOffer,
}

double? getMonthlyPrice(ListingEntity venue) {
  try {
    final pkg = venue.packages.firstWhere(
      (p) => p.duration == 'month' && p.isActive,
    );
    return pkg.price;
  } catch (_) {
    return null;
  }
}

Map<String, Set<CompareHighlightKey>> computeCompareHighlights(
  List<ListingEntity> venues,
) {
  final highlights = <String, Set<CompareHighlightKey>>{};
  if (venues.isEmpty) return highlights;

  for (final v in venues) {
    highlights[v.id] = {};
  }

  // Cheapest (lowest monthly price > 0)
  ListingEntity? cheapest;
  double? lowestPrice;
  for (final v in venues) {
    final monthlyPrice = getMonthlyPrice(v);
    if (monthlyPrice != null && monthlyPrice > 0) {
      if (cheapest == null || monthlyPrice < lowestPrice!) {
        cheapest = v;
        lowestPrice = monthlyPrice;
      }
    }
  }
  if (cheapest != null) {
    highlights[cheapest.id]!.add(CompareHighlightKey.cheapest);
  }

  // Most Branches
  ListingEntity? mostBranches;
  for (final v in venues) {
    if (v.totalBranchCount > 1) {
      if (mostBranches == null ||
          v.totalBranchCount > mostBranches.totalBranchCount) {
        mostBranches = v;
      }
    }
  }
  if (mostBranches != null && mostBranches.totalBranchCount > 1) {
    highlights[mostBranches.id]!.add(CompareHighlightKey.mostBranches);
  }

  // Highest Rating
  ListingEntity? highestRating;
  for (final v in venues) {
    if (v.averageRating > 0) {
      if (highestRating == null ||
          v.averageRating > highestRating.averageRating) {
        highestRating = v;
      }
    }
  }
  if (highestRating != null && highestRating.averageRating >= 4.0) {
    highlights[highestRating.id]!.add(CompareHighlightKey.highestRating);
  }

  // Nearest (we don't have distance in ListingEntity yet, skipping for now)
  // Best Offer (we don't have best offer string in ListingEntity yet, skipping)

  return highlights;
}

String pickBestChoiceId(List<ListingEntity> venues) {
  if (venues.isEmpty) return '';
  final highlights = computeCompareHighlights(venues);
  String bestId = venues.first.id;
  int maxScore = -1;

  for (final v in venues) {
    int score = 0;
    final flags = highlights[v.id] ?? {};
    if (flags.contains(CompareHighlightKey.cheapest)) score += 2;
    if (flags.contains(CompareHighlightKey.highestRating)) score += 2;
    if (flags.contains(CompareHighlightKey.mostBranches)) score += 1;
    if (flags.contains(CompareHighlightKey.nearest)) score += 1;
    if (flags.contains(CompareHighlightKey.bestOffer)) score += 1;

    // tie breaker: averageRating
    if (score > maxScore) {
      maxScore = score;
      bestId = v.id;
    } else if (score == maxScore) {
      final currentBest = venues.firstWhere((x) => x.id == bestId);
      if (v.averageRating > currentBest.averageRating) {
        bestId = v.id;
      }
    }
  }
  return bestId;
}

List<CompareHighlightKey> bestChoiceReasons(
  String id,
  Map<String, Set<CompareHighlightKey>> highlights,
) {
  final keys = highlights[id]?.toList() ?? [];
  keys.sort((a, b) => a.index.compareTo(b.index));
  return keys;
}
