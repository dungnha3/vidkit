import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class AppLogo extends StatelessWidget {

  const AppLogo({
    super.key, 
    this.size = 82,
    this.withShadow = true,
  });
  final double size;
  final bool withShadow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * (29/128)), // Match Figma radius ratio
        boxShadow: withShadow
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.5),
                  blurRadius: size * (50 / 104),
                  offset: Offset(0, size * (20 / 104)),
                  spreadRadius: size * (-12 / 104),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * (29/128)),
        child: SvgPicture.asset(
          'assets/logo.svg',
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}
