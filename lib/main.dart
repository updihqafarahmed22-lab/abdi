import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';

const Color _navy = Color(0xFF17165E);
const Color _blue = Color(0xFF273C8D);
const Color _pageBackground = Color(0xFFF4F6FA);
const Color _accentRed = Color(0xFFCE3849);

final GlobalKey<ScaffoldMessengerState> _messengerKey =
    GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    runApp(const UniversityApp());
  } on FirebaseException catch (error) {
    runApp(UniversityApp(firebaseStartupError: error.message ?? error.code));
  } catch (error) {
    final details = error.toString();
    final missingWebOptions =
        kIsWeb &&
        (details.contains('FirebaseOptions cannot be null') ||
            details.contains('Null check operator used on a null value'));
    final message = missingWebOptions
        ? 'Chrome needs Firebase Web app options. The Android google-services.json file does not configure the web app. Register a Web app in Firebase Console and configure its options before starting Chrome.'
        : 'Firebase could not start: $details';
    runApp(UniversityApp(firebaseStartupError: message));
  }
}

class UniversityApp extends StatelessWidget {
  const UniversityApp({super.key, this.firebaseStartupError});

  final String? firebaseStartupError;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'East Africa University',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _messengerKey,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _navy,
          primary: _navy,
          secondary: _accentRed,
          surface: Colors.white,
        ),
        scaffoldBackgroundColor: _pageBackground,
        fontFamily: 'Roboto',
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFFF8F9FC),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 17,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE2E6EF)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE2E6EF)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: _blue, width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: _accentRed),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: _accentRed, width: 1.5),
          ),
        ),
      ),
      home: firebaseStartupError == null
          ? const _AuthGate()
          : _FirebaseSetupScreen(error: firebaseStartupError!),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _ProblemScreen(
            title: 'Could not check your sign-in status',
            message: _friendlyFirebaseError(snapshot.error!),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _LoadingScreen();
        }
        final user = snapshot.data;
        if (user == null) {
          return const LoginScreen();
        }
        return _SignedInGate(key: ValueKey(user.uid), user: user);
      },
    );
  }
}

class _SignedInGate extends StatefulWidget {
  const _SignedInGate({super.key, required this.user});

  final User user;

  @override
  State<_SignedInGate> createState() => _SignedInGateState();
}

class _SignedInGateState extends State<_SignedInGate> {
  late final Future<bool> _adminCheck;

  @override
  void initState() {
    super.initState();
    _adminCheck = _checkAdminClaim();
  }

  Future<bool> _checkAdminClaim() async {
    final token = await widget.user.getIdTokenResult(true);
    return token.claims?['admin'] == true;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _adminCheck,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _ProblemScreen(
            title: 'Could not check account permissions',
            message: _friendlyFirebaseError(snapshot.error!),
            actionLabel: 'Sign out',
            onAction: () => FirebaseAuth.instance.signOut(),
          );
        }
        if (!snapshot.hasData) {
          return const _LoadingScreen();
        }
        return _AccountHome(user: widget.user, isAdmin: snapshot.data!);
      },
    );
  }
}

class _AuthPageFrame extends StatelessWidget {
  const _AuthPageFrame({
    required this.title,
    required this.description,
    required this.children,
  });

