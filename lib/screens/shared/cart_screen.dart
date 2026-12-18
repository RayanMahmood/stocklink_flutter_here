import 'package:material_ui/material_ui.dart';
import '../../widgets/stocklink_icon_tile.dart';
import 'package:provider/provider.dart';

import '../../theme/app_theme.dart';
import '../../models/cart_item.dart';
import '../../providers/cart_provider.dart';
import '../../providers/session_provider.dart';
import '../../services/order_service.dart';
import 'location_picker_screen.dart';
import '../../core/delivery_location.dart';
import '../../models/location_result.dart';

class CartScreen extends StatefulWidget {
  final VoidCallback? onBack;
  final ValueChanged<bool>? onPlaceOrderSuccess;

  const CartScreen({
    super.key,
    this.onBack,
    this.onPlaceOrderSuccess,
  });

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final OrderService _orderService = OrderService();

  String _fulfillmentMethod = 'Delivery';
  bool _isPlacingOrder = false;
  double? _selectedLat;
  double? _selectedLng;
  String _deliveryCity = '';

  // Delivery charge updated from Rs. 2500 to Rs. 250.
  static const double _deliveryFee = 250.0;

  // --------------------------------------------------
  // CHECKOUT FORM
  // --------------------------------------------------

  void _showOrderFulfillmentForm(CartProvider cart) {
    final buyer = context.read<SessionProvider>().profile;
    final savedAddress = buyer?.address.trim() ?? '';
    final savedPin = savedAddress.isEmpty
        ? null
        : deliveryPoint(buyer?.latitude, buyer?.longitude);
    _selectedLat = savedPin?.latitude;
    _selectedLng = savedPin?.longitude;
    _deliveryCity = buyer?.city.trim() ?? '';
    final destinationController = TextEditingController(text: savedAddress);
    final cityController = TextEditingController(text: _deliveryCity);

    String selectedPaymentMethod = 'Cash on Delivery';

    final subtotal = cart.subtotal;
    final deliveryFee = _fulfillmentMethod == 'Delivery' ? _deliveryFee : 0.0;
    final grandTotal = subtotal + deliveryFee;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppTheme.border,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    Text('Checkout',
                        style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 6),
                    const Text(
                        'Review your details before confirming the order.',
                        style: TextStyle(color: AppTheme.textMuted)),
                    const SizedBox(height: 20),

                    const Text(
                      'Delivery address',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: AppTheme.navy),
                    ),
                    TextField(
                      controller: destinationController,
                      onChanged: (_) {
                        _selectedLat = null;
                        _selectedLng = null;
                      },
                      decoration: AppTheme.inputDecoration(
                        hintText: 'Enter full delivery destination address',
                        prefixIcon: const Icon(
                          Icons.location_on_outlined,
                          color: AppTheme.blue,
                        ),
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.map_rounded,
                              color: AppTheme.blue),
                          tooltip: 'Pick delivery location',
                          onPressed: () async {
                            final result = await Navigator.push<LocationResult>(
                              context,
                              MaterialPageRoute(
                                builder: (_) => LocationPickerScreen(
                                  initialLatitude: _selectedLat,
                                  initialLongitude: _selectedLng,
                                  initialAddress: destinationController.text,
                                  initialCity: cityController.text,
                                ),
                              ),
                            );
                            if (result != null && mounted) {
                              _selectedLat = result.latitude;
                              _selectedLng = result.longitude;
                              destinationController.text = result.address;
                              if (result.city.trim().isNotEmpty) {
                                cityController.text = result.city;
                              }
                              _deliveryCity = cityController.text.trim();
                            }
                          },
                        ),
                      ),
                    ),

                    const SizedBox(height: 22),

                    if (_fulfillmentMethod == 'Delivery')
                      TextField(
                        controller: cityController,
                        onChanged: (value) {
                          _deliveryCity = value.trim();
                          _selectedLat = null;
                          _selectedLng = null;
                        },
                        decoration:
                            AppTheme.inputDecoration(hintText: 'Delivery city'),
                      ),
                    const SizedBox(height: 12),

                    // Payment method
                    const Text(
                      'Payment Method',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.navy,
                      ),
                    ),

                    const SizedBox(height: 12),

                    Container(
                      decoration: AppTheme.cardDecoration(),
                      child: RadioGroup<String>(
                        groupValue: selectedPaymentMethod,
                        onChanged: (value) {
                          if (value != null) {
                            setSheetState(() => selectedPaymentMethod = value);
                          }
                        },
                        child: const Column(
                          children: [
                            RadioListTile<String>(
                              value: 'Cash on Delivery',
                              activeColor: AppTheme.blue,
                              title: Text(
                                'Cash on Delivery',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                  color: AppTheme.navy,
                                ),
                              ),
                              secondary: Icon(
                                Icons.payments_outlined,
                                color: AppTheme.blue,
                              ),
                            ),
                            Divider(
                              height: 1,
                              indent: 16,
                              endIndent: 16,
                            ),
                            RadioListTile<String>(
                              value: 'Online Payment',
                              activeColor: AppTheme.blue,
                              title: Text(
                                'Online Payment',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                  color: AppTheme.navy,
                                ),
                              ),
                              secondary: Icon(
                                Icons.account_balance_outlined,
                                color: AppTheme.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 22),

                    // Total
                    OverflowBar(
                      alignment: MainAxisAlignment.spaceBetween,
                      spacing: 8,
                      children: [
                        const Text(
                          'Total',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.navy,
                          ),
                        ),
                        FittedBox(
                          child: Text(
                            'Rs ${grandTotal.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.navy,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Place order
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.blue,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () {
                          final dest = destinationController.text.trim();

                          if (_fulfillmentMethod == 'Delivery' &&
                              (dest.isEmpty || _deliveryCity.isEmpty)) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Enter a delivery address and city.',
                                ),
                                backgroundColor: AppTheme.error,
                              ),
                            );
                            return;
                          }

                          Navigator.pop(sheetContext);

                          _showOrderConfirmationDialog(
                            cart,
                            destination: dest.isNotEmpty
                                ? dest
                                : 'Depot Pickup (${buyer?.city ?? "Islamabad"})',
                          );
                        },
                        child: const Text(
                          'Place Order',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),
                  ],
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      destinationController.dispose();
    });
  }

  // --------------------------------------------------
  // CHECKOUT STEPPER
  // --------------------------------------------------

  // --------------------------------------------------
  // ORDER CONFIRMATION
  // --------------------------------------------------

  void _showOrderConfirmationDialog(
    CartProvider cart, {
    required String destination,
  }) {
    final subtotal = cart.subtotal;

    final deliveryFee = _fulfillmentMethod == 'Delivery' ? _deliveryFee : 0.0;

    final grandTotal = subtotal + deliveryFee;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: const Row(
            children: [
              Icon(
                Icons.help_outline_rounded,
                color: AppTheme.blue,
                size: 28,
              ),
              SizedBox(width: 10),
              Text(
                'Confirm Order',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.navy,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Are you sure you want to place this order?',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.navy,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Fulfillment: $_fulfillmentMethod',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.blue,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Destination / Location: $destination',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppTheme.textMuted,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Total Payable: Rs ${grandTotal.toStringAsFixed(0)}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.blue,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _fulfillmentMethod == 'Delivery'
                    ? 'StockLink will assign a verified transporter and launch live tracking immediately.'
                    : 'Your order will be prepared for depot self-pickup upon notification.',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppTheme.textMuted,
                  height: 1.4,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text(
                'Cancel',
                style: TextStyle(
                  color: AppTheme.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.success,
                minimumSize: const Size(130, 42),
              ),
              onPressed: () async {
                Navigator.pop(dialogContext);
                await _placeOrder(cart, destination);
              },
              child: const Text(
                'Yes, Confirm Order',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // --------------------------------------------------
  // PLACE ORDER IN FIREBASE
  // --------------------------------------------------

  Future<void> _placeOrder(
    CartProvider cart,
    String destination,
  ) async {
    final buyer = context.read<SessionProvider>().profile;

    if (buyer == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please sign in before placing an order.',
          ),
        ),
      );
      return;
    }

    setState(() => _isPlacingOrder = true);

    try {
      await _orderService.createOrdersForCart(
        buyer: buyer,
        items: cart.items,
        fulfillment: _fulfillmentMethod == 'Delivery' ? 'delivery' : 'pickup',
        deliveryChargePerOrder:
            _fulfillmentMethod == 'Delivery' ? _deliveryFee : 0.0,
        deliveryAddress: destination,
        deliveryCity:
            _fulfillmentMethod == 'Delivery' ? _deliveryCity : buyer.city,
        deliveryLatitude: _selectedLat,
        deliveryLongitude: _selectedLng,
      );

      if (!mounted) return;

      cart.clear();

      if (widget.onPlaceOrderSuccess != null) {
        widget.onPlaceOrderSuccess!(_fulfillmentMethod == 'Delivery');
      } else if (widget.onBack != null) {
        widget.onBack!();
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Order placed successfully to marketplace & database!',
          ),
          backgroundColor: AppTheme.success,
        ),
      );
    } catch (e, stackTrace) {
      debugPrint('Order placement error: $e\n$stackTrace');

      if (!mounted) return;

      String displayError = '';

      try {
        final code = (e as dynamic).code?.toString();
        final message = (e as dynamic).message?.toString();

        if (code != null || message != null) {
          displayError =
              'Firebase [${code ?? "error"}]: ${message ?? e.toString()}';
        }
      } catch (_) {}

      if (displayError.isEmpty) {
        displayError = e
            .toString()
            .replaceAll('Exception: ', '')
            .replaceAll('StateError: ', '')
            .replaceAll('Error: ', '');
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Order Error: $displayError'),
          backgroundColor: AppTheme.error,
          duration: const Duration(seconds: 8),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isPlacingOrder = false);
      }
    }
  }

  // --------------------------------------------------
  // PRODUCT CART ITEM
  // --------------------------------------------------

  Widget _buildCartItem(
    CartItem item,
    CartProvider cart,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 12,
      ),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Color(0xFFEFF2F7),
            width: 1,
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Product image / emoji
          Container(
            width: 52,
            height: 58,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5FA),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                item.product.emoji,
                style: const TextStyle(fontSize: 30),
              ),
            ),
          ),

          const SizedBox(width: 12),

          // Product information
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.product.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.navy,
                  ),
                ),

                const SizedBox(height: 3),

                Text(
                  'Rs ${item.product.price.toStringAsFixed(0)}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.navy,
                  ),
                ),

                const SizedBox(height: 7),

                // Quantity controls
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _quantityButton(
                      icon: Icons.remove,
                      onTap: () {
                        cart.setQuantity(
                          item.product.id,
                          item.quantity - 1,
                        );
                      },
                    ),
                    Container(
                      constraints:
                          const BoxConstraints(minWidth: 36, minHeight: 26),
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5FA),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${item.quantity}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: AppTheme.navy,
                        ),
                      ),
                    ),
                    _quantityButton(
                      icon: Icons.add,
                      onTap: () {
                        cart.setQuantity(
                          item.product.id,
                          item.quantity + 1,
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // Delete button
          IconButton(
            tooltip: 'Remove ${item.product.title}',
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: Color(0xFF52647D),
              size: 21,
            ),
            onPressed: () {
              cart.remove(item.product.id);

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Removed "${item.product.title}" from cart.',
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _quantityButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return IconButton(
      onPressed: onTap,
      tooltip: icon == Icons.remove ? 'Decrease quantity' : 'Increase quantity',
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      padding: EdgeInsets.zero,
      icon: Icon(
        icon,
        size: 17,
        color: AppTheme.navy,
      ),
    );
  }

  // --------------------------------------------------
  // DELIVERY OPTION
  // --------------------------------------------------

  Widget _buildDeliveryOption({
    required String title,
    required String subtitle,
    required String value,
    required String price,
    required IconData icon,
  }) {
    final selected = _fulfillmentMethod == value;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        setState(() {
          _fulfillmentMethod = value;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 9,
        ),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFE7F4F1) : Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(
              selected ? Icons.check_circle_rounded : icon,
              color: selected ? AppTheme.blue : AppTheme.textMuted,
              size: 19,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.navy,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              price,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: selected ? AppTheme.blue : AppTheme.textMuted,
              ),
            ),
            if (selected && value == 'Delivery') ...[
              const SizedBox(width: 5),
              const Icon(
                Icons.chevron_right_rounded,
                size: 19,
                color: AppTheme.blue,
              ),
            ],
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------
  // CLEAR CART
  // --------------------------------------------------

  void _showClearCartDialog(CartProvider cart) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Clear Cart'),
          content: const Text(
            'Are you sure you want to remove all items from your cart?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                cart.clear();
                Navigator.pop(dialogContext);

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Cart cleared.'),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.error,
              ),
              child: const Text(
                'Clear All',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );
  }

  // --------------------------------------------------
  // MAIN SCREEN
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();

    final subtotal = cart.subtotal;

    final deliveryFee = _fulfillmentMethod == 'Delivery' ? _deliveryFee : 0.0;

    final grandTotal = subtotal + deliveryFee;

    // Group products by seller.
    final sellerGroups = <String, List<CartItem>>{};
    final sellerNames = <String, String>{};

    for (final item in cart.items) {
      final sellerId = item.product.sellerId;

      sellerGroups.putIfAbsent(sellerId, () => []).add(item);

      sellerNames[sellerId] = item.product.sellerName.isNotEmpty
          ? item.product.sellerName
          : 'Supplier';
    }

    return Scaffold(
      backgroundColor: AppTheme.background,

      // ------------------------------------------------
      // APP BAR
      // ------------------------------------------------

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: StockLinkScreenTitle('My Cart (${cart.count})',
            icon: Icons.shopping_cart_rounded),
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_rounded,
            color: AppTheme.navy,
            size: 20,
          ),
          onPressed: widget.onBack ??
              () {
                if (Navigator.canPop(context)) {
                  Navigator.pop(context);
                }
              },
        ),
        actions: [
          if (!cart.isEmpty)
            TextButton(
              onPressed: () => _showClearCartDialog(cart),
              child: const Text(
                'Clear',
                style: TextStyle(
                  color: AppTheme.blue,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),

      // ------------------------------------------------
      // BODY
      // ------------------------------------------------

      body: SafeArea(
        child: cart.isEmpty
            ? _buildEmptyCart()
            : Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(
                        16,
                        12,
                        16,
                        12,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Product items card
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: 0.035,
                                  ),
                                  blurRadius: 12,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                ...cart.items.map(
                                  (item) => _buildCartItem(
                                    item,
                                    cart,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 12),

                          // Multi-seller information
                          if (sellerGroups.length > 1) ...[
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE7F4F1),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFFB7DFD9),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.store_rounded,
                                    color: AppTheme.blue,
                                    size: 19,
                                  ),
                                  const SizedBox(width: 9),
                                  Expanded(
                                    child: Text(
                                      'Multi-Seller Order: ${sellerGroups.length} separate seller orders will be generated automatically.',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: AppTheme.blue,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],

                          // Seller breakdown
                          if (sellerGroups.length > 1) ...[
                            const Text(
                              'Seller Breakdown',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                color: AppTheme.navy,
                              ),
                            ),
                            const SizedBox(height: 8),
                            ...sellerGroups.entries.map((group) {
                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.business_rounded,
                                      size: 18,
                                      color: AppTheme.blue,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        sellerNames[group.key]!,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                          color: AppTheme.navy,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '${group.value.length} item(s)',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppTheme.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],

                          const SizedBox(height: 8),

                          // Delivery option section
                          const Text(
                            'Delivery Option',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.navy,
                            ),
                          ),

                          const SizedBox(height: 8),

                          Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(17),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: 0.035,
                                  ),
                                  blurRadius: 12,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                _buildDeliveryOption(
                                  title: 'Courier delivery',
                                  subtitle: 'To your address',
                                  value: 'Delivery',
                                  price:
                                      'Rs. ${_deliveryFee.toStringAsFixed(0)}',
                                  icon: Icons.local_shipping_outlined,
                                ),
                                const SizedBox(height: 8),
                                _buildDeliveryOption(
                                  title: 'Pickup',
                                  subtitle: 'Collect from supplier',
                                  value: 'Self-Pickup',
                                  price: 'Free',
                                  icon: Icons.storefront_outlined,
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 12),

                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: AppTheme.cardDecoration(),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text('Order summary',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium),
                                const SizedBox(height: 12),
                                OverflowBar(
                                  alignment: MainAxisAlignment.spaceBetween,
                                  spacing: 8,
                                  overflowSpacing: 6,
                                  children: [
                                    const Text(
                                      'Subtotal',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.textMuted,
                                      ),
                                    ),
                                    Text(
                                      'Rs. ${subtotal.toStringAsFixed(0)}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.navy,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 7),
                                OverflowBar(
                                  alignment: MainAxisAlignment.spaceBetween,
                                  spacing: 8,
                                  overflowSpacing: 6,
                                  children: [
                                    Text(
                                      _fulfillmentMethod == 'Delivery'
                                          ? 'Delivery fee'
                                          : 'Self Pickup',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.textMuted,
                                      ),
                                    ),
                                    Text(
                                      _fulfillmentMethod == 'Delivery'
                                          ? 'Rs. ${_deliveryFee.toStringAsFixed(0)}'
                                          : 'Free',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.navy,
                                      ),
                                    ),
                                  ],
                                ),
                                const Divider(height: 20),
                                OverflowBar(
                                  alignment: MainAxisAlignment.spaceBetween,
                                  spacing: 8,
                                  overflowSpacing: 6,
                                  children: [
                                    const Text(
                                      'Total',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w900,
                                        color: AppTheme.navy,
                                      ),
                                    ),
                                    Text(
                                      'Rs. ${grandTotal.toStringAsFixed(0)}',
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w900,
                                        color: AppTheme.navy,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // --------------------------------------
                  // BOTTOM CHECKOUT BUTTON
                  // --------------------------------------

                  Container(
                    padding: const EdgeInsets.fromLTRB(
                      16,
                      10,
                      16,
                      12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 12,
                          offset: const Offset(0, -3),
                        ),
                      ],
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.blue,
                          disabledBackgroundColor:
                              AppTheme.blue.withValues(alpha: 0.5),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        onPressed: _isPlacingOrder
                            ? null
                            : () => _showOrderFulfillmentForm(cart),
                        child: _isPlacingOrder
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Continue to checkout',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  // --------------------------------------------------
  // EMPTY CART
  // --------------------------------------------------

  Widget _buildEmptyCart() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.shopping_cart_outlined,
              size: 70,
              color: AppTheme.textMuted,
            ),
            const SizedBox(height: 16),
            const Text(
              'Your cart is empty',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: AppTheme.navy,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Browse the wholesale catalog and add hardware components to your order.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.textMuted,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 22),
            ElevatedButton.icon(
              onPressed: widget.onBack,
              icon: const Icon(Icons.storefront_rounded),
              label: const Text('Explore Catalog'),
            ),
          ],
        ),
      ),
    );
  }
}
