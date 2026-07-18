import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/socket_client.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../home/home_screen.dart';
import 'order_confirmation_screen.dart';

class LobbyScreen extends ConsumerStatefulWidget {
  const LobbyScreen({super.key});

  @override
  ConsumerState<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends ConsumerState<LobbyScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _leaveSession() {
    final session = ref.read(sessionProvider);
    final participantId = ref.read(currentParticipantIdProvider);
    if (session != null && participantId != null) {
      ref.read(socketClientProvider).leaveSession(session.id, participantId);
    }
    ref.read(socketClientProvider).disconnect();
    ref.read(sessionProvider.notifier).clear();
    ref.read(currentParticipantIdProvider.notifier).state = null;
    ref.read(cartProvider.notifier).clear();
    ref.read(participantsProvider.notifier).clear();
    ref.read(stockProvider.notifier).clear();

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    final participantId = ref.watch(currentParticipantIdProvider);
    final theme = Theme.of(context);

    // Watch for successful order placement
    ref.listen<String?>(orderPlacementProvider, (prev, next) {
      if (next != null) {
        // Reset order placement provider
        ref.read(orderPlacementProvider.notifier).state = null;
        
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => OrderConfirmationScreen(
              orderId: next,
              isSolo: false,
            ),
          ),
        );
      }
    });

    // Watch socket error state
    ref.listen<String?>(socketErrorProvider, (prev, next) {
      if (next != null) {
        ref.read(socketErrorProvider.notifier).state = null;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    });

    if (session == null || participantId == null) {
      return const Scaffold(body: Center(child: Text('Session data missing.')));
    }

    final participants = ref.watch(participantsProvider);
    final cart = ref.watch(cartProvider);

    final selfParticipant = participants.firstWhere(
      (p) => p.id == participantId,
      orElse: () => Participant(id: participantId, sessionId: session.id, displayName: '', isHost: false, isReady: false, isConnected: true),
    );

    // Host checking
    final isSelfHost = selfParticipant.isHost;

    // Place order validations
    final everyoneReady = participants.every((p) => p.isReady);
    final cartEmpty = cart.isEmpty;
    final canPlaceOrder = everyoneReady && !cartEmpty;

    // Tooltip wait description
    String waitReason = '';
    if (cartEmpty) {
      waitReason = 'Add items to cart first';
    } else if (!everyoneReady) {
      final unreadyNames = participants.where((p) => !p.isReady).map((p) => p.displayName).join(', ');
      waitReason = 'Waiting for: $unreadyNames';
    }

    return Scaffold(
      appBar: AppBar(
        title: Column(
          children: [
            Text('Room: ${session.joinCode}', style: const TextStyle(fontWeight: FontWeight.bold)),
            Text(
              isSelfHost ? 'You are the Host' : 'Collaborator Group',
              style: TextStyle(fontSize: 12, color: theme.colorScheme.primary),
            ),
          ],
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Back to Home',
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        actions: [
          // Connection status indicator
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: Icon(
              ref.watch(socketConnectedProvider) ? Icons.wifi_rounded : Icons.wifi_off_rounded,
              color: ref.watch(socketConnectedProvider) ? Colors.greenAccent : Colors.redAccent,
            ),
          ),
          // Leave/Disband session button
          IconButton(
            icon: const Icon(Icons.exit_to_app_rounded, color: Colors.redAccent),
            tooltip: 'Leave Session',
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Leave Session?'),
                  content: const Text('Leaving will clear your cart items and remove you from the group ordering session.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                    TextButton(
                      onPressed: () {
                        Navigator.pop(context);
                        _leaveSession();
                      },
                      child: const Text('Leave', style: TextStyle(color: Colors.redAccent)),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: theme.colorScheme.primary,
          labelColor: Colors.white,
          unselectedLabelColor: theme.colorScheme.onSurface.withOpacity(0.5),
          tabs: [
            const Tab(text: 'Catalog'),
            const Tab(text: 'Shared Cart'),
            Tab(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Group ('),
                  const ParticipantCountText(),
                  const Text(')'),
                ],
              ),
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          const CatalogTab(),
          const SharedCartTab(),
          const GroupTab(),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceVariant.withOpacity(0.5),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Ready Toggle Switch
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'My Ready Status',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  Switch(
                    value: selfParticipant.isReady,
                    activeColor: theme.colorScheme.primary,
                    onChanged: (val) {
                      ref.read(socketClientProvider).setReady(session.id, participantId, val);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Place order (host gate) or display waiting status (collaborator)
              if (isSelfHost) ...[
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: canPlaceOrder ? theme.colorScheme.primary : Colors.grey[800],
                    foregroundColor: canPlaceOrder ? theme.colorScheme.onPrimary : Colors.white24,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: canPlaceOrder
                      ? () {
                          ref.read(socketClientProvider).placeOrder(session.id, participantId);
                        }
                      : null,
                  child: const Text('Place Group Order', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ),
                if (!canPlaceOrder) ...[
                  const SizedBox(height: 6),
                  Text(
                    waitReason,
                    style: TextStyle(color: Colors.redAccent[100], fontSize: 12, fontWeight: FontWeight.w500),
                    textAlign: TextAlign.center,
                  ),
                ]
              ] else ...[
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: selfParticipant.isReady ? Colors.greenAccent.withOpacity(0.1) : Colors.amberAccent.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    selfParticipant.isReady
                        ? 'You are Ready! Waiting for Host to submit order.'
                        : 'Toggle Ready when you are done adding items.',
                    style: TextStyle(
                      color: selfParticipant.isReady ? Colors.greenAccent : Colors.amberAccent,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// Helper to pass participant counts to TabBar tab
class ParticipantCountText extends ConsumerWidget {
  const ParticipantCountText({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(participantsProvider.select((p) => p.length));
    return Text('$count');
  }
}

// Tab 1: Product Catalog View
class CatalogTab extends ConsumerWidget {
  const CatalogTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsAsync = ref.watch(productsFutureProvider);
    return productsAsync.when(
      data: (products) {
        if (products.isEmpty) {
          return const Center(child: Text('No products available.'));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: products.length,
          itemBuilder: (context, index) {
            final product = products[index];
            return CatalogProductTile(product: product);
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, stack) => Center(child: Text('Failed to load menu: $err')),
    );
  }
}

// Narrow-scoped Catalog product tile
class CatalogProductTile extends ConsumerWidget {
  final Product product;

  const CatalogProductTile({super.key, required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final sessionId = ref.read(sessionProvider)!.id;
    final participantId = ref.read(currentParticipantIdProvider)!;

    // Narrow watch of available stock
    final availableStock = ref.watch(stockProvider.select((s) => s[product.id] ?? product.totalStock));

    // Narrow watch of only my cart quantity for this product
    final myCartQty = ref.watch(cartProvider.select((cart) => cart
        .where((item) => item.productId == product.id && item.participantId == participantId)
        .fold<int>(0, (sum, item) => sum + item.quantity)));

    final isOutOfStock = availableStock <= 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: theme.colorScheme.outlineVariant.withOpacity(0.1)),
      ),
      color: theme.colorScheme.surface.withOpacity(0.4),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: product.imageUrl != null
                  ? Image.network(
                      product.imageUrl!,
                      width: 80,
                      height: 80,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => _buildPlaceholder(theme),
                    )
                  : _buildPlaceholder(theme),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
                  const SizedBox(height: 4),
                  Text('\$${product.price.toStringAsFixed(2)}',
                      style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: isOutOfStock ? Colors.redAccent.withOpacity(0.1) : Colors.greenAccent.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      isOutOfStock ? 'Out of Stock' : '$availableStock left',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: isOutOfStock ? Colors.redAccent : Colors.greenAccent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (isOutOfStock)
              const SizedBox()
            else if (myCartQty == 0)
              IconButton(
                style: IconButton.styleFrom(
                  backgroundColor: theme.colorScheme.primaryContainer.withOpacity(0.2),
                  foregroundColor: theme.colorScheme.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.add_shopping_cart_rounded),
                onPressed: () {
                  ref.read(socketClientProvider).addItem(sessionId, participantId, product.id, 1);
                },
              )
            else
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove_circle_outline_rounded),
                    onPressed: () {
                      final item = ref.read(cartProvider).firstWhere(
                            (c) => c.productId == product.id && c.participantId == participantId,
                          );
                      ref.read(socketClientProvider).updateQuantity(sessionId, participantId, item.id, item.quantity - 1);
                    },
                  ),
                  Text('$myCartQty', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline_rounded),
                    onPressed: () {
                      if (availableStock > 0) {
                        final item = ref.read(cartProvider).firstWhere(
                              (c) => c.productId == product.id && c.participantId == participantId,
                            );
                        ref.read(socketClientProvider).updateQuantity(sessionId, participantId, item.id, item.quantity + 1);
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Cannot add more, stock limit reached!'), duration: Duration(seconds: 1)),
                        );
                      }
                    },
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceholder(ThemeData theme) {
    return Container(
      width: 80,
      height: 80,
      color: theme.colorScheme.primaryContainer.withOpacity(0.2),
      child: Icon(Icons.fastfood_rounded, size: 28, color: theme.colorScheme.primary),
    );
  }
}

// Tab 2: Shared Cart Tab
class SharedCartTab extends ConsumerWidget {
  const SharedCartTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartItemIds = ref.watch(cartProvider.select((cart) => cart.map((item) => item.id).toList()));
    final productsAsync = ref.watch(productsFutureProvider);
    final theme = Theme.of(context);

    if (cartItemIds.isEmpty) {
      return const Center(child: Text('No items in the group cart yet.'));
    }

    return productsAsync.when(
      data: (products) {
        final cart = ref.read(cartProvider);
        final total = cart.fold<double>(0.0, (sum, item) {
          final prod = products.firstWhere((p) => p.id == item.productId,
              orElse: () => const Product(id: '', name: '', price: 0.0, totalStock: 0));
          return sum + (prod.price * item.quantity);
        });

        return Column(
          children: [
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: cartItemIds.length,
                itemBuilder: (context, index) {
                  return CartItemTile(
                    cartItemId: cartItemIds[index],
                    products: products,
                  );
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.all(20),
              color: theme.colorScheme.surfaceVariant.withOpacity(0.3),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Group Total', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  Text(
                    '\$${total.toStringAsFixed(2)}',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: theme.colorScheme.primary),
                  ),
                ],
              ),
            ),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, stack) => const Center(child: Text('Failed to load pricing details.')),
    );
  }
}

// Narrow-scoped Cart Item Tile
class CartItemTile extends ConsumerWidget {
  final String cartItemId;
  final List<Product> products;

  const CartItemTile({super.key, required this.cartItemId, required this.products});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final sessionId = ref.read(sessionProvider)!.id;
    final currentUserId = ref.read(currentParticipantIdProvider)!;

    // Narrow select of only this specific cart item's updates
    final cartItem = ref.watch(cartProvider.select((cart) => cart.firstWhere((item) => item.id == cartItemId)));

    final product = products.firstWhere(
      (p) => p.id == cartItem.productId,
      orElse: () => const Product(id: '', name: 'Unknown Product', price: 0.0, totalStock: 0),
    );

    final availableStock = ref.watch(stockProvider.select((s) => s[product.id] ?? product.totalStock));

    final isMine = cartItem.participantId == currentUserId;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: theme.colorScheme.surface.withOpacity(0.3),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isMine ? theme.colorScheme.primary.withOpacity(0.3) : theme.colorScheme.outlineVariant.withOpacity(0.1),
        ),
      ),
      child: ListTile(
        title: Text(product.name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('\$${product.price.toStringAsFixed(2)} x ${cartItem.quantity}'),
            const SizedBox(height: 4),
            // User attribution tag
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: isMine ? theme.colorScheme.primary.withOpacity(0.1) : theme.colorScheme.secondary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                isMine ? 'Added by You' : 'Added by ${cartItem.addedByName}',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: isMine ? theme.colorScheme.primary : theme.colorScheme.secondary,
                ),
              ),
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '\$${(product.price * cartItem.quantity).toStringAsFixed(2)}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(width: 8),
            // Only allow mutation on my own added cart items
            if (isMine) ...[
              IconButton(
                icon: const Icon(Icons.remove_circle_outline_rounded, size: 20),
                onPressed: () {
                  ref.read(socketClientProvider).updateQuantity(sessionId, currentUserId, cartItem.id, cartItem.quantity - 1);
                },
              ),
              IconButton(
                icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
                onPressed: () {
                  if (availableStock > 0) {
                    ref.read(socketClientProvider).updateQuantity(sessionId, currentUserId, cartItem.id, cartItem.quantity + 1);
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Cannot add more, stock limit reached!'), duration: Duration(seconds: 1)),
                    );
                  }
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// Tab 3: Group Participants Status Tab
class GroupTab extends ConsumerWidget {
  const GroupTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final participants = ref.watch(participantsProvider);
    final theme = Theme.of(context);

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: participants.length,
      itemBuilder: (context, index) {
        final participant = participants[index];
        final isOnline = participant.isConnected;

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          color: theme.colorScheme.surface.withOpacity(0.3),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: ListTile(
            leading: Stack(
              children: [
                CircleAvatar(
                  backgroundColor: theme.colorScheme.primaryContainer,
                  child: Text(participant.displayName.isNotEmpty ? participant.displayName[0].toUpperCase() : 'P'),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: isOnline ? Colors.greenAccent : Colors.grey,
                      shape: BoxShape.circle,
                      border: Border.all(color: theme.colorScheme.surface, width: 2),
                    ),
                  ),
                ),
              ],
            ),
            title: Row(
              children: [
                Text(participant.displayName, style: const TextStyle(fontWeight: FontWeight.bold)),
                if (participant.isHost) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'Host',
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: theme.colorScheme.primary),
                    ),
                  ),
                ],
              ],
            ),
            subtitle: Text(isOnline ? 'Online' : 'Disconnected (Grace Period)'),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: participant.isReady ? Colors.greenAccent.withOpacity(0.1) : Colors.grey.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                participant.isReady ? 'Ready' : 'Browsing',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: participant.isReady ? Colors.greenAccent : Colors.grey,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
