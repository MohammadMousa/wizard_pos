class Category {
  final int id;
  final Map<String, dynamic> name;
  final int? parentId;
  final int? imageResourceId;

  /// How many products the rail shows beside the name; null when the server
  /// (or the offline copy) does not say.
  final int? productCount;

  const Category({
    required this.id,
    required this.name,
    this.parentId,
    this.imageResourceId,
    this.productCount,
  });

  factory Category.fromJson(Map<String, dynamic> json) => Category(
        id: json['id'] as int,
        name: (json['name'] as Map<String, dynamic>?) ?? {},
        parentId: json['parentId'] as int?,
        imageResourceId: json['imageResourceId'] as int?,
        productCount: (json['productCount'] as num?)?.toInt(),
      );
}
