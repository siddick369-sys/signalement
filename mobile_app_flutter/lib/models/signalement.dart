// =============================================================
//  Modèle de données Signalement — B5 (JSON), A4 (Urgence), A5 (Service), A2 (Réactions)
//  Supporte une ou plusieurs photos (Multi-Upload & B6 Asynchrone)
//  Garanti 100% sans emoji (remplacé par icônes vectorielles SVG)
// =============================================================
import 'package:flutter/material.dart';

class Signalement {
  final String id;
  final String type;
  final String titre;
  final String description;
  final String photoUrl;
  final List<String> photos; // Liste multi-photos (URLs ou Base64)
  final double latitude;
  final double longitude;
  final String statut;
  final String dateCreation;
  final String? updatedAt;
  final String? rejectionReason;
  final String? resolutionPhotoUrl;
  final bool isSynced;
  final String userId; // ID du créateur du signalement
  // A4 — Niveau d'urgence (Faible, Moyen, Critique)
  final String urgence;
  // A5 — Service compétent routé automatiquement (Mairie, Police, Sapeurs-pompiers, etc.)
  final String serviceCompetent;
  // A2 — Réactions
  final int reactionsJaime;
  final int reactionsNaimePas;
  final int reactionsInsister;
  final String? userReaction; // Réaction actuelle de l'utilisateur ('jaime', 'naime_pas', 'insister' ou null)

  const Signalement({
    required this.id,
    required this.type,
    required this.titre,
    required this.description,
    this.photoUrl = '',
    this.photos = const [],
    required this.latitude,
    required this.longitude,
    this.statut = 'RECEIVED',
    required this.dateCreation,
    this.updatedAt,
    this.rejectionReason,
    this.resolutionPhotoUrl,
    this.isSynced = true,
    required this.userId,
    this.urgence = 'faible',
    this.serviceCompetent = 'Mairie',
    this.reactionsJaime = 0,
    this.reactionsNaimePas = 0,
    this.reactionsInsister = 0,
    this.userReaction,
  });

  /// Indique si ce signalement est encore uniquement local (file hors-ligne B8)
  bool get isPendingOffline {
    final lower = statut.toLowerCase();
    return !isSynced || lower == 'en_attente' || lower == 'pending_offline';
  }

  /// Retourne toutes les photos disponibles (soit la liste photos, soit photoUrl)
  List<String> get allPhotos {
    if (photos.isNotEmpty) return photos;
    if (photoUrl.isNotEmpty) return [photoUrl];
    return const [];
  }

  factory Signalement.fromJson(Map<String, dynamic> json) {
    List<String> parsedPhotos = [];
    if (json['photos'] is List) {
      parsedPhotos = (json['photos'] as List).map((e) => e.toString()).toList();
    } else if (json['photo_url'] != null && json['photo_url'].toString().isNotEmpty) {
      parsedPhotos = [json['photo_url'].toString()];
    }

    return Signalement(
      id: json['id']?.toString() ?? '',
      type: json['type']?.toString() ?? 'autre',
      titre: json['titre']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      photoUrl: json['photo_url']?.toString() ?? (parsedPhotos.isNotEmpty ? parsedPhotos.first : ''),
      photos: parsedPhotos,
      latitude: (json['latitude'] as num?)?.toDouble() ?? 7.32765, // Défaut : Ngaoundéré
      longitude: (json['longitude'] as num?)?.toDouble() ?? 13.58472, // Défaut : Ngaoundéré
      statut: json['statut']?.toString() ?? 'RECEIVED',
      dateCreation: json['date_creation']?.toString() ?? '',
      updatedAt: json['updated_at']?.toString(),
      rejectionReason: json['rejection_reason']?.toString(),
      resolutionPhotoUrl: json['resolution_photo_url']?.toString(),
      isSynced: json['is_synced'] == null
          ? (json['statut']?.toString().toLowerCase() != 'en_attente')
          : (json['is_synced'] == true || json['is_synced'] == 1),
      userId: json['user_id']?.toString() ?? '',
      urgence: json['urgence']?.toString() ?? 'faible',
      serviceCompetent: json['service_competent']?.toString() ?? 'Mairie',
      reactionsJaime: (json['reactions_jaime'] as num?)?.toInt() ?? 0,
      reactionsNaimePas: (json['reactions_naime_pas'] as num?)?.toInt() ?? 0,
      reactionsInsister: (json['reactions_insister'] as num?)?.toInt() ?? 0,
      userReaction: json['user_reaction']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'titre': titre,
    'description': description,
    'photo_url': photoUrl,
    'photos': photos,
    'latitude': latitude,
    'longitude': longitude,
    'statut': statut,
    'date_creation': dateCreation,
    'updated_at': updatedAt,
    'rejection_reason': rejectionReason,
    'resolution_photo_url': resolutionPhotoUrl,
    'is_synced': isSynced ? 1 : 0,
    'user_id': userId,
    'urgence': urgence,
    'service_competent': serviceCompetent,
    'reactions_jaime': reactionsJaime,
    'reactions_naime_pas': reactionsNaimePas,
    'reactions_insister': reactionsInsister,
    'user_reaction': userReaction,
  };

  Signalement copyWith({
    String? statut,
    String? updatedAt,
    String? rejectionReason,
    String? resolutionPhotoUrl,
    bool? isSynced,
    int? reactionsJaime,
    int? reactionsNaimePas,
    int? reactionsInsister,
    String? userReaction,
    bool clearUserReaction = false,
  }) {
    return Signalement(
      id: id,
      type: type,
      titre: titre,
      description: description,
      photoUrl: photoUrl,
      photos: photos,
      latitude: latitude,
      longitude: longitude,
      statut: statut ?? this.statut,
      dateCreation: dateCreation,
      updatedAt: updatedAt ?? this.updatedAt,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      resolutionPhotoUrl: resolutionPhotoUrl ?? this.resolutionPhotoUrl,
      isSynced: isSynced ?? this.isSynced,
      userId: userId,
      urgence: urgence,
      serviceCompetent: serviceCompetent,
      reactionsJaime: reactionsJaime ?? this.reactionsJaime,
      reactionsNaimePas: reactionsNaimePas ?? this.reactionsNaimePas,
      reactionsInsister: reactionsInsister ?? this.reactionsInsister,
      userReaction: clearUserReaction ? null : (userReaction ?? this.userReaction),
    );
  }

  // A4 — Couleurs du niveau d'urgence
  static Color urgenceColor(String urgence) {
    switch (urgence.toLowerCase()) {
      case 'critique':
        return const Color(0xFFD32F2F);
      case 'moyen':
        return const Color(0xFFF57C00);
      default:
        return const Color(0xFF2E7D32);
    }
  }
}
