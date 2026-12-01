import 'package:flutter/material.dart';
import '../core/vynta_colors.dart';
import '../core/vynta_store.dart';
import '../core/api_client.dart';
import '../core/accessibility_colors.dart';
import '../core/accessibility_controller.dart';
import '../widgets/app_frame.dart';
import '../widgets/build_footer.dart';

class PurchasesScreen extends StatefulWidget {
  const PurchasesScreen({super.key});

  @override
  State<PurchasesScreen> createState() => _PurchasesScreenState();
}

class _PurchasesScreenState extends State<PurchasesScreen> {
  List<Purchase> _purchases = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  // Trae los pedidos del comprador desde el backend.
  Future<void> _load() async {
    final store = VyntaStore.instance;
    final userId = store.userId;

    if (userId == null) {
      setState(() {
        _error = 'Iniciá sesión para ver tus compras';
        _loading = false;
      });
      return;
    }

    try {
      final tipos = await ApiClient.get('/api/tipos-pago') as List<dynamic>;
      final tipoNombre = <int, String>{
        for (final t in tipos)
          ((t as Map<String, dynamic>)['id'] as num).toInt():
              t['nombre'] as String,
      };

      final pedidos =
          await ApiClient.get('/api/pedidos/comprador/$userId') as List<dynamic>;

      final nombres = <int, String>{}; // cache de nombres de productos
      final result = <Purchase>[];

      for (final p in pedidos) {
        final m = p as Map<String, dynamic>;
        final id = (m['id'] as num).toInt();

        final items =
            await ApiClient.get('/api/pedidos/$id/items') as List<dynamic>;

        final lista = <PurchaseItem>[];
        for (final it in items) {
          final im = it as Map<String, dynamic>;
          final productoId = (im['productoId'] as num).toInt();
          final cantidad = (im['cantidad'] as num).toInt();
          final unitario = (im['precioUnitario'] as num).toInt();

          if (!nombres.containsKey(productoId)) {
            try {
              final prod = await ApiClient.get('/api/productos/$productoId')
                  as Map<String, dynamic>;
              nombres[productoId] = prod['nombre'] as String;
            } catch (_) {
              nombres[productoId] = 'Producto #$productoId';
            }
          }

          lista.add(
            PurchaseItem(
              nombres[productoId]!,
              cantidad,
              store.formatPrice(unitario * cantidad),
            ),
          );
        }

        result.add(
          Purchase(
            orderId: id,
            total: store.formatPrice((m['total'] as num).toInt()),
            method: tipoNombre[(m['tipoPagoId'] as num?)?.toInt()] ?? 'Otro',
            date: DateTime.tryParse(m['creadoEn'] as String? ?? '') ??
                DateTime.now(),
            items: lista,
            status: (m['estado'] as String?) ?? '',
          ),
        );
      }

      // La compra más reciente primero.
      result.sort((a, b) => b.date.compareTo(a.date));

      if (!mounted) return;
      setState(() {
        _purchases = result;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'No se pudieron cargar tus compras';
        _loading = false;
      });
    }
  }

  String _fecha(DateTime d) {
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    final hh = d.hour.toString().padLeft(2, '0');
    final mi = d.minute.toString().padLeft(2, '0');
    return '$dd/$mm/${d.year} $hh:$mi';
  }

  String _estado(String s) {
    switch (s) {
      case 'PENDIENTE':
        return 'Pendiente';
      case 'PAGADO':
        return 'Pagado';
      case 'ENVIADO':
        return 'Enviado';
      case 'ENTREGADO':
        return 'Entregado';
      case 'CANCELADO':
        return 'Cancelado';
      default:
        return s;
    }
  }

  @override
  Widget build(BuildContext context) {
    final fontScale = AccessibilityScope.of(context).fontScale;
    final backgroundColor = AccessibilityColors.background(context);
    final textColor = AccessibilityColors.text(context);

    Widget cuerpo;
    if (_loading) {
      cuerpo = const Center(child: CircularProgressIndicator());
    } else if (_error != null) {
      cuerpo = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _error!,
              style: TextStyle(fontSize: 14 * fontScale, color: textColor),
            ),
            TextButton(
              onPressed: () {
                setState(() {
                  _loading = true;
                  _error = null;
                });
                _load();
              },
              child: const Text('Reintentar'),
            ),
          ],
        ),
      );
    } else if (_purchases.isEmpty) {
      cuerpo = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.shopping_bag_outlined,
              size: 72,
              color: VyntaColors.contentGrey,
            ),
            const SizedBox(height: 16),
            Text(
              'Todavía no hiciste compras',
              style: TextStyle(
                fontSize: 17 * fontScale,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
          ],
        ),
      );
    } else {
      cuerpo = RefreshIndicator(
        onRefresh: _load,
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(14),
          itemCount: _purchases.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (_, i) => _purchaseCard(_purchases[i], fontScale),
        ),
      );
    }

    return Scaffold(
      backgroundColor: backgroundColor,
      body: AppFrame(
        color: backgroundColor,
        maxWidth: 900,
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(4, 8, 18, 8),
              color: VyntaColors.navTeal,
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.arrow_back,
                      color: VyntaColors.cardWhite,
                    ),
                  ),
                  const Expanded(
                    child: Text(
                      'Mis compras',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: VyntaColors.cardWhite,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(child: cuerpo),
            const Padding(
              padding: EdgeInsets.only(bottom: 4),
              child: BuildFooter(color: Colors.black45),
            ),
          ],
        ),
      ),
    );
  }

  Widget _purchaseCard(Purchase p, double fontScale) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: VyntaColors.cardWhite,
        borderRadius: BorderRadius.circular(VyntaColors.radius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Pedido #${p.orderId}',
                style: TextStyle(
                  fontSize: 15 * fontScale,
                  fontWeight: FontWeight.bold,
                  color: VyntaColors.brandPurple,
                ),
              ),
              Flexible(
                child: Text(
                  _fecha(p.date),
                  style: TextStyle(fontSize: 12 * fontScale, color: Colors.grey),
                ),
              ),
            ],
          ),
          if (p.status.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Estado: ${_estado(p.status)}',
              style: TextStyle(
                fontSize: 12 * fontScale,
                fontWeight: FontWeight.w600,
                color: VyntaColors.ink,
              ),
            ),
          ],
          const Divider(height: 20),
          ...p.items.map(
            (it) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${it.quantity}× ${it.name}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13 * fontScale,
                        color: VyntaColors.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    it.price,
                    style: TextStyle(
                      fontSize: 13 * fontScale,
                      color: VyntaColors.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'Pagado con ${p.method}',
                  style: TextStyle(fontSize: 12 * fontScale, color: Colors.grey),
                ),
              ),
              Text(
                p.total,
                style: TextStyle(
                  fontSize: 16 * fontScale,
                  fontWeight: FontWeight.bold,
                  color: VyntaColors.ink,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}