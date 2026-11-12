/// Yazı Boyutu Seçenekleri (Yaşlılar için minimum taban 18sp)
enum FontSizeLevel {
  normal, // 1.1x text scale
  large,  // 1.35x text scale
  huge,   // 1.6x text scale
}

class AppSettings {
  final FontSizeLevel fontSizeLevel;
  final bool isHighContrast;
  final bool isTtsEnabled;

  const AppSettings({
    this.fontSizeLevel = FontSizeLevel.normal,
    this.isHighContrast = false,
    this.isTtsEnabled = true,
  });

  double get textScaleFactor {
    switch (fontSizeLevel) {
      case FontSizeLevel.normal:
        return 1.15;
      case FontSizeLevel.large:
        return 1.35;
      case FontSizeLevel.huge:
        return 1.60;
    }
  }

  AppSettings copyWith({
    FontSizeLevel? fontSizeLevel,
    bool? isHighContrast,
    bool? isTtsEnabled,
  }) {
    return AppSettings(
      fontSizeLevel: fontSizeLevel ?? this.fontSizeLevel,
      isHighContrast: isHighContrast ?? this.isHighContrast,
      isTtsEnabled: isTtsEnabled ?? this.isTtsEnabled,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'fontSizeLevel': fontSizeLevel.index,
      'isHighContrast': isHighContrast,
      'isTtsEnabled': isTtsEnabled,
    };
  }

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      fontSizeLevel: FontSizeLevel.values[json['fontSizeLevel'] as int? ?? 0],
      isHighContrast: json['isHighContrast'] as bool? ?? false,
      isTtsEnabled: json['isTtsEnabled'] as bool? ?? true,
    );
  }
}

