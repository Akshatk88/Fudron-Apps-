import 'package:flutter_test/flutter_test.dart';
import 'package:food_user_application/src/data/models/restaurant_review_model.dart';
import 'package:food_user_application/src/presentation/restaurant/widgets/restaurant_reviews_sheet.dart';

void main() {
  test('parses GET /restaurants/:id/reviews payload', () {
    final page = RestaurantReviewsPage.fromJson({
      'restaurant': {
        '_id': '66f1',
        'restaurantName': 'Downtown Cafe',
        'rating': 4.6,
        'totalRatings': 7,
      },
      'breakdown': {'5': 5, '4': 1, '3': 0, '2': 1, '1': 0},
      'reviews': [
        {
          '_id': 'a',
          'userName': 'Rahul S.',
          'rating': 5,
          'comment': 'Pizza was hot and tasty',
          'ratedAt': '2026-12-06T10:15:00.000Z',
        },
        {'_id': 'b', 'userName': '', 'rating': 2, 'comment': '  '},
      ],
      'pagination': {'page': 1, 'limit': 20, 'total': 7, 'totalPages': 1},
    });
    expect(page.restaurantName, 'Downtown Cafe');
    expect(page.rating, 4.6);
    expect(page.breakdown[5], 5);
    expect(page.breakdown[2], 1);
    expect(page.total, 7);
    expect(page.hasMore, isFalse);
    expect(page.reviews.first.ratedAt, DateTime.utc(2026, 12, 6, 10, 15));
    expect(page.reviews.last.userName, 'Fudron user');
    expect(page.reviews.last.comment, isEmpty);
  });

  test('empty live response (no reviews yet)', () {
    final page = RestaurantReviewsPage.fromJson({
      'restaurant': {'rating': 0, 'totalRatings': 0},
      'breakdown': {'1': 0, '2': 0, '3': 0, '4': 0, '5': 0},
      'reviews': [],
      'pagination': {'page': 1, 'limit': 20, 'total': 0, 'totalPages': 0},
    });
    expect(page.reviews, isEmpty);
    expect(page.hasMore, isFalse);
  });

  test('chip colour: green >= 4, amber >= 3, red below', () {
    expect(reviewRatingColor(4.0), reviewRatingColor(5));
    expect(reviewRatingColor(3.0), isNot(reviewRatingColor(4)));
    expect(reviewRatingColor(2.9), isNot(reviewRatingColor(3)));
  });
}