  final String title;
  final String description;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 32, 20, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                children: [
                  Container(
                    width: 100,
                    height: 78,
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: _navy.withValues(alpha: 0.1),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.asset(
                        'assets/university_logo.jpg',
                        fit: BoxFit.contain,
                        semanticLabel: 'East Africa University logo',
                      ),
                    ),
                  ),
                  const SizedBox(height: 13),
                  const Text(
                    'EAST AFRICA UNIVERSITY',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _navy,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.3,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Card(
                    elevation: 3,
                    shadowColor: _navy.withValues(alpha: 0.08),
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 26, 24, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              color: Color(0xFF1E2433),
                              fontSize: 25,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            description,
                            style: const TextStyle(
                              color: Color(0xFF697386),
                              fontSize: 14,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 25),
                          ...children,
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    'LEARN  •  LEAD  •  SERVE',
                    style: TextStyle(
                      color: Color(0xFF7C8495),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _hidePassword = true;
  bool _busy = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_busy || !_formKey.currentState!.validate()) {
      return;
    }
    setState(() => _busy = true);
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
    } on FirebaseAuthException catch (error) {
      if (mounted) {
        _showMessage(context, _friendlyFirebaseError(error), isError: true);
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return _AuthPageFrame(
      title: 'Welcome back',
      description: 'Sign in to continue to your university account.',
      children: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('login-email'),
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                decoration: _fieldDecoration(
                  label: 'University email',
                  hint: 'you@example.edu',
                  icon: Icons.mail_outline_rounded,
                ),
                validator: _validateEmail,
              ),
              const SizedBox(height: 17),
              TextFormField(
                key: const Key('login-password'),
                controller: _passwordController,
                obscureText: _hidePassword,
                autofillHints: const [AutofillHints.password],
                decoration:
                    _fieldDecoration(
                      label: 'Password',
                      hint: 'Enter your password',
                      icon: Icons.lock_outline_rounded,
                    ).copyWith(
                      suffixIcon: IconButton(
                        tooltip: _hidePassword
                            ? 'Show password'
                            : 'Hide password',
                        onPressed: () {
                          setState(() => _hidePassword = !_hidePassword);
                        },
                        icon: Icon(
                          _hidePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                validator: (value) => _required(value, 'Enter your password.'),
                onFieldSubmitted: (_) => _login(),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () =>
                      _openScreen(context, const ResetPasswordScreen()),
                  style: TextButton.styleFrom(
                    foregroundColor: _blue,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  child: const Text('Forgot password?'),
                ),
              ),
              const SizedBox(height: 7),
              _PrimaryButton(
                label: 'Sign in',
                onPressed: _login,
                isLoading: _busy,
              ),
              const SizedBox(height: 19),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Flexible(
                    child: Text(
                      'New to EA University?',
                      style: TextStyle(color: Color(0xFF697386), fontSize: 13),
                    ),
                  ),
                  TextButton(
                    onPressed: () =>
                        _openScreen(context, const RegistrationScreen()),
                    child: const Text('Create account'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({
    super.key,
    this.isAdmin = false,
    this.showOwnProfile = false,
  });

  final bool isAdmin;
  final bool showOwnProfile;

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _hidePassword = true;
  bool _hideConfirmation = true;
  bool _busy = false;
  bool _showProfile = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!widget.isAdmin && (_showProfile || widget.showOwnProfile)) {
      _showMessage(
        context,
        'This account is already signed in. Use Update below to edit your profile.',
        isError: true,
      );
      return;
    }
    if (_busy || !_formKey.currentState!.validate()) {
      return;
    }
    setState(() => _busy = true);
    UserCredential? credential;
    var profileSaved = false;
    FirebaseAuth? registrationAuth;
    try {
      final registrationApp = widget.isAdmin
          ? await _studentRegistrationApp()
          : null;
      final auth = registrationApp == null
          ? FirebaseAuth.instance
          : FirebaseAuth.instanceFor(app: registrationApp);
      registrationAuth = auth;
      final firestore = registrationApp == null
          ? FirebaseFirestore.instance
          : FirebaseFirestore.instanceFor(app: registrationApp);
      credential = await auth.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      final user = credential.user!;
      await firestore.collection('users').doc(user.uid).set({
        'name': _nameController.text.trim(),
        'email': user.email!,
        'createdAt': FieldValue.serverTimestamp(),
      });
      profileSaved = true;
      if (widget.isAdmin) {
        await auth.signOut();
      }
      if (!mounted) {
        return;
      }
      if (widget.isAdmin) {
        _nameController.clear();
        _emailController.clear();
        _passwordController.clear();
        _formKey.currentState!.reset();
        _showMessage(context, 'Student registered successfully.');
      } else {
        _passwordController.clear();
        _formKey.currentState!.reset();
        setState(() => _showProfile = true);
        _showMessage(context, 'Registration successful. You are signed in.');
      }
    } on FirebaseAuthException catch (error) {
      final signOutError = credential != null && !profileSaved
          ? await _signOutAfterFailedRegistration(registrationAuth)
          : null;
      if (!mounted) {
        return;
      }
      final message = credential != null && !profileSaved
          ? 'Your sign-in account was created, but its profile could not be saved. ${_friendlyFirebaseError(error)}${signOutError ?? ''}'
          : _friendlyFirebaseError(error);
      _showMessage(context, message, isError: true);
    } on FirebaseException catch (error) {
      final signOutError = credential != null && !profileSaved
          ? await _signOutAfterFailedRegistration(registrationAuth)
          : null;
      if (!mounted) {
        return;
      }
      final message = credential != null && !profileSaved
          ? 'Your sign-in account was created, but its profile could not be saved. ${_friendlyFirebaseError(error)}${signOutError ?? ''}'
          : _friendlyFirebaseError(error);
      _showMessage(context, message, isError: true);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<String?> _signOutAfterFailedRegistration(FirebaseAuth? auth) async {
    if (auth == null) {
      return null;
    }
    try {
      await auth.signOut();
      return null;
    } on FirebaseException catch (error) {
      return ' Sign-out failed: ${_friendlyFirebaseError(error)}';
    }
  }

  @override
  Widget build(BuildContext context) {
    return _AuthPageFrame(
      title: 'Create your account',
      description: 'Use your details to get started with EA University.',
      children: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('register-name'),
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                autofillHints: const [AutofillHints.name],
                decoration: _fieldDecoration(
                  label: 'Full name',
                  hint: 'Your full name',
                  icon: Icons.person_outline_rounded,
                ),
                validator: (value) => _required(value, 'Enter your full name.'),
              ),
              const SizedBox(height: 15),
              TextFormField(
                key: const Key('register-email'),
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                decoration: _fieldDecoration(
                  label: 'Email address',
                  hint: 'you@example.edu',
                  icon: Icons.mail_outline_rounded,
                ),
                validator: _validateEmail,
              ),
              const SizedBox(height: 15),
              TextFormField(
                key: const Key('register-password'),
                controller: _passwordController,
                obscureText: _hidePassword,
                autofillHints: const [AutofillHints.newPassword],
                decoration:
                    _fieldDecoration(
                      label: 'Password',
                      hint: 'At least 8 characters',
                      icon: Icons.lock_outline_rounded,
                    ).copyWith(
                      suffixIcon: IconButton(
                        tooltip: _hidePassword
                            ? 'Show password'
                            : 'Hide password',
                        onPressed: () {
                          setState(() => _hidePassword = !_hidePassword);
                        },
                        icon: Icon(
                          _hidePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                validator: _validatePassword,
              ),
              const SizedBox(height: 15),
              TextFormField(
                key: const Key('register-confirm-password'),
                obscureText: _hideConfirmation,
                decoration:
                    _fieldDecoration(
                      label: 'Confirm password',
                      hint: 'Enter your password again',
                      icon: Icons.lock_outline_rounded,
                    ).copyWith(
                      suffixIcon: IconButton(
                        tooltip: _hideConfirmation
                            ? 'Show password'
                            : 'Hide password',
                        onPressed: () {
                          setState(
                            () => _hideConfirmation = !_hideConfirmation,
                          );
                        },
                        icon: Icon(
                          _hideConfirmation
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Confirm your password.';
                  }
                  if (value != _passwordController.text) {
                    return 'Passwords do not match.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 23),
              _PrimaryButton(
                label: 'Register',
                onPressed: _register,
                isLoading: _busy,
              ),
              const SizedBox(height: 12),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    widget.isAdmin
                        ? 'Back to students'
                        : _showProfile || widget.showOwnProfile
                        ? 'Back to dashboard'
                        : 'Already have an account? Sign in',
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_showProfile || widget.showOwnProfile || widget.isAdmin) ...[
          const SizedBox(height: 32),
          const Divider(),
          const SizedBox(height: 20),
          _SignedInProfileSection(
            user: widget.isAdmin ? FirebaseAuth.instance.currentUser : null,
          ),
        ],
      ],
    );
  }
}

Future<FirebaseApp> _studentRegistrationApp() async {
  for (final app in Firebase.apps) {
    if (app.name == 'student-registration') {
      return app;
    }
  }
  return Firebase.initializeApp(
    name: 'student-registration',
    options: Firebase.app().options,
  );
}

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _requestReset() async {
    if (_busy || !_formKey.currentState!.validate()) {
      return;
    }
    setState(() => _busy = true);
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: _emailController.text.trim(),
      );
      if (mounted) {
        _showMessage(
          context,
          'If an account exists for this email, a reset link will be sent.',
        );
      }
    } on FirebaseAuthException catch (error) {
      if (mounted) {
        _showMessage(context, _friendlyFirebaseError(error), isError: true);
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return _AuthPageFrame(
      title: 'Reset your password',
      description:
          'Enter the email address linked to your account to request a reset.',
      children: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('reset-email'),
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                decoration: _fieldDecoration(
                  label: 'Email address',
                  hint: 'you@example.edu',
                  icon: Icons.mail_outline_rounded,
                ),
                validator: _validateEmail,
                onFieldSubmitted: (_) => _requestReset(),
              ),
              const SizedBox(height: 23),
              _PrimaryButton(
                label: 'Request password reset',
                onPressed: _requestReset,
                icon: Icons.mark_email_read_outlined,
                isLoading: _busy,
              ),
              const SizedBox(height: 12),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Back to sign in'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AccountHome extends StatelessWidget {
  const _AccountHome({required this.user, required this.isAdmin});

  final User user;
  final bool isAdmin;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Student portal'),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            onPressed: () => _signOut(context),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final contentWidth = (constraints.maxWidth - 40)
              .clamp(0.0, 1080.0)
              .toDouble();
          final sectionWidth = contentWidth >= 820
              ? (contentWidth - 16) / 2
              : contentWidth;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Center(
              child: SizedBox(
                width: contentWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _StudentWelcomeBanner(),
                    const SizedBox(height: 20),
                    _StudentProfilePanel(user: user),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: () => _openScreen(
                        context,
                        const RegistrationScreen(showOwnProfile: true),
                      ),
                      icon: const Icon(Icons.manage_accounts_outlined),
                      label: const Text('My profile'),
                    ),
                    if (isAdmin) ...[
                      const SizedBox(height: 16),
                      _PrimaryButton(
                        label: 'Manage registered students',
                        icon: Icons.people_alt_outlined,
                        onPressed: () =>
                            _openScreen(context, const AdminUsersScreen()),
                      ),
                    ],
                    const SizedBox(height: 20),
                    Wrap(
                      spacing: 16,
                      runSpacing: 16,
                      children: [
                        SizedBox(
                          width: sectionWidth,
                          child: _StudentHomeSection(
                            title: 'Announcements',
                            icon: Icons.campaign_outlined,
                            query: FirebaseFirestore.instance
                                .collection('announcements')
                                .orderBy('publishedAt', descending: true),
                            emptyMessage: 'No university announcements have been published yet.',
                            itemBuilder: (data) => _DashboardRecordTile(
                              icon: Icons.campaign_outlined,
                              title:
                                  _recordString(data, 'title') ??
                                  'Announcement',
                              details:
                                  _recordString(data, 'body') ??
                                  'No announcement details are available.',
                            ),
                          ),
                        ),
                        SizedBox(
                          width: sectionWidth,
                          child: _StudentHomeSection(
                            title: 'Courses',
                            icon: Icons.menu_book_outlined,
                            query: FirebaseFirestore.instance
                                .collection('courses')
                                .orderBy('title'),
                            emptyMessage:
                                'No course information is available yet.',
                            itemBuilder: (data) {
                              final code = _recordString(data, 'code');
                              final title =
                                  _recordString(data, 'title') ?? 'Course';
                              final instructor = _recordString(
                                data,
                                'instructor',
                              );
                              final description = _recordString(
                                data,
                                'description',
                              );
                              final details = [
                                instructor,
                                description,
                              ].whereType<String>().join(' · ');
                              return _DashboardRecordTile(
                                icon: Icons.menu_book_outlined,
                                title: code == null ? title : '$code · $title',
                                details: details.isEmpty
                                    ? 'No additional course details are available.'
                                    : details,
                              );
                            },
                          ),
                        ),
                        SizedBox(
                          width: sectionWidth,
                          child: _StudentHomeSection(
                            title: 'Class schedule',
                            icon: Icons.calendar_month_outlined,
                            query: FirebaseFirestore.instance
                                .collection('class_schedule')
                                .where('studentId', isEqualTo: user.uid),
                            emptyMessage: 'No class sessions are scheduled for your account yet.',
                            itemBuilder: (data) {
                              final course =
                                  _recordString(data, 'courseTitle') ??
                                  _recordString(data, 'courseCode') ??
                                  'Class';
                              final day = _recordString(data, 'day');
                              final start = _recordString(data, 'startTime');
                              final end = _recordString(data, 'endTime');
                              final room = _recordString(data, 'room');
                              final details = [
                                day,
                                if (start != null && end != null) '$start–$end',
                                room,
                              ].whereType<String>().join(' · ');
                              return _DashboardRecordTile(
                                icon: Icons.calendar_month_outlined,
                                title: course,
                                details: details.isEmpty
                                    ? 'No schedule details are available.'
                                    : details,
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _StudentWelcomeBanner extends StatelessWidget {
  const _StudentWelcomeBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _navy,
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [_navy, _blue],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 76,
            height: 76,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Image.asset(
              'assets/university_logo.jpg',
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(width: 18),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'EAST AFRICA UNIVERSITY',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Welcome to your student portal',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Your university information, in one place.',
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StudentProfilePanel extends StatelessWidget {
  const _StudentProfilePanel({required this.user});

  final User user;

  @override
  Widget build(BuildContext context) {
    final profile = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .snapshots();
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: profile,
      builder: (context, snapshot) {
        return _StudentHomeCard(
          title: 'My profile',
          icon: Icons.person_outline_rounded,
          child: snapshot.hasError
              ? Text(
                  _friendlyFirebaseError(snapshot.error!),
                  style: const TextStyle(color: _accentRed),
                )
              : snapshot.connectionState == ConnectionState.waiting
              ? const Center(child: CircularProgressIndicator())
              : !snapshot.data!.exists
              ? const _DashboardEmptyMessage(
                  message: 'Your student profile is not available yet. Please contact university support.',
                )
              : _ProfileDetails(
                  name: _recordString(snapshot.data!.data()!, 'name'),
                  email:
                      _recordString(snapshot.data!.data()!, 'email') ??
                      user.email,
                ),
        );
      },
    );
  }
}

class _ProfileDetails extends StatelessWidget {
  const _ProfileDetails({required this.name, required this.email});

  final String? name;
  final String? email;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (name != null)
          _ProfileLine(icon: Icons.badge_outlined, value: name!),
        if (email != null)
          _ProfileLine(icon: Icons.mail_outline_rounded, value: email!),
        if (name == null && email == null)
          const _DashboardEmptyMessage(
            message: 'No profile details are available yet.',
          ),
      ],
    );
  }
}

class _ProfileLine extends StatelessWidget {
  const _ProfileLine({required this.icon, required this.value});

  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(icon, size: 19, color: _blue),
          const SizedBox(width: 10),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}

class _StudentHomeSection extends StatelessWidget {
  const _StudentHomeSection({
    required this.title,
    required this.icon,
    required this.query,
    required this.emptyMessage,
    required this.itemBuilder,
  });

  final String title;
  final IconData icon;
  final Query<Map<String, dynamic>> query;
  final String emptyMessage;
  final Widget Function(Map<String, dynamic> data) itemBuilder;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: query.snapshots(),
      builder: (context, snapshot) {
        final child = snapshot.hasError
            ? Text(
                _friendlyFirebaseError(snapshot.error!),
                style: const TextStyle(color: _accentRed),
              )
            : snapshot.connectionState == ConnectionState.waiting
            ? const Center(child: CircularProgressIndicator())
            : snapshot.data!.docs.isEmpty
            ? _DashboardEmptyMessage(message: emptyMessage)
            : Column(
                children: [
                  for (final document in snapshot.data!.docs)
                    itemBuilder(document.data()),
                ],
              );
        return _StudentHomeCard(title: title, icon: icon, child: child);
      },
    );
  }
}

class _StudentHomeCard extends StatelessWidget {
  const _StudentHomeCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, color: _blue),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: const TextStyle(
                    color: _navy,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}

class _DashboardRecordTile extends StatelessWidget {
  const _DashboardRecordTile({
    required this.icon,
    required this.title,
    required this.details,
  });

  final IconData icon;
  final String title;
  final String details;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: _blue),
      title: Text(title),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(details),
      ),
    );
  }
}

class _DashboardEmptyMessage extends StatelessWidget {
  const _DashboardEmptyMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(message, style: const TextStyle(color: Color(0xFF697386))),
    );
  }
}

String? _recordString(Map<String, dynamic> data, String field) {
  final value = data[field];
  if (value is String && value.trim().isNotEmpty) {
    return value.trim();
  }
  return null;
}

class _SignedInProfileSection extends StatelessWidget {
  const _SignedInProfileSection({this.user});

  final User? user;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: user == null
          ? FirebaseAuth.instance.authStateChanges()
          : Stream<User?>.value(user),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Text(
            _friendlyFirebaseError(snapshot.error!),
            style: const TextStyle(color: _accentRed),
          );
        }
        final signedInUser = snapshot.data;
        if (signedInUser == null) {
          return const SizedBox.shrink();
        }
        return _OwnProfilePanel(user: signedInUser);
      },
    );
  }
}

class _OwnProfilePanel extends StatelessWidget {
  const _OwnProfilePanel({required this.user});

  final User user;

  @override
  Widget build(BuildContext context) {
    final reference = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid);
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: reference.snapshots(),
      builder: (context, snapshot) {
        return Card(
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: snapshot.hasError
                ? Text(
                    _friendlyFirebaseError(snapshot.error!),
                    style: const TextStyle(color: _accentRed),
                  )
                : snapshot.connectionState == ConnectionState.waiting
                ? const Center(child: CircularProgressIndicator())
                : !snapshot.data!.exists
                ? const Text('Your profile is not available in Firestore.')
                : _OwnProfileDetails(
                    user: user,
                    reference: reference,
                    data: snapshot.data!.data()!,
                  ),
          ),
        );
      },
    );
  }
}

class _OwnProfileDetails extends StatefulWidget {
  const _OwnProfileDetails({
    required this.user,
    required this.reference,
    required this.data,
  });

  final User user;
  final DocumentReference<Map<String, dynamic>> reference;
  final Map<String, dynamic> data;

  @override
  State<_OwnProfileDetails> createState() => _OwnProfileDetailsState();
}

class _OwnProfileDetailsState extends State<_OwnProfileDetails> {
  bool _busy = false;

  Future<void> _updateProfile(String name, String email) async {
    setState(() => _busy = true);
    try {
      await _editOwnProfile(context, widget.reference, name, email);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _deleteAccount() async {
    setState(() => _busy = true);
    try {
      await _deleteOwnAccount(context, widget.user, widget.reference);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = _recordString(widget.data, 'name') ?? 'Name not provided';
    final email =
        _recordString(widget.data, 'email') ??
        widget.user.email ??
        'Email unavailable';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Your profile',
          style: TextStyle(
            color: _navy,
            fontSize: 19,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: CircleAvatar(
            backgroundColor: const Color(0xFFE9ECF7),
            foregroundColor: _navy,
            child: Text(
              name.isEmpty ? '?' : name.characters.first.toUpperCase(),
            ),
          ),
          title: Text(name),
          subtitle: Text(email),
          trailing: Wrap(
            spacing: 0,
            children: [
              TextButton.icon(
                onPressed: _busy ? null : () => _updateProfile(name, email),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Update'),
              ),
              TextButton.icon(
                onPressed: _busy ? null : _deleteAccount,
                style: TextButton.styleFrom(foregroundColor: _accentRed),
                icon: const Icon(Icons.delete_outline_rounded),
                label: const Text('Delete'),
              ),
            ],
          ),
        ),
        const Text(
          'Update changes your Firestore profile only. Your sign-in email is unchanged.',
          style: TextStyle(fontSize: 12, color: Color(0xFF697386)),
        ),
      ],
    );
  }
}

class AdminUsersScreen extends StatelessWidget {
  const AdminUsersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Registered students'),
        actions: [
          IconButton(
            tooltip: 'Create student account',
            onPressed: () => _openScreen(
              context,
              const RegistrationScreen(isAdmin: true, showOwnProfile: true),
            ),
            icon: const Icon(Icons.person_add_alt_1_outlined),
          ),
        ],
      ),
      body: const _RegisteredStudentsList(),
    );
  }
}

class _RegisteredStudentsList extends StatelessWidget {
  const _RegisteredStudentsList();

