import 'institution_website.dart';

class InstitutionDetails {
  final String name;
  final String shortName;
  final String website;
  final String officialDomain;
  final List<InstitutionWebsite> websites;

  const InstitutionDetails({
    required this.name,
    required this.shortName,
    required this.website,
    required this.officialDomain,
    this.websites = const [],
  });

  factory InstitutionDetails.empty() => const InstitutionDetails(
    name: '',
    shortName: '',
    website: '',
    officialDomain: '',
    websites: [],
  );

  static String deriveShortName(String fullName, String domain) {
    final cleanFull = fullName.trim();
    if (cleanFull.isEmpty) {
      if (domain.isNotEmpty) {
        return domain.split('.').first.toUpperCase();
      }
      return 'INST';
    }

    final stopWords = {
      'of', 'and', 'the', 'for', 'in', 'at', 'to',
      'institute', 'university', 'college', 'school', 'technology'
    };

    final cleanName = cleanFull.replaceAll(RegExp(r'[^a-zA-Z\s]'), '');
    final words = cleanName
        .split(RegExp(r'[\s,\-]+'))
        .where((w) => w.isNotEmpty && !stopWords.contains(w.toLowerCase()))
        .toList();

    if (words.isNotEmpty) {
      if (words.length >= 2) {
        return words.map((w) => w[0].toUpperCase()).take(5).join();
      } else {
        final w = words.first;
        return w.substring(0, w.length.clamp(0, 4)).toUpperCase();
      }
    }

    // Fallback if name consists only of stop words
    final rawWords = cleanFull.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (rawWords.isNotEmpty) {
      return rawWords.map((w) => w[0].toUpperCase()).take(4).join();
    }

    if (domain.isNotEmpty) {
      return domain.split('.').first.toUpperCase();
    }

    return 'INST';
  }

  factory InstitutionDetails.fromMap(Map<String, dynamic>? map) {
    if (map == null) return InstitutionDetails.empty();
    final name = map['name'] as String? ?? map['full_name'] as String? ?? '';
    final rawShort =
        map['shortName'] as String? ?? map['short_name'] as String? ?? '';
    final website =
        map['website'] as String? ?? map['official_website'] as String? ?? '';
    final officialDomain = map['officialDomain'] as String? ??
        map['official_domain'] as String? ??
        '';

    final shortName = rawShort.trim().isNotEmpty
        ? rawShort.trim()
        : deriveShortName(name, officialDomain);

    List<InstitutionWebsite> rawWebsites = [];
    if (map['websites'] != null) {
      rawWebsites = (map['websites'] as List)
          .map((w) =>
          InstitutionWebsite.fromMap(Map<String, dynamic>.from(w as Map)))
          .toList();
    }

    if (rawWebsites.isEmpty && website.isNotEmpty) {
      rawWebsites = [
        InstitutionWebsite(
          id: 'website_primary',
          type: 'Official College/University Website',
          url: website,
          description: 'Main institutional website',
          isPrimary: true,
        ),
      ];
    } else {
      rawWebsites = rawWebsites.map((w) {
        if (w.isPrimary) {
          return w.copyWith(url: website.isNotEmpty ? website : w.url);
        }
        return w;
      }).toList();
    }

    return InstitutionDetails(
      name: name,
      shortName: shortName,
      website: website,
      officialDomain: officialDomain,
      websites: rawWebsites,
    );
  }

  Map<String, dynamic> toMap() {
    final effectiveShortName = shortName.trim().isNotEmpty
        ? shortName.trim()
        : deriveShortName(name, officialDomain);

    return {
      'name': name,
      'shortName': effectiveShortName,
      'website': website,
      'officialWebsite': website,
      'officialDomain': officialDomain,
      'websites': websites.map((w) => w.toMap()).toList(),
    };
  }

  InstitutionDetails copyWith({
    String? name,
    String? shortName,
    String? website,
    String? officialDomain,
    List<InstitutionWebsite>? websites,
  }) {
    return InstitutionDetails(
      name: name ?? this.name,
      shortName: shortName ?? this.shortName,
      website: website ?? this.website,
      officialDomain: officialDomain ?? this.officialDomain,
      websites: websites ?? this.websites,
    );
  }
}