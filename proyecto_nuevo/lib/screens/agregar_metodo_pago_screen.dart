import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/vynta_store.dart';

enum MetodoPago { tarjeta, transferencia }


const _datosTransferencia = {
  'Titular': 'Vynta S.A.',
  'Banco': 'Banco de ejemplo',
  'CBU': '0000000000000000000000',
  'Alias': 'vynta.pagos',
  'CUIT': '30-00000000-0',
};

class AgregarMetodoPagoScreen extends StatefulWidget {
  const AgregarMetodoPagoScreen({super.key});

  @override
  State<AgregarMetodoPagoScreen> createState() =>
      _AgregarMetodoPagoScreenState();
}

class _AgregarMetodoPagoScreenState extends State<AgregarMetodoPagoScreen> {
  MetodoPago _metodo = MetodoPago.tarjeta;

  void _terminar(Map<String, dynamic> datos) {
    Navigator.pop(context, datos);
  }

  Widget _formulario() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: _metodo == MetodoPago.tarjeta
          ? FormularioTarjeta(key: const ValueKey('tarjeta'), onGuardado: _terminar)
          : FormularioTransferencia(
              key: const ValueKey('transferencia'), onGuardado: _terminar),
    );
  }

  Widget _selectorAncho() {
    Widget opcion(MetodoPago m, IconData icono, String titulo, String sub) {
      return Card(
        color: _metodo == m
            ? Theme.of(context).colorScheme.primaryContainer
            : null,
        child: ListTile(
          leading: Icon(icono),
          title: Text(titulo),
          subtitle: Text(sub),
          selected: _metodo == m,
          onTap: () => setState(() => _metodo = m),
        ),
      );
    }

    return Column(
      children: [
        opcion(MetodoPago.tarjeta, Icons.credit_card, 'Tarjeta',
            'Crédito o débito'),
        opcion(MetodoPago.transferencia, Icons.account_balance,
            'Transferencia', 'CBU / alias'),
      ],
    );
  }

  Widget _selectorAngosto() {
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<MetodoPago>(
        segments: const [
          ButtonSegment(
            value: MetodoPago.tarjeta,
            icon: Icon(Icons.credit_card),
            label: Text('Tarjeta'),
          ),
          ButtonSegment(
            value: MetodoPago.transferencia,
            icon: Icon(Icons.account_balance),
            label: Text('Transferencia'),
          ),
        ],
        selected: {_metodo},
        onSelectionChanged: (s) => setState(() => _metodo = s.first),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Agregar método de pago')),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final ancho = constraints.maxWidth >= 800;

          if (ancho) {
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: 280, child: _selectorAncho()),
                      const SizedBox(width: 32),
                      Expanded(
                        child: SingleChildScrollView(child: _formulario()),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _selectorAngosto(),
                const SizedBox(height: 24),
                _formulario(),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ───────────────────────── TARJETA ─────────────────────────

class FormularioTarjeta extends StatefulWidget {
  final void Function(Map<String, dynamic>) onGuardado;
  const FormularioTarjeta({super.key, required this.onGuardado});

  @override
  State<FormularioTarjeta> createState() => _FormularioTarjetaState();
}

class _FormularioTarjetaState extends State<FormularioTarjeta> {
  final _formKey = GlobalKey<FormState>();
  final _titularCtrl = TextEditingController();
  final _numeroCtrl = TextEditingController();
  final _vencimientoCtrl = TextEditingController();
  final _cvvCtrl = TextEditingController();
  bool _guardando = false;

  @override
  void dispose() {
    _titularCtrl.dispose();
    _numeroCtrl.dispose();
    _vencimientoCtrl.dispose();
    _cvvCtrl.dispose();
    super.dispose();
  }

  bool _luhnValido(String numero) {
    int suma = 0;
    bool alternar = false;
    for (int i = numero.length - 1; i >= 0; i--) {
      int d = int.parse(numero[i]);
      if (alternar) {
        d *= 2;
        if (d > 9) d -= 9;
      }
      suma += d;
      alternar = !alternar;
    }
    return suma % 10 == 0;
  }

  String? _validarNumero(String? v) {
    final n = (v ?? '').replaceAll(' ', '');
    if (n.length < 13 || n.length > 19) return 'Número inválido';
    if (!_luhnValido(n)) return 'Número de tarjeta inválido';
    return null;
  }

  String? _validarVencimiento(String? v) {
    final partes = (v ?? '').split('/');
    if (partes.length != 2 || partes[1].length != 2) return 'Usá MM/AA';
    final mes = int.tryParse(partes[0]);
    final anio = int.tryParse(partes[1]);
    if (mes == null || anio == null || mes < 1 || mes > 12) {
      return 'Mes inválido';
    }
    final vence = DateTime(2000 + anio, mes + 1);
    if (!vence.isAfter(DateTime.now())) return 'Tarjeta vencida';
    return null;
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _guardando = true);

    final numero = _numeroCtrl.text.replaceAll(' ', '');

    // TODO: tokenizar con el SDK del proveedor de pagos (ej. Mercado Pago)
    // y enviar al backend SOLO el token + ultimos4 + vencimiento + marca.
    // Nunca enviar número completo ni CVV.
    final datos = <String, dynamic>{
      'tipo': 'TARJETA',
      'titular': _titularCtrl.text.trim(),
      'ultimos4': numero.substring(numero.length - 4),
      'vencimiento': _vencimientoCtrl.text,
      // 'token': tokenDelProveedor,
    };

    await Future.delayed(const Duration(seconds: 1)); // simula la llamada
    if (!mounted) return;
    setState(() => _guardando = false);

    final marca = numero.startsWith('4')
        ? 'Visa'
        : numero.startsWith('5')
            ? 'Mastercard'
            : numero.startsWith('3')
                ? 'Amex'
                : 'Tarjeta';
    VyntaStore.instance.addPaymentMethod(
      SavedCard(marca, numero.substring(numero.length - 4), _vencimientoCtrl.text),
    );

    widget.onGuardado(datos);
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          TextFormField(
            controller: _titularCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Titular de la tarjeta',
              border: OutlineInputBorder(),
            ),
            validator: (v) =>
                (v == null || v.trim().length < 3) ? 'Ingresá el nombre' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _numeroCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Número de tarjeta',
              prefixIcon: Icon(Icons.credit_card),
              border: OutlineInputBorder(),
            ),
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(19),
              _GruposDe4Formatter(),
            ],
            validator: _validarNumero,
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  controller: _vencimientoCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Vencimiento (MM/AA)',
                    border: OutlineInputBorder(),
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(4),
                    _VencimientoFormatter(),
                  ],
                  validator: _validarVencimiento,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: TextFormField(
                  controller: _cvvCtrl,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'CVV',
                    border: OutlineInputBorder(),
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(4),
                  ],
                  validator: (v) =>
                      (v == null || v.length < 3) ? 'CVV inválido' : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(
              onPressed: _guardando ? null : _guardar,
              child: _guardando
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Guardar tarjeta'),
            ),
          ),
        ],
      ),
    );
  }
}

