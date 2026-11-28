import 'package:flutter/material.dart';

/// How a badge is shown in the UI.
class BadgeInfo {
  const BadgeInfo({
    required this.name,
    required this.description,
    required this.icon,
    required this.color,
  });

  final String name;
  final String description;
  final IconData icon;
  final Color color;
}

/// Every badge, in display order. Names match those stored on the profile.
const badgeCatalog = <BadgeInfo>[
  BadgeInfo(
      name: 'Bug Hunter',
      description: 'Fix 10 debugging missions',
      icon: Icons.bug_report,
      color: Color(0xFF22C55E)),
  BadgeInfo(
      name: 'Code Ninja',
      description: 'Complete 10 missions without hints',
      icon: Icons.bolt,
      color: Color(0xFFFF9F1C)),
  BadgeInfo(
      name: 'Test Master',
      description: 'Write 20 unit tests',
      icon: Icons.verified,
      color: Color(0xFF3B82F6)),
  BadgeInfo(
      name: 'Fast Learner',
      description: 'Complete 5 missions in one day',
      icon: Icons.speed,
      color: Color(0xFFA855F7)),
  BadgeInfo(
      name: 'Architect',
      description: 'Complete 10 ordering tasks',
      icon: Icons.architecture,
      color: Color(0xFFEF4444)),
  BadgeInfo(
      name: 'Clean Coder',
      description: 'Complete 10 missions with fewer than 30 failures',
      icon: Icons.cleaning_services,
      color: Color(0xFF14B8A6)),
  BadgeInfo(
      name: 'Team Player',
      description:
          'Complete at least 10 single-choice and 10 multiple-choice challenges',
      icon: Icons.groups,
      color: Color(0xFF6366F1)),
  BadgeInfo(
      name: 'AI Whisperer',
      description: 'Ask 50 insightful questions',
      icon: Icons.psychology,
      color: Color(0xFFEC4899)),
];

BadgeInfo? badgeByName(String name) {
  for (final badge in badgeCatalog) {
    if (badge.name == name) return badge;
  }
  return null;
}
