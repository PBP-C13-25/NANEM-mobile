import 'package:material_ui/material_ui.dart';

class PlatformNetworkImage extends StatelessWidget {
  const PlatformNetworkImage({
    super.key,
    required this.imageUrl,
    required this.fallback,
  });

  final String imageUrl;
  final Widget fallback;

  @override
  Widget build(BuildContext context) {
    if (imageUrl.isEmpty) return fallback;

    return Image.network(
      imageUrl,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}
