<<<<<<< HEAD
import 'package:cached_network_image/cached_network_image.dart';
=======
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
import 'package:flutter/material.dart';
import 'package:pfe_test/core/presentation/animations/pressable.dart';
import 'package:pfe_test/features/auth/presentation/providers/auth_provider.dart';
import 'package:pfe_test/features/auth/presentation/utils/post_sign_in_navigation.dart';
import 'package:provider/provider.dart';

class GoogleSignInButton extends StatefulWidget {
  const GoogleSignInButton({super.key});

  @override
  State<GoogleSignInButton> createState() => _GoogleSignInButtonState();
}

class _GoogleSignInButtonState extends State<GoogleSignInButton> {
  Future<void> _handleGoogleSignIn() async {
    final authService = Provider.of<AuthProvider>(context, listen: false);
    try {
      await authService.signInWithGoogle();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Google Sign-In failed")),
        );
      }
      return;
    }

    if (!mounted) return;
    await navigateAfterSignIn(context);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(16);
    return Pressable(
      child: Container(
        width: double.infinity,
        height: 54,
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withValues(alpha: 0.06) : Colors.white,
          borderRadius: radius,
          border:
              Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: _handleGoogleSignIn,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
<<<<<<< HEAD
                CachedNetworkImage(
                  imageUrl:
                      "https://developers.google.com/identity/images/g-logo.png",
                  height: 22,
                  fadeInDuration: Duration.zero,
                  errorWidget: (_, __, ___) =>
=======
                Image.network(
                  "https://developers.google.com/identity/images/g-logo.png",
                  height: 22,
                  errorBuilder: (_, __, ___) =>
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
                      const Icon(Icons.g_mobiledata, size: 28),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    "Continue with Google",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
