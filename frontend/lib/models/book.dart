class Book {
  Book({
    required this.id,
    required this.title,
    required this.year,
    required this.available,
  });

  final int id;
  final String title;
  final int year;
  final bool available;

  factory Book.fromJson(Map<String, dynamic> json) {
    return Book(
      id: json['id'],
      title: json['title'],
      year: json['year'],
      available: json['available'],
    );
  }
}
