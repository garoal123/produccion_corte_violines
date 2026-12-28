import 'package:production_capture/models/capture_record.dart';
import 'package:production_capture/models/configuration.dart';

/// Datos de una orden y sus medidas específicas.
class OrderData {
  const OrderData({required this.formatId, required this.order, required this.values, required this.specification});

  /// Lo que se hereda de [r]: los campos de la sección donde va la orden y las
  /// medidas específicas. null si no tiene orden.
  static OrderData? of(CaptureFormat f, CaptureRecord r) {
    final orderField = f.orderField;
    if (orderField == null || r.value(orderField).trim().isEmpty) return null;
    final section = f.sections
        .where((s) => s.type == SectionType.fields && s.fields.any((x) => x.id == orderField))
        .firstOrNull;
    return OrderData(
      formatId: f.id,
      order: r.value(orderField),
      values: {for (final x in section?.fields ?? const <FormatField>[]) if (x.id != orderField) x.id: r.value(x.id)},
      specification: {...r.specification},
    );
  }

  OrderData.fromJson(this.formatId, this.order, Json j)
      : values = (j['values'] as Json).cast(),
        specification = (j['specification'] as Json).cast();

  Json toJson() => {'values': values, 'specification': specification};

  final String formatId;
  final String order;
  final Map<String, String> values;
  final Map<String, String> specification;
}

/// Órdenes que ya se capturaron en la tableta, para heredar sus datos en otro
/// turno y sin red.
class OrderMemory {
  OrderMemory([Iterable<OrderData> known = const [], this.onRemember]) {
    for (final o in known) {
      _orders[(o.formatId, o.order)] = o;
    }
  }

  final Map<(String, String), OrderData> _orders = {};
  final void Function(OrderData order)? onRemember;

  OrderData? find(CaptureFormat f, CaptureRecord r) =>
      f.orderField == null ? null : _orders[(f.id, r.value(f.orderField!))];

  void remember(CaptureFormat f, CaptureRecord r) {
    final data = OrderData.of(f, r);
    if (data == null) return;
    _orders[(f.id, data.order)] = data;
    onRemember?.call(data);
  }
}
