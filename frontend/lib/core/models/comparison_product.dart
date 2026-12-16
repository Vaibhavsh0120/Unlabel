import 'product_report.dart';
import 'researched_product.dart';

/// A dated listing stays distinct from an eligible label report.
class ComparisonProduct {
  const ComparisonProduct.report(ProductReport value)
    : report = value,
      listing = null;
  const ComparisonProduct.listing(ResearchedProduct value)
    : listing = value,
      report = null;

  final ProductReport? report;
  final ResearchedProduct? listing;
  String get id => report?.id ?? 'listing:${listing!.entryId}';
  String get name => report?.name ?? listing!.name;
  String? get brand => report?.brand ?? listing?.brand;
  String? get quantity => report?.quantity ?? listing?.quantity;
}
