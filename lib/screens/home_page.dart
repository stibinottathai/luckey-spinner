import 'dart:math';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:luckey_spinner/database/database_helper.dart';
import 'package:luckey_spinner/screens/manage_participants_screen.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:in_app_update/in_app_update.dart';

class SpinnerWheelPage extends StatefulWidget {
  const SpinnerWheelPage({super.key});

  @override
  State<SpinnerWheelPage> createState() => _SpinnerWheelPageState();
}

class _SpinnerWheelPageState extends State<SpinnerWheelPage>
    with TickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  late AnimationController _headerController;
  late Animation<double> _headerSlideAnimation;
  late Animation<double> _headerFadeAnimation;
  bool _isSpinning = false;
  String? _winner;
  bool _isLoading = true;
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  String _currentDisplayName = '';
  int _spinDurationSeconds = 4; // Default duration
  List<FloatingBubble> _floatingBubbles = [];
  int _bubbleIdCounter = 0;

  List<String> participants = [];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: Duration(seconds: _spinDurationSeconds),
      vsync: this,
    );

    // Pulse animation for the spin button
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _pulseController.repeat(reverse: true);

    // Header slide-in animation
    _headerController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _headerSlideAnimation = Tween<double>(begin: -50, end: 0).animate(
      CurvedAnimation(parent: _headerController, curve: Curves.easeOutCubic),
    );
    _headerFadeAnimation = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _headerController, curve: Curves.easeIn));
    _headerController.forward();

    _loadParticipants();
    _checkForUpdate();
  }

  // Check for app updates from Play Store
  Future<void> _checkForUpdate() async {
    // Only check on Android
    if (!Platform.isAndroid) return;

    try {
      final updateInfo = await InAppUpdate.checkForUpdate();

      if (updateInfo.updateAvailability == UpdateAvailability.updateAvailable) {
        // Force immediate update (user cannot skip)
        if (updateInfo.immediateUpdateAllowed) {
          await InAppUpdate.performImmediateUpdate();
        } else if (updateInfo.flexibleUpdateAllowed) {
          // If immediate update is not allowed, try flexible update
          await InAppUpdate.startFlexibleUpdate();
          // Complete the update when downloaded
          await InAppUpdate.completeFlexibleUpdate();
        } else {
          // If Play Store update is not available, show custom dialog
          _showCustomUpdateDialog();
        }
      }
    } catch (e) {
      // Silently handle errors - don't disrupt user experience
      debugPrint('In-app update error: $e');
    }
  }

  void _showCustomUpdateDialog() {
    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => PopScope(
        canPop: false,
        child: Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.3),
                  blurRadius: 20,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Update Icon
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.system_update,
                    color: Colors.white,
                    size: 48,
                  ),
                ),
                const SizedBox(height: 24),

                // Title
                const Text(
                  'Update Required',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),

                // Message
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white.withOpacity(0.2)),
                  ),
                  child: const Text(
                    'A new version of Lucky Spinner Wheel is available. Please update to continue using the app.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white,
                      height: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Update Button
                Container(
                  width: double.infinity,
                  height: 50,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFF6B9D), Color(0xFFFFC837)],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ElevatedButton(
                    onPressed: () async {
                      // Open Play Store
                      final Uri url = Uri.parse(
                        'https://play.google.com/store/apps/details?id=com.example.luckey_spinner',
                      );
                      try {
                        if (await canLaunchUrl(url)) {
                          await launchUrl(
                            url,
                            mode: LaunchMode.externalApplication,
                          );
                        }
                      } catch (e) {
                        debugPrint('Could not launch Play Store: $e');
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.download, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'UPDATE NOW',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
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

  void _updateSpinDuration(int seconds) {
    setState(() {
      _spinDurationSeconds = seconds;
      _controller.duration = Duration(seconds: seconds);
    });
  }

  void _showSettingsDialog() {
    int tempDuration = _spinDurationSeconds;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Spinner Settings'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Spin Duration',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            StatefulBuilder(
              builder: (context, setDialogState) => Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '$tempDuration seconds',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF667EEA),
                        ),
                      ),
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove_circle_outline),
                            color: const Color(0xFFFF6B9D),
                            onPressed: tempDuration > 2
                                ? () {
                                    setDialogState(() {
                                      tempDuration--;
                                    });
                                  }
                                : null,
                          ),
                          IconButton(
                            icon: const Icon(Icons.add_circle_outline),
                            color: const Color(0xFF667EEA),
                            onPressed: tempDuration < 10
                                ? () {
                                    setDialogState(() {
                                      tempDuration++;
                                    });
                                  }
                                : null,
                          ),
                        ],
                      ),
                    ],
                  ),
                  Slider(
                    value: tempDuration.toDouble(),
                    min: 2,
                    max: 10,
                    divisions: 8,
                    activeColor: const Color(0xFF667EEA),
                    inactiveColor: const Color(0xFF667EEA).withOpacity(0.3),
                    label: '$tempDuration seconds',
                    onChanged: (value) {
                      setDialogState(() {
                        tempDuration = value.toInt();
                      });
                    },
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Adjust how long the spinner spins (2-10 seconds)',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              _updateSpinDuration(tempDuration);
              Navigator.pop(context);
              _showThemedPopup(
                title: 'Settings Saved!',
                message: 'Spin duration set to $tempDuration seconds',
                icon: Icons.settings_rounded,
                iconColor: Colors.white,
                isSuccess: true,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF667EEA),
              foregroundColor: Colors.white,
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showAboutDialog() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 20,
                spreadRadius: 5,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // App Icon
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 10,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: ClipOval(
                  child: Image.asset(
                    'assets/images/logo.png',
                    fit: BoxFit.cover,
                    width: 80,
                    height: 80,
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // App Name
              const Text(
                'Lucky Spinner Wheel',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),

              // Version
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Version 1.0.0',
                  style: TextStyle(fontSize: 14, color: Colors.white70),
                ),
              ),
              const SizedBox(height: 20),

              // Description
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withOpacity(0.2)),
                ),
                child: const Text(
                  'A fun and interactive spinner wheel app to randomly select winners from your list of participants. Perfect for giveaways, games, and decision making!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Developer info
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.code, color: Colors.white70, size: 16),
                  const SizedBox(width: 8),
                  const Text(
                    'Developed with ❤️',
                    style: TextStyle(fontSize: 12, color: Colors.white70),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Close Button
              Container(
                width: double.infinity,
                height: 48,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFF6B9D), Color(0xFFFFC837)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'CLOSE',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _rateApp() async {
    // Replace with your actual Play Store URL
    final Uri url = Uri.parse(
      'https://play.google.com/store/apps/details?id=com.example.luckey_spinner',
    );
    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      } else {
        if (mounted) {
          _showThemedPopup(
            title: 'Oops!',
            message: 'Could not open Play Store',
            icon: Icons.error_outline_rounded,
            iconColor: Colors.white,
            isSuccess: false,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        _showThemedPopup(
          title: 'Oops!',
          message: 'Could not open Play Store',
          icon: Icons.error_outline_rounded,
          iconColor: Colors.white,
          isSuccess: false,
        );
      }
    }
  }

  Future<void> _loadParticipants() async {
    setState(() => _isLoading = true);
    final participantList = await _dbHelper.getAllParticipants();
    setState(() {
      participants = participantList.map((p) => p.name).toList();
      _isLoading = false;
    });
  }

  // Beautiful themed popup dialog
  void _showThemedPopup({
    required String title,
    required String message,
    required IconData icon,
    required Color iconColor,
    bool isSuccess = true,
  }) {
    bool isDialogOpen = true;

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, animation, secondaryAnimation) {
        return Container();
      },
      transitionBuilder: (dialogContext, animation, secondaryAnimation, child) {
        final curvedAnimation = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutBack,
        );
        return ScaleTransition(
          scale: curvedAnimation,
          child: FadeTransition(
            opacity: animation,
            child: AlertDialog(
              backgroundColor: Colors.transparent,
              contentPadding: EdgeInsets.zero,
              content: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isSuccess
                        ? [const Color(0xFF667EEA), const Color(0xFF764BA2)]
                        : [const Color(0xFFFF6B6B), const Color(0xFFEE5A5A)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color:
                          (isSuccess
                                  ? const Color(0xFF667EEA)
                                  : const Color(0xFFFF6B6B))
                              .withOpacity(0.4),
                      blurRadius: 20,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Animated Icon
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.0, end: 1.0),
                      duration: const Duration(milliseconds: 400),
                      curve: Curves.elasticOut,
                      builder: (context, value, child) {
                        return Transform.scale(
                          scale: value,
                          child: Container(
                            width: 70,
                            height: 70,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(icon, color: iconColor, size: 40),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 20),
                    // Title
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    // Message
                    Text(
                      message,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white.withOpacity(0.9),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    // OK Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          isDialogOpen = false;
                          Navigator.pop(dialogContext);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: isSuccess
                              ? const Color(0xFF667EEA)
                              : const Color(0xFFFF6B6B),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        child: const Text(
                          'OK',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    ).then((_) {
      isDialogOpen = false;
    });

    // Auto dismiss after 2 seconds
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted && isDialogOpen) {
        Navigator.of(context, rootNavigator: true).pop();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _pulseController.dispose();
    _headerController.dispose();
    super.dispose();
  }

  void _spinWheel() {
    if (_isSpinning || participants.isEmpty) {
      if (participants.isEmpty) {
        _showThemedPopup(
          title: 'No Participants',
          message: 'Please add participants first',
          icon: Icons.people_outline_rounded,
          iconColor: Colors.white,
          isSuccess: false,
        );
      }
      return;
    }

    setState(() {
      _isSpinning = true;
      _winner = null;
    });

    // Start cycling through names
    _cycleThroughNames();

    // Generate random rotation (multiple full spins + random position)
    final random = Random();
    final extraRotations = 5 + random.nextInt(3); // 5-7 full rotations
    final randomStop = random.nextDouble(); // Random position 0-1
    final totalRotation = extraRotations + randomStop;

    _animation = Tween<double>(
      begin: 0,
      end: totalRotation * 2 * pi,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutQuart));

    _controller.reset();
    _controller.forward().then((_) {
      // Calculate winner based on final rotation
      final finalAngle = _animation.value % (2 * pi);
      final segmentAngle = 2 * pi / participants.length;
      final textOffset = 15 * pi / 180;
      final adjustedAngle = (finalAngle - textOffset) % (2 * pi);
      final winnerIndex =
          (adjustedAngle / segmentAngle).floor() % participants.length;

      setState(() {
        _isSpinning = false;
        _winner = participants[winnerIndex];
        _currentDisplayName = _winner!;
      });

      // Show winner dialog after a short delay
      Future.delayed(const Duration(milliseconds: 500), () {
        _showWinnerDialog();
      });
    });
  }

  void _showWinnerDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withOpacity(0.7),
      builder: (context) => Stack(
        children: [
          // Dialog content
          Dialog(
            backgroundColor: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.all(32),
              margin: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.5),
                    blurRadius: 30,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Celebration emoji
                  const Text('🎉', style: TextStyle(fontSize: 80)),
                  const SizedBox(height: 20),

                  // "Winner" label
                  const Text(
                    'WINNER',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white70,
                      letterSpacing: 3,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Winner name with gradient effect
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.3),
                        width: 2,
                      ),
                    ),
                    child: ShaderMask(
                      shaderCallback: (bounds) => const LinearGradient(
                        colors: [Color(0xFFFFFFFF), Color(0xFFFFC837)],
                      ).createShader(bounds),
                      child: Text(
                        _winner ?? '',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Confetti decoration
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildConfettiIcon('🎊'),
                      const SizedBox(width: 16),
                      _buildConfettiIcon('⭐'),
                      const SizedBox(width: 16),
                      _buildConfettiIcon('🎊'),
                    ],
                  ),
                  const SizedBox(height: 32),

                  // Close button
                  Container(
                    width: double.infinity,
                    height: 54,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFF6B9D), Color(0xFFFFC837)],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFFF6B9D).withOpacity(0.4),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                        setState(() {
                          _currentDisplayName = '';
                        });
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text(
                        'SPIN AGAIN',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Animated confetti/popper particles overlaying the dialog
          ...List.generate(30, (index) {
            final random = Random(index);
            final startX = random.nextDouble() * 300 - 150;
            final startY = 200.0; // Start from center (cracker position)
            final angle = (random.nextDouble() - 0.5) * pi; // Spread angle
            final velocity = 100 + random.nextDouble() * 100;
            final color = [
              const Color(0xFFFF6B9D),
              const Color(0xFFFFC837),
              const Color(0xFF00D4FF),
              const Color(0xFF7B68EE),
              const Color(0xFFFF6347),
              const Color(0xFF32CD32),
            ][random.nextInt(6)];

            return TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 1.0),
              duration: Duration(milliseconds: 800 + random.nextInt(400)),
              curve: Curves.easeOut,
              builder: (context, value, child) {
                // Explosive burst physics
                final distance = velocity * value;
                final currentX = startX + cos(angle) * distance;
                final currentY =
                    startY -
                    sin(angle) * distance * 0.8 +
                    (value * value * 200); // Gravity effect
                final rotation = value * 6 * pi;
                final opacity = (1 - value * 0.8).clamp(0.0, 1.0);
                final scale = 0.5 + value * 0.5;

                final isCircle = random.nextBool();

                return Positioned(
                  left: MediaQuery.of(context).size.width / 2 + currentX,
                  top: MediaQuery.of(context).size.height / 2 + currentY,
                  child: IgnorePointer(
                    child: Transform.scale(
                      scale: scale,
                      child: Transform.rotate(
                        angle: rotation,
                        child: Opacity(
                          opacity: opacity,
                          child: Container(
                            width: 8 + random.nextDouble() * 8,
                            height: 8 + random.nextDouble() * 8,
                            decoration: BoxDecoration(
                              color: color,
                              shape: isCircle
                                  ? BoxShape.circle
                                  : BoxShape.rectangle,
                              borderRadius: isCircle
                                  ? null
                                  : BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          }),
        ],
      ),
    );
  }

  Widget _buildConfettiIcon(String emoji) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        shape: BoxShape.circle,
      ),
      child: Text(emoji, style: const TextStyle(fontSize: 24)),
    );
  }

  void _cycleThroughNames() {
    if (!_isSpinning || participants.isEmpty) return;

    final random = Random();
    final newName = participants[random.nextInt(participants.length)];

    // Add a new floating bubble with gravity physics
    setState(() {
      _currentDisplayName = newName;
      _floatingBubbles.add(
        FloatingBubble(
          id: _bubbleIdCounter++,
          name: newName,
          startTime: DateTime.now(),
          color: [
            const Color(0xFFFF6B9D),
            const Color(0xFFFFC837),
            const Color(0xFF00D4FF),
            const Color(0xFF7B68EE),
            const Color(0xFFFF6347),
            const Color(0xFF32CD32),
            const Color(0xFFFF69B4),
            const Color(0xFF40E0D0),
          ][random.nextInt(8)],
          xOffset: (random.nextDouble() - 0.5) * 100,
          initialVelocity:
              180 +
              random.nextDouble() * 80, // Random upward velocity (180-260)
          horizontalVelocity:
              (random.nextDouble() - 0.5) * 40, // Slight horizontal drift
        ),
      );

      // Remove old bubbles (older than 2.5 seconds for full gravity arc)
      _floatingBubbles.removeWhere(
        (bubble) =>
            DateTime.now().difference(bubble.startTime).inMilliseconds > 2500,
      );
    });

    Future.delayed(const Duration(milliseconds: 200), () {
      if (_isSpinning) {
        _cycleThroughNames();
      } else {
        // Clear bubbles when spinning stops
        setState(() {
          _floatingBubbles.clear();
        });
      }
    });
  }

  PopupMenuItem<String> _buildMenuItem({
    required IconData icon,
    required String title,
    required String value,
    required Color iconColor,
  }) {
    return PopupMenuItem<String>(
      value: value,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [iconColor, iconColor.withOpacity(0.7)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 12),
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Color(0xFF333333),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = Colors.white;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? [const Color(0xFF1A1A2E), const Color(0xFF16213E)]
                : [const Color(0xFF667EEA), const Color(0xFF764BA2)],
          ),
        ),
        child: Column(
          children: [
            // Header with slide-in animation
            SafeArea(
              bottom: false,
              child: AnimatedBuilder(
                animation: _headerController,
                builder: (context, child) {
                  return Transform.translate(
                    offset: Offset(0, _headerSlideAnimation.value),
                    child: Opacity(
                      opacity: _headerFadeAnimation.value,
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Row(
                          children: [
                            // Menu Button
                            PopupMenuButton<String>(
                              icon: Icon(Icons.menu, color: textColor),
                              tooltip: 'Menu',
                              color: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 8,
                              offset: const Offset(0, 50),
                              itemBuilder: (context) => [
                                _buildMenuItem(
                                  icon: Icons.settings,
                                  title: 'Settings',
                                  value: 'settings',
                                  iconColor: const Color(0xFF667EEA),
                                ),
                                const PopupMenuDivider(height: 1),
                                _buildMenuItem(
                                  icon: Icons.info_outline,
                                  title: 'About',
                                  value: 'about',
                                  iconColor: const Color(0xFF764BA2),
                                ),
                                const PopupMenuDivider(height: 1),
                                _buildMenuItem(
                                  icon: Icons.star_rate,
                                  title: 'Rate Us',
                                  value: 'rate',
                                  iconColor: const Color(0xFFFFC837),
                                ),
                              ],
                              onSelected: (value) {
                                switch (value) {
                                  case 'settings':
                                    _showSettingsDialog();
                                    break;
                                  case 'about':
                                    _showAboutDialog();
                                    break;
                                  case 'rate':
                                    _rateApp();
                                    break;
                                }
                              },
                            ),
                            Expanded(
                              child: Text(
                                'Lucky Spinner Wheel',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: textColor,
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 48,
                              height: 48,
                              child: IconButton(
                                icon: Icon(
                                  Icons.edit_square,
                                  color: _isSpinning
                                      ? textColor.withOpacity(0.4)
                                      : textColor,
                                ),
                                onPressed: _isSpinning
                                    ? null
                                    : () async {
                                        final result = await Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                const ManageParticipantsScreen(),
                                          ),
                                        );
                                        if (result == true) {
                                          _loadParticipants();
                                        }
                                      },
                                tooltip: 'Manage Participants',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // Main content
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : Column(
                      children: [
                        // Spinner Wheel at top with indicator
                        Padding(
                          padding: const EdgeInsets.all(20.0),
                          child: SizedBox(
                            width: 300,
                            height: 340, // Extra height for indicator
                            child: AnimatedBuilder(
                              animation: _controller,
                              builder: (context, child) {
                                return Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    // Fixed Indicator at the top
                                    Positioned(
                                      top: 0,
                                      child: Container(
                                        width: 40,
                                        height: 50,
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [
                                              Color(0xFFD4AF37), // Gold
                                              Color(0xFFB8860B), // Dark Gold
                                            ],
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: const Color(
                                                0xFFD4AF37,
                                              ).withOpacity(0.5),
                                              blurRadius: 10,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        child: CustomPaint(
                                          painter: IndicatorPainter(),
                                        ),
                                      ),
                                    ),

                                    // Wheel positioned below indicator
                                    Positioned(
                                      top: 40,
                                      child: SizedBox(
                                        width: 300,
                                        height: 300,
                                        child: Stack(
                                          alignment: Alignment.center,
                                          children: [
                                            // Rotating wheel
                                            Transform.rotate(
                                              angle: _isSpinning
                                                  ? _animation.value
                                                  : 0,
                                              child: SpinnerWheel(
                                                rotation: _isSpinning
                                                    ? _animation.value
                                                    : 0,
                                              ),
                                            ),

                                            // Center display - shows image or winner name (placed before bubbles so bubbles appear on top)
                                            Container(
                                              width: 80,
                                              height: 80,
                                              decoration: BoxDecoration(
                                                color: Colors.white,
                                                shape: BoxShape.circle,
                                                border: Border.all(
                                                  color: const Color(
                                                    0xFFD4AF37,
                                                  ),
                                                  width: 3,
                                                ),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: Colors.black
                                                        .withOpacity(0.3),
                                                    blurRadius: 15,
                                                    spreadRadius: 2,
                                                  ),
                                                ],
                                              ),
                                              child: ClipOval(
                                                child:
                                                    _isSpinning ||
                                                        _currentDisplayName
                                                            .isEmpty
                                                    ? Image.asset(
                                                        'assets/images/logo.png',
                                                        fit: BoxFit.cover,
                                                        width: 80,
                                                        height: 80,
                                                      )
                                                    : Center(
                                                        child: Padding(
                                                          padding:
                                                              const EdgeInsets.all(
                                                                6.0,
                                                              ),
                                                          child: Text(
                                                            _currentDisplayName,
                                                            textAlign: TextAlign
                                                                .center,
                                                            style: TextStyle(
                                                              fontSize:
                                                                  _currentDisplayName
                                                                          .length >
                                                                      10
                                                                  ? 10
                                                                  : 12,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                              color:
                                                                  const Color(
                                                                    0xFF1E3A5F,
                                                                  ),
                                                            ),
                                                            maxLines: 2,
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                          ),
                                                        ),
                                                      ),
                                              ),
                                            ),

                                            // Floating bubbles with names - gravity effect (rise up and fall down)
                                            if (_isSpinning)
                                              ...(_floatingBubbles.map((
                                                bubble,
                                              ) {
                                                final elapsed = DateTime.now()
                                                    .difference(
                                                      bubble.startTime,
                                                    )
                                                    .inMilliseconds;
                                                final time =
                                                    elapsed /
                                                    1000.0; // Convert to seconds

                                                // Gravity physics: y = v0*t - 0.5*g*t^2
                                                // v0 = initial velocity (upward), g = gravity constant
                                                const gravity =
                                                    350.0; // Gravity acceleration
                                                final yDisplacement =
                                                    bubble.initialVelocity *
                                                        time -
                                                    0.5 * gravity * time * time;

                                                // Horizontal movement with slight drift
                                                final xDisplacement =
                                                    bubble.xOffset +
                                                    (bubble.horizontalVelocity *
                                                        time);

                                                // Start from center, move based on physics
                                                final yOffset =
                                                    -yDisplacement; // Negative because y increases downward

                                                // Scale: larger at peak, smaller at start and end
                                                final peakTime =
                                                    bubble.initialVelocity /
                                                    gravity;
                                                final normalizedTime =
                                                    (time / (peakTime * 2))
                                                        .clamp(0.0, 1.0);
                                                final scale =
                                                    0.6 +
                                                    0.6 *
                                                        sin(
                                                          normalizedTime * pi,
                                                        ); // 0.6 to 1.2

                                                // Opacity: fade out as it falls
                                                final progress =
                                                    (elapsed / 2500).clamp(
                                                      0.0,
                                                      1.0,
                                                    );
                                                final opacity = progress < 0.7
                                                    ? 1.0
                                                    : (1 -
                                                              ((progress -
                                                                      0.7) /
                                                                  0.3))
                                                          .clamp(0.0, 1.0);

                                                // Rotation based on movement
                                                final rotation =
                                                    time *
                                                    bubble.horizontalVelocity *
                                                    0.02;

                                                return Positioned(
                                                  left:
                                                      150 + xDisplacement - 50,
                                                  top: 150 + yOffset,
                                                  child: Opacity(
                                                    opacity: opacity,
                                                    child: Transform.scale(
                                                      scale: scale.clamp(
                                                        0.4,
                                                        1.3,
                                                      ),
                                                      child: Transform.rotate(
                                                        angle: rotation,
                                                        child: Container(
                                                          padding:
                                                              const EdgeInsets.symmetric(
                                                                horizontal: 14,
                                                                vertical: 8,
                                                              ),
                                                          decoration: BoxDecoration(
                                                            gradient: LinearGradient(
                                                              colors: [
                                                                bubble.color,
                                                                bubble.color
                                                                    .withOpacity(
                                                                      0.8,
                                                                    ),
                                                              ],
                                                              begin: Alignment
                                                                  .topLeft,
                                                              end: Alignment
                                                                  .bottomRight,
                                                            ),
                                                            borderRadius:
                                                                BorderRadius.circular(
                                                                  20,
                                                                ),
                                                            boxShadow: [
                                                              BoxShadow(
                                                                color: bubble
                                                                    .color
                                                                    .withOpacity(
                                                                      0.5,
                                                                    ),
                                                                blurRadius: 10,
                                                                spreadRadius: 2,
                                                              ),
                                                            ],
                                                          ),
                                                          child: Text(
                                                            bubble.name.length >
                                                                    10
                                                                ? '${bubble.name.substring(0, 10)}...'
                                                                : bubble.name,
                                                            style:
                                                                const TextStyle(
                                                                  color: Colors
                                                                      .white,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .bold,
                                                                  fontSize: 14,
                                                                ),
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                );
                                              })),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                        ),

                        const SizedBox(height: 20),

                        // Spin Button with pulse animation
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: AnimatedBuilder(
                            animation: _pulseController,
                            builder: (context, child) {
                              return Transform.scale(
                                scale: _isSpinning
                                    ? 1.0
                                    : _pulseAnimation.value,
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: _isSpinning
                                        ? []
                                        : [
                                            BoxShadow(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .primary
                                                  .withValues(
                                                    alpha:
                                                        0.4 *
                                                        _pulseAnimation.value,
                                                  ),
                                              blurRadius:
                                                  20 * _pulseAnimation.value,
                                              spreadRadius: 2,
                                            ),
                                          ],
                                  ),
                                  child: SizedBox(
                                    width: double.infinity,
                                    height: 56,
                                    child: ElevatedButton(
                                      onPressed: _isSpinning
                                          ? null
                                          : _spinWheel,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Theme.of(
                                          context,
                                        ).colorScheme.primary,
                                        foregroundColor: Colors.black,
                                        disabledBackgroundColor: Theme.of(
                                          context,
                                        ).colorScheme.primary.withOpacity(0.5),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        elevation: 8,
                                        shadowColor: Colors.black26,
                                      ),
                                      child: Text(
                                        _isSpinning ? 'SPINNING...' : 'SPIN',
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 1,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),

                        const SizedBox(height: 20),

                        // Participants list - only show if there are participants
                        if (participants.isNotEmpty)
                          Expanded(
                            child: AnimatedBuilder(
                              animation: _controller,
                              builder: (context, child) {
                                return Container(
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                  ),
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.3),
                                      width: 2,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Participants (${participants.length})',
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),

                                      // const SizedBox(height: 12),
                                      Expanded(
                                        child: ListView.builder(
                                          //physics: const BouncingScrollPhysics(),
                                          itemCount: participants.length,
                                          itemBuilder: (context, index) {
                                            // Highlight the name currently shown in center display
                                            final isHighlighted =
                                                _isSpinning &&
                                                _currentDisplayName
                                                    .isNotEmpty &&
                                                participants[index] ==
                                                    _currentDisplayName;

                                            return AnimatedContainer(
                                              duration: const Duration(
                                                milliseconds: 100,
                                              ),
                                              margin: const EdgeInsets.only(
                                                bottom: 8,
                                              ),
                                              padding: const EdgeInsets.all(12),
                                              decoration: BoxDecoration(
                                                gradient: isHighlighted
                                                    ? const LinearGradient(
                                                        colors: [
                                                          Color(0xFFFF6B9D),
                                                          Color(0xFFFFC837),
                                                        ],
                                                      )
                                                    : null,
                                                color: isHighlighted
                                                    ? null
                                                    : Colors.white.withOpacity(
                                                        0.1,
                                                      ),
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                                border: Border.all(
                                                  color: isHighlighted
                                                      ? Colors.white
                                                      : Colors.white
                                                            .withOpacity(0.2),
                                                  width: isHighlighted ? 2 : 1,
                                                ),
                                              ),
                                              child: Row(
                                                children: [
                                                  Container(
                                                    width: 32,
                                                    height: 32,
                                                    decoration: BoxDecoration(
                                                      color: isHighlighted
                                                          ? Colors.white
                                                          : const Color(
                                                              0xFFFF6B9D,
                                                            ),
                                                      shape: BoxShape.circle,
                                                    ),
                                                    child: Center(
                                                      child: Text(
                                                        '${index + 1}',
                                                        style: TextStyle(
                                                          color: isHighlighted
                                                              ? const Color(
                                                                  0xFFFF6B9D,
                                                                )
                                                              : Colors.white,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                          fontSize: 14,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 12),
                                                  Expanded(
                                                    child: Text(
                                                      participants[index],
                                                      style: TextStyle(
                                                        color: Colors.white,
                                                        fontSize: 16,
                                                        fontWeight:
                                                            isHighlighted
                                                            ? FontWeight.bold
                                                            : FontWeight.normal,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),

                        const SizedBox(height: 20),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class SpinnerWheel extends StatelessWidget {
  final double rotation;

  const SpinnerWheel({super.key, this.rotation = 0});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: const Color(0xFFD4AF37),
          width: 6,
        ), // Gold border
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E3A5F).withOpacity(0.5),
            blurRadius: 25,
            spreadRadius: 5,
          ),
        ],
      ),
      child: ClipOval(
        child: Stack(
          children: [
            // Background gradient with professional colors
            Container(
              decoration: const BoxDecoration(
                gradient: SweepGradient(
                  center: Alignment.center,
                  colors: [
                    Color(0xFF1E3A5F),
                    Color(0xFF2E5077),
                    Color(0xFF3D7EAA),
                    Color(0xFF4A90B8),
                    Color(0xFF3D7EAA),
                    Color(0xFF2E5077),
                    Color(0xFF1E3A5F),
                  ],
                ),
              ),
            ),
            // Radial overlay for depth
            Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [
                    Colors.white.withOpacity(0.15),
                    Colors.transparent,
                    Colors.black.withOpacity(0.2),
                  ],
                  stops: const [0.0, 0.5, 1.0],
                ),
              ),
            ),
            // Inner ring accent
            Center(
              child: Container(
                width: 220,
                height: 220,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFFD4AF37).withOpacity(0.4),
                    width: 2,
                  ),
                ),
              ),
            ),
            // Middle ring
            Center(
              child: Container(
                width: 160,
                height: 160,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFFD4AF37).withOpacity(0.3),
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Floating bubble data class with gravity physics
class FloatingBubble {
  final int id;
  final String name;
  final DateTime startTime;
  final Color color;
  final double xOffset;
  final double initialVelocity; // Initial upward velocity
  final double horizontalVelocity; // Slight horizontal drift

  FloatingBubble({
    required this.id,
    required this.name,
    required this.startTime,
    required this.color,
    required this.xOffset,
    required this.initialVelocity,
    required this.horizontalVelocity,
  });
}

// Custom painter for the indicator arrow
class IndicatorPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    // Draw arrow pointing down
    final path = Path()
      ..moveTo(size.width / 2, size.height)
      ..lineTo(size.width * 0.2, size.height * 0.6)
      ..lineTo(size.width * 0.8, size.height * 0.6)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
