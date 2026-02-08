import 'package:flutter/material.dart';

/// A widget that displays a loading indicator with an optional message.
/// 
/// Used throughout the app to indicate data loading operations.
/// Validates: Requirements 10.1, 10.2
class LoadingIndicator extends StatelessWidget {
  /// Optional message to display below the loading indicator
  final String? message;
  
  /// Whether to show a message if loading takes more than 3 seconds
  final bool showDelayMessage;
  
  /// Size of the circular progress indicator
  final double size;

  const LoadingIndicator({
    super.key,
    this.message,
    this.showDelayMessage = false,
    this.size = 40.0,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              strokeWidth: 3.0,
              valueColor: AlwaysStoppedAnimation<Color>(
                theme.colorScheme.primary,
              ),
            ),
          ),
          if (message != null || showDelayMessage) ...[
            const SizedBox(height: 16),
            _LoadingMessage(
              message: message,
              showDelayMessage: showDelayMessage,
            ),
          ],
        ],
      ),
    );
  }
}

/// Internal widget that handles the loading message with delay
class _LoadingMessage extends StatefulWidget {
  final String? message;
  final bool showDelayMessage;

  const _LoadingMessage({
    required this.message,
    required this.showDelayMessage,
  });

  @override
  State<_LoadingMessage> createState() => _LoadingMessageState();
}

class _LoadingMessageState extends State<_LoadingMessage> {
  bool _showDelayedMessage = false;

  @override
  void initState() {
    super.initState();
    
    // Show delay message after 3 seconds if enabled
    // Validates: Requirements 10.2
    if (widget.showDelayMessage) {
      Future.delayed(const Duration(seconds: 3), () {
        if (mounted) {
          setState(() {
            _showDelayedMessage = true;
          });
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    String? displayMessage = widget.message;
    
    // Show delayed message if no custom message and delay has passed
    if (displayMessage == null && _showDelayedMessage) {
      displayMessage = 'Загрузка занимает больше времени, чем обычно...';
    }
    
    if (displayMessage == null) {
      return const SizedBox.shrink();
    }
    
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32.0),
      child: Text(
        displayMessage,
        textAlign: TextAlign.center,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurface.withOpacity(0.7),
        ),
      ),
    );
  }
}

/// A compact loading indicator for inline use
class CompactLoadingIndicator extends StatelessWidget {
  final double size;
  final Color? color;

  const CompactLoadingIndicator({
    super.key,
    this.size = 20.0,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CircularProgressIndicator(
        strokeWidth: 2.0,
        valueColor: AlwaysStoppedAnimation<Color>(
          color ?? Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}