// ──────────────────────── TRANSFERENCIA ────────────────────────

class FormularioTransferencia extends StatefulWidget {
  final void Function(Map<String, dynamic>) onGuardado;
  const FormularioTransferencia({super.key, required this.onGuardado});

  @override
  State<FormularioTransferencia> createState() =>
      _FormularioTransferenciaState();
}

class _FormularioTransferenciaState extends State<FormularioTransferencia> {
  final _referenciaCtrl = TextEditingController();
  bool _guardando = false;

  @override
  void dispose() {
    _referenciaCtrl.dispose();
    super.dispose();
  }

  Future<void> _copiar(String etiqueta, String valor) async {
    await Clipboard.setData(ClipboardData(text: valor));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$etiqueta copiado')),
    );
  }

  Future<void> _confirmar() async {
    setState(() => _guardando = true);

    // TODO: enviar al backend para que quede el pago "pendiente de verificación"
    final datos = <String, dynamic>{
      'tipo': 'TRANSFERENCIA',
      'referencia': _referenciaCtrl.text.trim(),
    };

    await Future.delayed(const Duration(seconds: 1)); // simula la llamada
    if (!mounted) return;
    setState(() => _guardando = false);
    widget.onGuardado(datos);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Transferí a esta cuenta',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: _datosTransferencia.entries.map((e) {
              return ListTile(
                dense: true,
                title: Text(e.key),
                subtitle: SelectableText(e.value),
                trailing: IconButton(
                  tooltip: 'Copiar ${e.key}',
                  icon: const Icon(Icons.copy),
                  onPressed: () => _copiar(e.key, e.value),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _referenciaCtrl,
          decoration: const InputDecoration(
            labelText: 'N.º de operación o comprobante (opcional)',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'El pago queda pendiente hasta que verifiquemos la transferencia.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: FilledButton(
            onPressed: _guardando ? null : _confirmar,
            child: _guardando
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Ya transferí'),
          ),
        ),
      ],
    );
  }
}

// ───────────────────────── FORMATTERS ─────────────────────────

class _GruposDe4Formatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final digitos = newValue.text.replaceAll(' ', '');
    final buffer = StringBuffer();
    for (int i = 0; i < digitos.length; i++) {
      if (i > 0 && i % 4 == 0) buffer.write(' ');
      buffer.write(digitos[i]);
    }
    final texto = buffer.toString();
    return TextEditingValue(
      text: texto,
      selection: TextSelection.collapsed(offset: texto.length),
    );
  }
}

class _VencimientoFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final d = newValue.text.replaceAll('/', '');
    final texto = d.length > 2 ? '${d.substring(0, 2)}/${d.substring(2)}' : d;
    return TextEditingValue(
      text: texto,
      selection: TextSelection.collapsed(offset: texto.length),
    );
  }
}