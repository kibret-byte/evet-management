import 'package:flutter/material.dart';

@immutable
class CustomColors extends ThemeExtension<CustomColors> {
  final Color? adminColor;
  final Color? organizerColor;
  final Color? artistColor;
  final Color? userColor;
  final Color? activeColor;
  final Color? inactiveColor;
  final Color? verifiedColor;
  final Color? unverifiedColor;

  const CustomColors({
    this.adminColor,
    this.organizerColor,
    this.artistColor,
    this.userColor,
    this.activeColor,
    this.inactiveColor,
    this.verifiedColor,
    this.unverifiedColor,
  });

  @override
  CustomColors copyWith({
    Color? adminColor,
    Color? organizerColor,
    Color? artistColor,
    Color? userColor,
    Color? activeColor,
    Color? inactiveColor,
    Color? verifiedColor,
    Color? unverifiedColor,
  }) {
    return CustomColors(
      adminColor: adminColor ?? this.adminColor,
      organizerColor: organizerColor ?? this.organizerColor,
      artistColor: artistColor ?? this.artistColor,
      userColor: userColor ?? this.userColor,
      activeColor: activeColor ?? this.activeColor,
      inactiveColor: inactiveColor ?? this.inactiveColor,
      verifiedColor: verifiedColor ?? this.verifiedColor,
      unverifiedColor: unverifiedColor ?? this.unverifiedColor,
    );
  }

  @override
  CustomColors lerp(ThemeExtension<CustomColors>? other, double t) {
    if (other is! CustomColors) return this;
    return CustomColors(
      adminColor: Color.lerp(adminColor, other.adminColor, t),
      organizerColor: Color.lerp(organizerColor, other.organizerColor, t),
      artistColor: Color.lerp(artistColor, other.artistColor, t),
      userColor: Color.lerp(userColor, other.userColor, t),
      activeColor: Color.lerp(activeColor, other.activeColor, t),
      inactiveColor: Color.lerp(inactiveColor, other.inactiveColor, t),
      verifiedColor: Color.lerp(verifiedColor, other.verifiedColor, t),
      unverifiedColor: Color.lerp(unverifiedColor, other.unverifiedColor, t),
    );
  }


}
