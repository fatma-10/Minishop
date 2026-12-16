import 'package:flutter/material.dart';

class FavoriteButton extends StatefulWidget {
  final bool initiallyLiked;
  final VoidCallback? onToggle;

  const FavoriteButton({super.key, this.initiallyLiked = false, this.onToggle});

  @override
  State<FavoriteButton> createState() => _FavoriteButtonState();
}

class _FavoriteButtonState extends State<FavoriteButton> {
  late bool isLiked = widget.initiallyLiked;

  @override
  void didUpdateWidget(FavoriteButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initiallyLiked != widget.initiallyLiked) {
      isLiked = widget.initiallyLiked;
    }
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: () {
        setState(() {
          isLiked = !isLiked;
        });
        widget.onToggle?.call();
      },
      icon: Icon(
        isLiked ? Icons.favorite : Icons.favorite_border,
        color: isLiked ? Colors.red : Colors.grey,
      ),
    );
  }
}
