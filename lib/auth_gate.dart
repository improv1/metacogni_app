import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'services/auth_service.dart';
import 'services/user_service.dart';
import 'enter_page.dart';
import 'admin_page.dart';
import 'widgets/bottom_nav_shell.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: AuthService.authStateChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasData && snapshot.data != null) {
          return FutureBuilder<String>(
            // Resolve the role first — this self-heals a missing user doc
            // before we touch lastLogin, so we never write a partial doc.
            future: AuthService.getCurrentUserRole().then((role) async {
              await UserService.updateLastLogin(snapshot.data!.uid);
              return role;
            }),
            builder: (context, roleSnapshot) {
              if (roleSnapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  backgroundColor: Color(0xFF050816),
                  body: Center(
                    child: CircularProgressIndicator(color: Colors.cyanAccent),
                  ),
                );
              }

              final role = roleSnapshot.data ?? 'student';
              if (role == 'admin' || role == 'super_admin') {
                return AdminPage(role: role);
              }
              return BottomNavShell(role: role);
            },
          );
        }

        return const EnterPage();
      },
    );
  }
}
