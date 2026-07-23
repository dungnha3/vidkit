import 'package:flutter/material.dart';

class FlatLabel extends StatelessWidget {
  
  const FlatLabel({required this.text, super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 20, right: 20, top: 24, bottom: 8),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
          color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.4) ?? Colors.grey.withValues(alpha: 0.4),
        ),
      ),
    );
  }
}

class FlatSetting extends StatefulWidget {

  const FlatSetting({
    required this.icon, required this.label, super.key,
    this.right,
    this.onTap,
  });
  final IconData icon;
  final String label;
  final Widget? right;
  final VoidCallback? onTap;

  @override
  State<FlatSetting> createState() => _FlatSettingState();
}

class _FlatSettingState extends State<FlatSetting> {
  bool _isHovering = false;
  bool _isDown = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isDown = true),
      onTapUp: (_) => setState(() => _isDown = false),
      onTapCancel: () => setState(() => _isDown = false),
      onTap: widget.onTap,
      child: MouseRegion(
        onEnter: (_) => setState(() => _isHovering = true),
        onExit: (_) => setState(() => _isHovering = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: 50,
          width: double.infinity,
          color: _isDown 
              ? Theme.of(context).dividerColor.withValues(alpha: 0.1) 
              : (_isHovering ? Theme.of(context).dividerColor.withValues(alpha: 0.05) : Colors.transparent),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(widget.icon, color: Theme.of(context).iconTheme.color?.withValues(alpha: 0.6) ?? Colors.grey.withValues(alpha: 0.6), size: 20),
                  const SizedBox(width: 12),
                  Text(
                    widget.label,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: Theme.of(context).textTheme.bodyLarge?.color ?? Colors.black,
                    ),
                  ),
                ],
              ),
              if (widget.right != null) widget.right!,
            ],
          ),
        ),
      ),
    );
  }
}

class FlatToggle extends StatelessWidget {

  const FlatToggle({
    required this.value, required this.onChanged, super.key,
  });
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 24,
        width: 44,
        padding: const EdgeInsets.symmetric(horizontal: 3),
        decoration: BoxDecoration(
          color: value ? const Color(0xFF4D67CA) : Theme.of(context).dividerColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 2,
                  spreadRadius: 0.5,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
