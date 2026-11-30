import '../../../core/models/json_readers.dart';
import '../../../core/models/money.dart';
import '../../../core/text/html_plain_text.dart';

/// The 3-day or 7-day Gut Reset the visitor can book.
class GutResetOffer {
  const GutResetOffer({
    required this.type,
    required this.days,
    required this.title,
    required this.subTitle,
    this.headline = '',
    this.description = '',
    this.shortDesc = '',
    this.shortNote = '',
    this.courseDesc = '',
    this.aboutTitle = '',
    this.aboutText = '',
    required this.imageUrl,
    required this.scheduleText,
    required this.price,
    required this.bookingUrl,
    required this.canBook,
  });

  /// '3DAY' or '7DAY'.
  final String type;
  final int days;
  final String title;
  final String subTitle;

  /// One line under the title (admin: "App headline").
  final String headline;

  /// Two-line text under the headline (admin: "App description").
  final String description;

  /// Extra text shown below the schedule on the program page. Each is empty
  /// when the admin has not filled it in, and an empty one is not shown.
  final String shortDesc;
  final String shortNote;
  final String courseDesc;
  final String aboutTitle;
  final String aboutText;
  final String? imageUrl;
  final String scheduleText;
  final Money price;
  final String bookingUrl;
  final bool canBook;

  /// Text for list cards: the app description, or the schedule line.
  String get cardText => description.isNotEmpty ? description : scheduleText;

  factory GutResetOffer.fromJson(Map<String, dynamic> json) => GutResetOffer(
        type: jsonString(json['type']),
        days: jsonInt(json['days']),
        title: htmlToSingleLine(jsonString(json['title'])),
        subTitle: htmlToSingleLine(jsonString(json['sub_title'])),
        headline: htmlToSingleLine(jsonString(json['headline'])),
        description: htmlToSingleLine(jsonString(json['description'])),
        shortDesc: jsonString(json['short_desc']).trim(),
        shortNote: jsonString(json['short_note']).trim(),
        courseDesc: jsonString(json['course_desc']).trim(),
        aboutTitle: htmlToSingleLine(jsonString(json['about_title'])),
        aboutText: jsonString(json['about_text']).trim(),
        imageUrl: jsonNullableString(json['image_url']),
        scheduleText: htmlToSingleLine(jsonString(json['schedule_text'])),
        price: Money.fromJson(json['price']),
        bookingUrl: jsonString(json['booking_url']),
        canBook: json['can_book'] != false,
      );
}