  @override
  Widget build(BuildContext context) {
    final users = FirebaseFirestore.instance.collection('users');
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: users.orderBy('createdAt', descending: true).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              _friendlyFirebaseError(snapshot.error!),
              style: const TextStyle(color: _accentRed),
            ),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final documents = snapshot.data!.docs;
        if (documents.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text('No registered students yet.'),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: documents.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final document = documents[index];
            final data = document.data();
            final name = data['name'] as String? ?? 'Unnamed student';
            final email = data['email'] as String? ?? 'No email';
            return Card(
              color: Colors.white,
              child: ListTile(
                contentPadding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFFE9ECF7),
                  foregroundColor: _navy,
                  child: Text(
                    name.isEmpty ? '?' : name.characters.first.toUpperCase(),
                  ),
                ),
                title: Text(name),
                subtitle: Text(email),
                trailing: Wrap(
                  spacing: 0,
                  children: [
                    IconButton(
                      tooltip: 'Update profile',
                      onPressed: () =>
                          _editUser(context, document.reference, name, email),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                    IconButton(
                      tooltip: 'Delete profile',
                      onPressed: () =>
                          _deleteUser(context, document.reference, name),
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: _accentRed,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

Future<void> _editOwnProfile(
  BuildContext context,
  DocumentReference<Map<String, dynamic>> reference,
  String name,
  String email,
) async {
  final updatedProfile = await showDialog<Map<String, String>>(
    context: context,
    builder: (_) => _EditUserDialog(name: name, email: email),
  );
  if (updatedProfile == null || !context.mounted) {
    return;
  }
  try {
    await reference.update(updatedProfile);
    if (context.mounted) {
      _showMessage(context, 'Your profile was updated.');
    }
  } on FirebaseException catch (error) {
    if (context.mounted) {
      _showMessage(context, _friendlyFirebaseError(error), isError: true);
    }
  }
}

Future<void> _deleteOwnAccount(
  BuildContext context,
  User user,
  DocumentReference<Map<String, dynamic>> reference,
) async {
  final email = user.email;
  if (email == null) {
    _showMessage(
      context,
      'This account has no email address to reauthenticate with.',
      isError: true,
    );
    return;
  }
  var password = await showDialog<String>(
    context: context,
    builder: (_) => _DeleteOwnAccountDialog(email: email),
  );
  if (password == null || !context.mounted) {
    return;
  }

  Map<String, dynamic>? profileBeforeDelete;
  var profileDeleted = false;
  try {
    try {
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: email, password: password),
      );
    } finally {
      password = '';
    }
    final profile = await reference.get();
    profileBeforeDelete = profile.data();
    if (profile.exists) {
      await reference.delete();
      profileDeleted = true;
    }
    await user.delete();
    if (!context.mounted) {
      return;
    }
    Navigator.of(context).pop();
    _showGlobalMessage('Your account and profile were deleted.');
  } on FirebaseAuthException catch (error) {
    final restoreMessage = profileDeleted && profileBeforeDelete != null
        ? await _restoreOwnProfile(reference, profileBeforeDelete, email)
        : null;
    if (context.mounted) {
      _showMessage(
        context,
        '${_friendlyFirebaseError(error)}${restoreMessage ?? ''}',
        isError: true,
      );
    }
  } on FirebaseException catch (error) {
    final restoreMessage = profileDeleted && profileBeforeDelete != null
        ? await _restoreOwnProfile(reference, profileBeforeDelete, email)
        : null;
    if (context.mounted) {
      _showMessage(
        context,
        '${_friendlyFirebaseError(error)}${restoreMessage ?? ''}',
        isError: true,
      );
    }
  }
}

Future<String?> _restoreOwnProfile(
  DocumentReference<Map<String, dynamic>> reference,
  Map<String, dynamic> profile,
  String authEmail,
) async {
  try {
    final restoredProfile = Map<String, dynamic>.from(profile)
      ..['email'] = authEmail;
    await reference.set(restoredProfile);
    final profileEmail = profile['email'];
    if (profileEmail is String && profileEmail != authEmail) {
      await reference.update({'email': profileEmail});
    }
    return null;
  } on FirebaseException catch (error) {
    return ' Your profile could not be restored: ${_friendlyFirebaseError(error)}';
  }
}

class _DeleteOwnAccountDialog extends StatefulWidget {
  const _DeleteOwnAccountDialog({required this.email});

  final String email;

  @override
  State<_DeleteOwnAccountDialog> createState() =>
      _DeleteOwnAccountDialogState();
}

class _DeleteOwnAccountDialogState extends State<_DeleteOwnAccountDialog> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Delete your account?'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'This permanently deletes your Firebase Authentication account and your profile for ${widget.email}.',
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _passwordController,
              obscureText: true,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Confirm your password',
              ),
              validator: (value) => value == null || value.isEmpty
                  ? 'Enter your password.'
                  : null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) {
              return;
            }
            Navigator.pop(context, _passwordController.text);
          },
          style: FilledButton.styleFrom(backgroundColor: _accentRed),
          child: const Text('Delete account'),
        ),
      ],
    );
  }
}

