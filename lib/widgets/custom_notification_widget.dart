import 'package:flutter/material.dart';
import 'dart:async';

class CustomNotificationWidget extends StatefulWidget {
  final String title;
  final String message;
  final IconData? icon;
  final String? imageAsset;
  final Color backgroundColor;
  final Duration duration;
  final VoidCallback? onTap;
  final VoidCallback? onDismiss;

  const CustomNotificationWidget({
    super.key,
    required this.title,
    required this.message,
    this.icon,
    this.imageAsset,
    this.backgroundColor = const Color(0xFF4CAF50),
    this.duration = const Duration(seconds: 10),
    this.onTap,
    this.onDismiss,
  });

  @override
  State<CustomNotificationWidget> createState() =>
      _CustomNotificationWidgetState();
}

class _CustomNotificationWidgetState extends State<CustomNotificationWidget>
    with TickerProviderStateMixin {
  late AnimationController _slideController;
  late AnimationController _fadeController;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;
  Timer? _dismissTimer;

  @override
  void initState() {
    super.initState();

    // Initialize slide animation
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 250),
      vsync: this,
    );

    // Initialize fade animation
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );

    // Create slide animation (slide from top)
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -1), // Start from above screen
      end: Offset.zero, // End at normal position
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOutBack,
    ));

    // Create fade animation
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    ));

    // Start animations
    _slideController.forward();
    _fadeController.forward();

    // Auto dismiss after duration
    _dismissTimer = Timer(widget.duration, () {
      _dismiss();
    });
  }

  void _dismiss() {
    _dismissTimer?.cancel();
    _slideController.reverse();
    _fadeController.reverse().then((_) {
      widget.onDismiss?.call();
    });
  }

  @override
  void dispose() {
    _slideController.dispose();
    _fadeController.dispose();
    _dismissTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_slideController, _fadeController]),
      builder: (context, child) {
        return SlideTransition(
          position: _slideAnimation,
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: Align(
              alignment: Alignment.topCenter,
              child: Container(
                margin: EdgeInsets.only(
                  top: MediaQuery.of(context).padding.top + 8,
                ),
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.85,
                ),
                child: Material(
                  elevation: 2,
                  borderRadius: BorderRadius.circular(8),
                  color: Colors.transparent,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16 * MediaQuery.of(context).textScaleFactor,
                        vertical: 12 * MediaQuery.of(context).textScaleFactor,
                      ),
                      child: Row(
                        children: [
                          // Icon container
                          Container(
                            width: 24 * MediaQuery.of(context).textScaleFactor,
                            height: 24 * MediaQuery.of(context).textScaleFactor,
                            decoration: BoxDecoration(
                              color: widget.backgroundColor,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: widget.imageAsset != null
                                ? ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: Image.asset(
                                      widget.imageAsset!,
                                      width: 24 *
                                          MediaQuery.of(context)
                                              .textScaleFactor,
                                      height: 24 *
                                          MediaQuery.of(context)
                                              .textScaleFactor,
                                      fit: BoxFit.cover,
                                    ),
                                  )
                                : Icon(
                                    widget.icon ?? Icons.notifications,
                                    color: Colors.white,
                                    size: 14 *
                                        MediaQuery.of(context).textScaleFactor,
                                  ),
                          ),
                          SizedBox(
                              width:
                                  12 * MediaQuery.of(context).textScaleFactor),
                          // Content
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  widget.title,
                                  style: TextStyle(
                                    color: Colors.black,
                                    fontSize: 14 *
                                        MediaQuery.of(context).textScaleFactor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                SizedBox(
                                    height: 2 *
                                        MediaQuery.of(context).textScaleFactor),
                                Text(
                                  widget.message,
                                  style: TextStyle(
                                    color: Colors.black.withOpacity(0.7),
                                    fontSize: 12 *
                                        MediaQuery.of(context).textScaleFactor,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          // Time indicator
                          Text(
                            'now',
                            style: TextStyle(
                              color: Colors.black.withOpacity(0.5),
                              fontSize:
                                  11 * MediaQuery.of(context).textScaleFactor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// Helper class to show custom notifications
class CustomNotificationHelper {
  static OverlayEntry? _currentNotification;

  static void show({
    required BuildContext context,
    required String title,
    required String message,
    IconData? icon,
    String? imageAsset,
    Color backgroundColor = const Color(0xFF4CAF50),
    Duration duration = const Duration(seconds: 4),
    VoidCallback? onTap,
  }) {
    // Dismiss current notification if exists
    dismiss();

    // Create overlay entry
    _currentNotification = OverlayEntry(
      builder: (context) => CustomNotificationWidget(
        title: title,
        message: message,
        icon: icon,
        imageAsset: imageAsset,
        backgroundColor: backgroundColor,
        duration: duration,
        onTap: onTap,
        onDismiss: dismiss,
      ),
    );

    // Insert overlay
    Overlay.of(context).insert(_currentNotification!);
  }

  static void dismiss() {
    _currentNotification?.remove();
    _currentNotification = null;
  }
}
