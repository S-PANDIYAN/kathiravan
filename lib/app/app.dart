import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../core/reminders.dart';
import '../core/theme.dart';
import '../core/workspace.dart';
import '../features/farm/farm_home.dart';
import '../features/login/login_page.dart';
import '../features/splash/splash_page.dart';

class KathiravanApp extends StatelessWidget {
  const KathiravanApp({super.key, this.auth});
  final FirebaseAuth? auth;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'கதிரவன் - Kathiravan',
    debugShowCheckedModeBanner: false,
    theme: appTheme,
    home: SplashPage(child: _Session(auth)),
  );
}

class _Session extends StatefulWidget {
  const _Session(this.auth);
  final FirebaseAuth? auth;
  @override
  State<_Session> createState() => _SessionState();
}

class _SessionState extends State<_Session> {
  late final changes = widget.auth?.authStateChanges();
  bool guest = false;
  bool tamil = false;

  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
    stream: changes, initialData: widget.auth?.currentUser,
    builder: (context, snapshot) {
      final user = snapshot.data;
      if (!guest && user == null) {
        return LoginPage(
          firebaseEnabled: widget.auth != null,
          tamil:tamil,
          onLanguage:(value)=>setState(()=>tamil=value),
          onGuest:()=>setState(()=>guest=true),
        );
      }
      return _FarmSession(key: ValueKey(user?.uid), user:user, tamil:tamil,
        logout:() async {
          await clearReminders();
          if (mounted) setState(()=>guest=false);
          if (user!=null) await widget.auth!.signOut();
        });
    },
  );
}

class _FarmSession extends StatefulWidget {
  const _FarmSession({super.key,required this.user,required this.tamil,required this.logout});
  final User? user;
  final bool tamil;
  final Future<void> Function() logout;
  @override
  State<_FarmSession> createState()=>_FarmSessionState();
}

class _FarmSessionState extends State<_FarmSession> {
  late final store=Workspace(uid:widget.user?.uid,tamil:widget.tamil,token:widget.user?.getIdToken);
  late final loading=store.load();

  @override
  void dispose(){store.dispose();super.dispose();}

  Future<void> logout() async {
    try {
      await store.flushed;
      if(mounted) await widget.logout();
    } catch (_) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(store.tr('மீண்டும் முயலவும்','Sign out failed. Try again.'))));
    }
  }

  @override
  Widget build(BuildContext context)=>FutureBuilder<void>(future:loading,builder:(context,snapshot){
    if(snapshot.hasError) return Scaffold(body:Center(child:TextButton(onPressed:logout,child:Text(store.tr('பதிவுகள் கிடைக்கவில்லை. வெளியேறு','Could not read local records. Sign out')))));
    if(snapshot.connectionState!=ConnectionState.done) return const Scaffold(body:Center(child:CircularProgressIndicator()));
    return FarmHome(store:store,onLogout:logout);
  });
}
