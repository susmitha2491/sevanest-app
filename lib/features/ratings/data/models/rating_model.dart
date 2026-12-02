class RatingItemModel {
  const RatingItemModel({
    required this.id,
    required this.score,
    required this.date,
    required this.bookingReference,
    required this.categoryName,
    required this.customerAlias,
    this.remark,
    this.punctualityRating = 5.0,
    this.hygieneRating = 5.0,
    this.qualityRating = 5.0,
  });

  final String id;
  final double score;
  final String date;
  final String bookingReference;
  final String categoryName;
  final String customerAlias;
  final String? remark;
  final double punctualityRating;
  final double hygieneRating;
  final double qualityRating;

  factory RatingItemModel.fromJson(Map<String, dynamic> json) {
    return RatingItemModel(
      id: json['id']?.toString() ?? '',
      score: (json['score'] ?? json['rating'] ?? 5.0).toDouble(),
      date:
          json['date']?.toString() ?? json['createdAt']?.toString() ?? 'Recent',
      bookingReference:
          json['bookingReference']?.toString() ??
          json['bookingId']?.toString() ??
          'BK-REF',
      categoryName: json['categoryName']?.toString() ?? 'Home Care',
      customerAlias:
          json['customerAlias']?.toString() ??
          json['customerName']?.toString() ??
          'Verified Customer',
      remark:
          json['remark']?.toString() ??
          json['review']?.toString() ??
          json['comment']?.toString() ??
          json['feedback']?.toString(),
      punctualityRating:
          (json['punctualityRating'] ?? json['punctuality'] ?? 5.0).toDouble(),
      hygieneRating: (json['hygieneRating'] ?? json['hygiene'] ?? 5.0)
          .toDouble(),
      qualityRating: (json['qualityRating'] ?? json['quality'] ?? 5.0)
          .toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'score': score,
      'date': date,
      'bookingReference': bookingReference,
      'categoryName': categoryName,
      'customerAlias': customerAlias,
      'remark': remark,
      'punctualityRating': punctualityRating,
      'hygieneRating': hygieneRating,
      'qualityRating': qualityRating,
    };
  }
}

class RatingSummaryModel {
  const RatingSummaryModel({
    this.overallScore = 0.0,
    this.totalReviews = 0,
    this.fiveStarCount = 0,
    this.fourStarCount = 0,
    this.threeStarCount = 0,
    this.twoStarCount = 0,
    this.oneStarCount = 0,
    this.punctualityPct = 0,
    this.hygieneScore = 0.0,
    this.reliabilityScore = 0.0,
    this.lastUpdated = '',
  });

  final double overallScore;
  final int totalReviews;
  final int fiveStarCount;
  final int fourStarCount;
  final int threeStarCount;
  final int twoStarCount;
  final int oneStarCount;
  final int punctualityPct;
  final double hygieneScore;
  final double reliabilityScore;
  final String lastUpdated;

  factory RatingSummaryModel.fromJson(Map<String, dynamic> rawJson) {
    final json = (rawJson['data'] is Map<String, dynamic>)
        ? rawJson['data'] as Map<String, dynamic>
        : rawJson;
    final overall =
        json['average'] ?? json['overallScore'] ?? json['averageRating'];
    final total =
        json['count'] ?? json['totalReviews'] ?? json['totalCount'];
    return RatingSummaryModel(
      overallScore: (overall is num)
          ? overall.toDouble()
          : double.tryParse(overall?.toString() ?? '') ?? 0.0,
      totalReviews: (total is num)
          ? total.toInt()
          : int.tryParse(total?.toString() ?? '') ?? 0,
      fiveStarCount: (json['fiveStarCount'] is num)
          ? (json['fiveStarCount'] as num).toInt()
          : int.tryParse(json['fiveStarCount']?.toString() ?? '') ?? 0,
      fourStarCount: (json['fourStarCount'] is num)
          ? (json['fourStarCount'] as num).toInt()
          : int.tryParse(json['fourStarCount']?.toString() ?? '') ?? 0,
      threeStarCount: (json['threeStarCount'] is num)
          ? (json['threeStarCount'] as num).toInt()
          : int.tryParse(json['threeStarCount']?.toString() ?? '') ?? 0,
      twoStarCount: (json['twoStarCount'] is num)
          ? (json['twoStarCount'] as num).toInt()
          : int.tryParse(json['twoStarCount']?.toString() ?? '') ?? 0,
      oneStarCount: (json['oneStarCount'] is num)
          ? (json['oneStarCount'] as num).toInt()
          : int.tryParse(json['oneStarCount']?.toString() ?? '') ?? 0,
      punctualityPct: (json['punctualityPct'] is num)
          ? (json['punctualityPct'] as num).toInt()
          : int.tryParse(json['punctualityPct']?.toString() ?? '') ?? 0,
      hygieneScore: (json['hygieneScore'] is num)
          ? (json['hygieneScore'] as num).toDouble()
          : double.tryParse(json['hygieneScore']?.toString() ?? '') ?? 0.0,
      reliabilityScore: (json['reliabilityScore'] is num)
          ? (json['reliabilityScore'] as num).toDouble()
          : double.tryParse(json['reliabilityScore']?.toString() ?? '') ?? 0.0,
      lastUpdated: json['lastUpdated']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'overallScore': overallScore,
      'totalReviews': totalReviews,
      'fiveStarCount': fiveStarCount,
      'fourStarCount': fourStarCount,
      'threeStarCount': threeStarCount,
      'twoStarCount': twoStarCount,
      'oneStarCount': oneStarCount,
      'punctualityPct': punctualityPct,
      'hygieneScore': hygieneScore,
      'reliabilityScore': reliabilityScore,
      'lastUpdated': lastUpdated,
    };
  }
}