Future<void> _editUser(
  BuildContext context,
  DocumentReference<Map<String, dynamic>> reference,
  String name,
  String email,
) async {
  final updatedProfile = await showDialog<Map<String, String>>(
    context: context,
    builder: (_) => _EditUserDialog(name: name, email: email),
  );
  if (updatedProfile == null) {
    return;
  }
  if (!context.mounted) {
    return;
  }
  try {
    await reference.update(updatedProfile);
    if (!context.mounted) {
      return;
    }
    _showMessage(
      context,
      'Profile updated. The Firebase Authentication sign-in email is unchanged.',
    );
  } on FirebaseException catch (error) {
    if (context.mounted) {
      _showMessage(context, _friendlyFirebaseError(error), isError: true);
    }
  }
}

Future<void> _deleteUser(
  BuildContext context,
  DocumentReference<Map<String, dynamic>> reference,
  String name,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Delete profile?'),
      content: Text(
        'Remove $name from the Firestore users list? This does not delete their Firebase Authentication account.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          style: FilledButton.styleFrom(backgroundColor: _accentRed),
          child: const Text('Delete profile'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) {
    return;
  }
  try {
    await reference.delete();
    if (!context.mounted) {
      return;
    }
    _showMessage(context, 'Profile deleted from the Firestore users list.');
  } on FirebaseException catch (error) {
    if (context.mounted) {
      _showMessage(context, _friendlyFirebaseError(error), isError: true);
    }
  }
}

class _EditUserDialog extends StatefulWidget {
  const _EditUserDialog({required this.name, required this.email});

  final String name;
  final String email;

  @override
  State<_EditUserDialog> createState() => _EditUserDialogState();
}

class _EditUserDialogState extends State<_EditUserDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.name);
    _emailController = TextEditingController(text: widget.email);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Update profile'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Full name'),
                validator: (value) => _required(value, 'Enter a name.'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Profile email'),
                validator: _validateEmail,
              ),
              const SizedBox(height: 12),
              const Text(
                'This changes the Firestore profile only, not the user’s sign-in email.',
                style: TextStyle(fontSize: 12, color: Color(0xFF697386)),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) {
              return;
            }
            Navigator.pop(context, {
              'name': _nameController.text.trim(),
              'email': _emailController.text.trim(),
            });
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      child: FilledButton.icon(
        onPressed: isLoading ? null : onPressed,
        icon: isLoading
            ? const SizedBox(
                width: 19,
                height: 19,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Icon(icon ?? Icons.arrow_forward_rounded, size: 19),
        label: Text(
          label,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        style: FilledButton.styleFrom(
          backgroundColor: _navy,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}

class _FirebaseSetupScreen extends StatelessWidget {
  const _FirebaseSetupScreen({required this.error});

  final String error;

  @override
  Widget build(BuildContext context) {
    return _AuthPageFrame(
      title: 'Firebase setup required',
      description: 'The app could not connect to Firebase.',
      children: [
        Text(
          error,
          style: const TextStyle(
            color: Color(0xFF697386),
            fontSize: 14,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'For Chrome, register a Web app in Firebase Console and generate '
          'FlutterFire options for this project. Then restart the app.',
          style: TextStyle(color: Color(0xFF697386), fontSize: 14, height: 1.5),
        ),
      ],
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}

class _ProblemScreen extends StatelessWidget {
  const _ProblemScreen({
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String message;
  final String? actionLabel;
  final Future<void> Function()? onAction;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.info_outline, color: _navy, size: 42),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      color: _navy,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(message, textAlign: TextAlign.center),
                  if (actionLabel != null && onAction != null) ...[
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: () => onAction!(),
                      child: Text(actionLabel!),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

InputDecoration _fieldDecoration({
  required String label,
  required String hint,
  required IconData icon,
}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixIcon: Icon(icon, color: const Color(0xFF7B8496), size: 20),
  );
}

String? _required(String? value, String message) {
  if (value == null || value.trim().isEmpty) {
    return message;
  }
  return null;
}

String? _validateEmail(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) {
    return 'Enter your email address.';
  }
  final emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  if (!emailPattern.hasMatch(email)) {
    return 'Enter a valid email address.';
  }
  return null;
}

String? _validatePassword(String? value) {
  if (value == null || value.isEmpty) {
    return 'Enter a password.';
  }
  if (value.length < 8) {
    return 'Use at least 8 characters.';
  }
  return null;
}

String _friendlyFirebaseError(Object error) {
  if (error is FirebaseAuthException) {
    switch (error.code) {
      case 'email-already-in-use':
        return 'An account already exists for this email.';
      case 'weak-password':
        return 'Choose a stronger password.';
      case 'invalid-email':
        return 'Enter a valid email address.';
      case 'invalid-credential':
      case 'user-not-found':
      case 'wrong-password':
        return 'Email or password is incorrect.';
      case 'network-request-failed':
        return 'Network error. Check your connection and try again.';
      case 'too-many-requests':
        return 'Too many attempts. Wait a little and try again.';
      default:
        return error.message ?? 'Authentication failed. Please try again.';
    }
  }
  if (error is FirebaseException) {
    if (error.code == 'permission-denied') {
      return 'Permission denied. Check that the Firestore security rules are published and your account has access.';
    }
    return error.message ?? 'Firebase request failed. Please try again.';
  }
  return 'An unexpected error occurred. Please try again.';
}

void _openScreen(BuildContext context, Widget screen) {
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
}

Future<void> _signOut(BuildContext context) async {
  try {
    await FirebaseAuth.instance.signOut();
  } on FirebaseAuthException catch (error) {
    if (context.mounted) {
      _showMessage(context, _friendlyFirebaseError(error), isError: true);
    }
  }
}

void _showMessage(
  BuildContext context,
  String message, {
  bool isError = false,
}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? _accentRed : _navy,
      ),
    );
}

void _showGlobalMessage(String message) {
  _messengerKey.currentState
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: _navy,
      ),
    );
}
