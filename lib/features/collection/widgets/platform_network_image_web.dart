import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;

class PlatformNetworkImage extends StatefulWidget {
  const PlatformNetworkImage({
    super.key,
    required this.imageUrl,
    required this.fallback,
  });

  final String imageUrl;
  final Widget fallback;

  @override
  State<PlatformNetworkImage> createState() => _PlatformNetworkImageState();
}

class _PlatformNetworkImageState extends State<PlatformNetworkImage> {
  bool _hasError = false;

  @override
  void didUpdateWidget(covariant PlatformNetworkImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl) {
      _hasError = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.imageUrl.isEmpty || _hasError) {
      return widget.fallback;
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        widget.fallback,
        HtmlElementView.fromTagName(
          key: ValueKey(widget.imageUrl),
          tagName: 'img',
          onElementCreated: (Object element) {
            final img = element as web.HTMLImageElement;
            img.src = widget.imageUrl;
            img.style.width = '100%';
            img.style.height = '100%';
            img.style.objectFit = 'cover';
            img.style.display = 'block';
            img.onError.listen((_) {
              if (mounted) {
                setState(() => _hasError = true);
              }
            });
          },
        ),
      ],
    );
  }
}
