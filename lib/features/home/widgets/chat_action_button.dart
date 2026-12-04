import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../chat/providers/chat_provider.dart';
import '../../connection/providers/connection_provider.dart';
import '../../chat/views/chat_page.dart';

/// App bar chat button with an unread-messages badge.
class ChatActionButton extends ConsumerWidget {
  const ChatActionButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isConnected = ref.watch(
      connectionProvider.select((s) => s.isConnected),
    );
    final unreadCount = ref.watch(chatProvider.select((s) => s.unreadCount));

    return Container(
      margin: const EdgeInsets.only(right: AppTheme.spacingSmall),
      decoration: BoxDecoration(
        color: AppTheme.cardWhite,
        shape: BoxShape.circle,
        boxShadow: [AppTheme.lightShadow],
      ),
      child: Badge(
        isLabelVisible: unreadCount > 0,
        label: Text('$unreadCount'),
        child: IconButton(
          onPressed:
              isConnected
                  ? () {
                    ref.read(chatProvider.notifier).clearUnreadCount();
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const ChatPage()),
                    );
                  }
                  : null,
          icon: Icon(
            Icons.chat_bubble_outline,
            color: isConnected ? AppTheme.textDark : AppTheme.gray300,
          ),
          tooltip: 'Chat',
        ),
      ),
    );
  }
}
