// =============================================================
//  ICÔNES VECTORIELLES SVG — REMPLACEMENT INTÉGRAL DES EMOJIS
//  Toutes les icônes de l'application sont rendues en SVG pur
// =============================================================
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class AppSvgIcons {
  static String _colorToHex(Color color) {
    return '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';
  }

  // --- RÉACTIONS (A2) ---
  static Widget thumbUp({Color color = const Color(0xFF1976D2), double size = 18}) {
    final hex = _colorToHex(color);
    final svg = '''
      <svg viewBox="0 0 24 24" fill="none" stroke="$hex" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
        <path d="M14 9V5a3 3 0 0 0-3-3l-4 9v11h11.28a2 2 0 0 0 2-1.7l1.38-9a2 2 0 0 0-2-2.3zM7 22H4a2 2 0 0 1-2-2v-7a2 2 0 0 1 2-2h3"></path>
      </svg>
    ''';
    return SvgPicture.string(svg, width: size, height: size);
  }

  static Widget thumbDown({Color color = const Color(0xFF757575), double size = 18}) {
    final hex = _colorToHex(color);
    final svg = '''
      <svg viewBox="0 0 24 24" fill="none" stroke="$hex" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
        <path d="M10 15v4a3 3 0 0 0 3 3l4-9V2H5.72a2 2 0 0 0-2 1.7l-1.38 9a2 2 0 0 0 2 2.3zm7-13h3a2 2 0 0 1 2 2v7a2 2 0 0 1-2 2h-3"></path>
      </svg>
    ''';
    return SvgPicture.string(svg, width: size, height: size);
  }

  static Widget insister({Color color = const Color(0xFFE65100), double size = 18}) {
    final hex = _colorToHex(color);
    final svg = '''
      <svg viewBox="0 0 24 24" fill="none" stroke="$hex" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
        <polygon points="12 2 2 22 22 22 12 2"></polygon>
        <line x1="12" y1="9" x2="12" y2="13"></line>
        <line x1="12" y1="17" x2="12.01" y2="17"></line>
      </svg>
    ''';
    return SvgPicture.string(svg, width: size, height: size);
  }

  // --- SERVICES COMPÉTENTS (A5) ---
  static Widget service(String serviceName, {Color? color, double size = 18}) {
    final hex = _colorToHex(color ?? _getServiceDefaultColor(serviceName));
    String pathData = '';

    switch (serviceName) {
      case 'Police':
        // Bouclier de sécurité / Police
        pathData = '<path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z"></path>';
        break;
      case 'Sapeurs-pompiers':
        // Flamme d'intervention
        pathData = '<path d="M8.5 14.5A2.5 2.5 0 0 0 11 12c0-1.38-.5-2-1-3-1.072-2.143-.224-4.054 2-6 .5 2.5 2 4.9 4 6.5 2 1.6 3 3.5 3 5.5a7 7 0 1 1-14 0c0-1.153.433-2.294 1-3a2.5 2.5 0 0 0 2.5 2.5z"></path>';
        break;
      case 'Collecte des déchets':
        // Recyclage / Déchets
        pathData = '<polyline points="7 10 12 15 17 10"></polyline><line x1="12" y1="15" x2="12" y2="3"></line><path d="M21 16v3a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-3"></path>';
        break;
      case 'Opérateur téléphonique':
        // Antenne de télécommunication
        pathData = '<path d="M4.93 4.93a10 10 0 0 1 14.14 0"></path><path d="M7.76 7.76a6 6 0 0 1 8.48 0"></path><circle cx="12" cy="12" r="2"></circle><line x1="12" y1="14" x2="12" y2="22"></line>';
        break;
      case 'Mairie':
      default:
        // Édifice public / Mairie
        pathData = '<path d="M3 21h18M3 10h18M5 10v11M9 10v11M15 10v11M19 10v11M12 2L2 7h20L12 2z"></path>';
        break;
    }

    final svg = '''
      <svg viewBox="0 0 24 24" fill="none" stroke="$hex" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
        $pathData
      </svg>
    ''';
    return SvgPicture.string(svg, width: size, height: size);
  }

  static Color _getServiceDefaultColor(String service) {
    switch (service) {
      case 'Police': return const Color(0xFF1565C0);
      case 'Sapeurs-pompiers': return const Color(0xFFD32F2F);
      case 'Collecte des déchets': return const Color(0xFF2E7D32);
      case 'Opérateur téléphonique': return const Color(0xFF6A1B9A);
      case 'Mairie':
      default: return const Color(0xFF00838F);
    }
  }

  // --- ACTIONS & STATUTS ---
  static Widget delete({Color color = const Color(0xFFD32F2F), double size = 18}) {
    final hex = _colorToHex(color);
    final svg = '''
      <svg viewBox="0 0 24 24" fill="none" stroke="$hex" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
        <polyline points="3 6 5 6 21 6"></polyline>
        <path d="M19 6v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6m3 0V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2"></path>
        <line x1="10" y1="11" x2="10" y2="17"></line>
        <line x1="14" y1="11" x2="14" y2="17"></line>
      </svg>
    ''';
    return SvgPicture.string(svg, width: size, height: size);
  }

  static Widget location({Color color = const Color(0xFFD32F2F), double size = 18}) {
    final hex = _colorToHex(color);
    final svg = '''
      <svg viewBox="0 0 24 24" fill="none" stroke="$hex" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
        <path d="M21 10c0 7-9 13-9 13s-9-6-9-13a9 9 0 0 1 18 0z"></path>
        <circle cx="12" cy="10" r="3"></circle>
      </svg>
    ''';
    return SvgPicture.string(svg, width: size, height: size);
  }

  static Widget gps({Color color = const Color(0xFF1976D2), double size = 18}) {
    final hex = _colorToHex(color);
    final svg = '''
      <svg viewBox="0 0 24 24" fill="none" stroke="$hex" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
        <polygon points="3 11 22 2 13 21 11 13 3 11"></polygon>
      </svg>
    ''';
    return SvgPicture.string(svg, width: size, height: size);
  }

  static Widget user({Color color = const Color(0xFF1976D2), double size = 18}) {
    final hex = _colorToHex(color);
    final svg = '''
      <svg viewBox="0 0 24 24" fill="none" stroke="$hex" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
        <path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"></path>
        <circle cx="12" cy="7" r="4"></circle>
      </svg>
    ''';
    return SvgPicture.string(svg, width: size, height: size);
  }

  static Widget lock({Color color = const Color(0xFF757575), double size = 18}) {
    final hex = _colorToHex(color);
    final svg = '''
      <svg viewBox="0 0 24 24" fill="none" stroke="$hex" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
        <rect x="3" y="11" width="18" height="11" rx="2" ry="2"></rect>
        <path d="M7 11V7a5 5 0 0 1 10 0v4"></path>
      </svg>
    ''';
    return SvgPicture.string(svg, width: size, height: size);
  }

  static Widget unlock({Color color = const Color(0xFF388E3C), double size = 18}) {
    final hex = _colorToHex(color);
    final svg = '''
      <svg viewBox="0 0 24 24" fill="none" stroke="$hex" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
        <rect x="3" y="11" width="18" height="11" rx="2" ry="2"></rect>
        <path d="M7 11V7a5 5 0 0 1 9.9-1"></path>
      </svg>
    ''';
    return SvgPicture.string(svg, width: size, height: size);
  }

  static Widget check({Color color = const Color(0xFF388E3C), double size = 18}) {
    final hex = _colorToHex(color);
    final svg = '''
      <svg viewBox="0 0 24 24" fill="none" stroke="$hex" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
        <path d="M22 11.08V12a10 10 0 1 1-5.93-9.14"></path>
        <polyline points="22 4 12 14.01 9 11.01"></polyline>
      </svg>
    ''';
    return SvgPicture.string(svg, width: size, height: size);
  }

  static Widget warning({Color color = const Color(0xFFD32F2F), double size = 18}) {
    final hex = _colorToHex(color);
    final svg = '''
      <svg viewBox="0 0 24 24" fill="none" stroke="$hex" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
        <circle cx="12" cy="12" r="10"></circle>
        <line x1="12" y1="8" x2="12" y2="12"></line>
        <line x1="12" y1="16" x2="12.01" y2="16"></line>
      </svg>
    ''';
    return SvgPicture.string(svg, width: size, height: size);
  }

  static Widget logout({Color color = Colors.white, double size = 18}) {
    final hex = _colorToHex(color);
    final svg = '''
      <svg viewBox="0 0 24 24" fill="none" stroke="$hex" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
        <path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"></path>
        <polyline points="16 17 21 12 16 7"></polyline>
        <line x1="21" y1="12" x2="9" y2="12"></line>
      </svg>
    ''';
    return SvgPicture.string(svg, width: size, height: size);
  }

  static Widget timer({Color color = const Color(0xFF00796B), double size = 18}) {
    final hex = _colorToHex(color);
    final svg = '''
      <svg viewBox="0 0 24 24" fill="none" stroke="$hex" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
        <circle cx="12" cy="12" r="10"></circle>
        <polyline points="12 6 12 12 16 14"></polyline>
      </svg>
    ''';
    return SvgPicture.string(svg, width: size, height: size);
  }

  // --- MENU HAMBURGER (ANDROID) ---
  static Widget menu({Color color = Colors.white, double size = 22}) {
    final hex = _colorToHex(color);
    final svg = '''
      <svg viewBox="0 0 24 24" fill="none" stroke="$hex" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round">
        <line x1="3" y1="12" x2="21" y2="12"></line>
        <line x1="3" y1="6" x2="21" y2="6"></line>
        <line x1="3" y1="18" x2="21" y2="18"></line>
      </svg>
    ''';
    return SvgPicture.string(svg, width: size, height: size);
  }

  static Widget sync({Color color = const Color(0xFF1976D2), double size = 18}) {
    final hex = _colorToHex(color);
    final svg = '''
      <svg viewBox="0 0 24 24" fill="none" stroke="$hex" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
        <polyline points="23 4 23 10 17 10"></polyline>
        <polyline points="1 20 1 14 7 14"></polyline>
        <path d="M3.51 9a9 9 0 0 1 14.85-3.36L23 10M1 14l4.64 4.36A9 9 0 0 0 20.49 15"></path>
      </svg>
    ''';
    return SvgPicture.string(svg, width: size, height: size);
  }
}
