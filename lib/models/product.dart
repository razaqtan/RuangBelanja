enum ProductSortOption {
  defaultOrder('Bawaan'),
  priceLowToHigh('Harga termurah'),
  priceHighToLow('Harga termahal'),
  highestRating('Rating tertinggi'),
  biggestDiscount('Diskon terbesar');

  const ProductSortOption(this.label);
  final String label;
}

List<Product> sortProducts(
  List<Product> products,
  ProductSortOption sortOption,
) {
  final sorted = List<Product>.from(products);
  switch (sortOption) {
    case ProductSortOption.defaultOrder:
      return sorted;
    case ProductSortOption.priceLowToHigh:
      sorted.sort((a, b) => a.discountedPrice.compareTo(b.discountedPrice));
      return sorted;
    case ProductSortOption.priceHighToLow:
      sorted.sort((a, b) => b.discountedPrice.compareTo(a.discountedPrice));
      return sorted;
    case ProductSortOption.highestRating:
      sorted.sort((a, b) => b.rating.compareTo(a.rating));
      return sorted;
    case ProductSortOption.biggestDiscount:
      sorted.sort(
        (a, b) => b.discountPercentage.compareTo(a.discountPercentage),
      );
      return sorted;
  }
}

class ProductReview {
  const ProductReview({
    required this.rating,
    required this.comment,
    required this.date,
    required this.reviewerName,
    this.reviewerEmail = '',
  });

  final double rating;
  final String comment;
  final String date;
  final String reviewerName;
  final String reviewerEmail;

  factory ProductReview.fromJson(Map<String, dynamic> json) {
    return ProductReview(
      rating: (json['rating'] as num?)?.toDouble() ?? 0,
      comment: json['comment'] as String? ?? '',
      date: json['date'] as String? ?? '',
      reviewerName: json['reviewerName'] as String? ?? 'Pengguna',
      reviewerEmail: json['reviewerEmail'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'rating': rating,
      'comment': comment,
      'date': date,
      'reviewerName': reviewerName,
      'reviewerEmail': reviewerEmail,
    };
  }
}

class Product {
  const Product({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.price,
    required this.discountPercentage,
    required this.rating,
    required this.stock,
    required this.thumbnail,
    required this.brand,
    this.images = const [],
    this.availabilityStatus = 'Tersedia',
    this.warrantyInformation = 'Informasi garansi tidak tersedia',
    this.shippingInformation = 'Estimasi pengiriman standar',
    this.reviews = const [],
  });

  final int id;
  final String title;
  final String description;
  final String category;
  final double price;
  final double discountPercentage;
  final double rating;
  final int stock;
  final String thumbnail;
  final String brand;
  final List<String> images;
  final String availabilityStatus;
  final String warrantyInformation;
  final String shippingInformation;
  final List<ProductReview> reviews;

  factory Product.fromJson(Map<String, dynamic> json) {
    final stock = (json['stock'] as num?)?.toInt() ?? 0;
    final thumbnail = json['thumbnail'] as String? ?? '';

    final rawImages = (json['images'] as List<dynamic>?)
        ?.whereType<String>()
        .where((url) => url.trim().isNotEmpty)
        .toList();
    final images = (rawImages != null && rawImages.isNotEmpty)
        ? rawImages
        : (thumbnail.isNotEmpty ? [thumbnail] : const <String>[]);

    final rawAvailability = (json['availabilityStatus'] as String?)?.trim();
    final availabilityStatus =
        (rawAvailability != null && rawAvailability.isNotEmpty)
        ? rawAvailability
        : (stock > 0 ? 'Tersedia' : 'Habis');

    final rawWarranty = (json['warrantyInformation'] as String?)?.trim();
    final warrantyInformation = (rawWarranty != null && rawWarranty.isNotEmpty)
        ? rawWarranty
        : 'Informasi garansi tidak tersedia';

    final rawShipping = (json['shippingInformation'] as String?)?.trim();
    final shippingInformation = (rawShipping != null && rawShipping.isNotEmpty)
        ? rawShipping
        : 'Estimasi pengiriman standar';

    final reviews =
        (json['reviews'] as List<dynamic>?)
            ?.whereType<Map>()
            .map(
              (item) => ProductReview.fromJson(Map<String, dynamic>.from(item)),
            )
            .toList() ??
        const <ProductReview>[];

    return Product(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: json['title'] as String? ?? 'Produk tanpa nama',
      description: json['description'] as String? ?? '',
      category: json['category'] as String? ?? 'lainnya',
      price: (json['price'] as num?)?.toDouble() ?? 0,
      discountPercentage: (json['discountPercentage'] as num?)?.toDouble() ?? 0,
      rating: (json['rating'] as num?)?.toDouble() ?? 0,
      stock: stock,
      thumbnail: thumbnail,
      brand: json['brand'] as String? ?? 'Pilihan RuangBelanja',
      images: images,
      availabilityStatus: availabilityStatus,
      warrantyInformation: warrantyInformation,
      shippingInformation: shippingInformation,
      reviews: reviews,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'category': category,
      'price': price,
      'discountPercentage': discountPercentage,
      'rating': rating,
      'stock': stock,
      'thumbnail': thumbnail,
      'brand': brand,
      'images': images,
      'availabilityStatus': availabilityStatus,
      'warrantyInformation': warrantyInformation,
      'shippingInformation': shippingInformation,
      'reviews': reviews.map((review) => review.toJson()).toList(),
    };
  }

  double get discountedPrice => price * (1 - discountPercentage / 100);
}
