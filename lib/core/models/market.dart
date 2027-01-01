import 'dart:convert';

double? _numero(dynamic v) => v is num ? v.toDouble() : null;

/// Tasa informal de una moneda, en CUP.
class Tasa {
  final String codigo;
  final double valor;

  /// 'mediana' o 'ema'.
  final String calculo;

  /// Cierre del día anterior y diferencia frente a él.
  final double? anterior;
  final double? variacion;
  final double? variacionPorcentual;

  const Tasa({
    required this.codigo,
    required this.valor,
    this.calculo = 'mediana',
    this.anterior,
    this.variacion,
    this.variacionPorcentual,
  });

  factory Tasa.fromJson(Map<String, dynamic> json) => Tasa(
        codigo: json['moneda'] as String,
        valor: (json['valor'] as num).toDouble(),
        calculo: json['calculo'] as String? ?? 'mediana',
        anterior: _numero(json['anterior']),
        variacion: _numero(json['variacion']),
        variacionPorcentual: _numero(json['variacion_porcentual']),
      );
}

/// Respuesta de `/v2/tasas`.
class Mercado {
  final DateTime actualizado;
  final List<Tasa> tasas;

  const Mercado({required this.actualizado, required this.tasas});

  factory Mercado.parse(String body) {
    final json = jsonDecode(body) as Map<String, dynamic>;
    return Mercado(
      actualizado: DateTime.parse(json['actualizado'] as String),
      tasas: (json['tasas'] as List)
          .cast<Map<String, dynamic>>()
          .map(Tasa.fromJson)
          .where((t) => t.valor > 0)
          .toList(),
    );
  }

  Tasa? tasa(String codigo) {
    for (final t in tasas) {
      if (t.codigo == codigo) return t;
    }
    return null;
  }
}

class Punto {
  final DateTime fecha;
  final double valor;

  const Punto(this.fecha, this.valor);
}

/// Respuesta de `/v2/historico`: una tasa por día y moneda.
class Historico {
  final Map<String, List<Punto>> series;

  const Historico(this.series);

  factory Historico.parse(String body) {
    final json = jsonDecode(body) as Map<String, dynamic>;
    final series = <String, List<Punto>>{};
    for (final s in (json['monedas'] as List).cast<Map<String, dynamic>>()) {
      series[s['moneda'] as String] = [
        for (final d in (s['dias'] as List).cast<Map<String, dynamic>>())
          Punto(
            DateTime.parse(d['fecha'] as String),
            (d['valor'] as num).toDouble(),
          ),
      ]..sort((a, b) => a.fecha.compareTo(b.fecha));
    }
    return Historico(series);
  }

  /// Los puntos de los últimos [dias] días de una moneda.
  List<Punto> serie(String codigo, {int dias = 90}) {
    final puntos = series[codigo] ?? const <Punto>[];
    if (puntos.isEmpty) return puntos;
    final desde = puntos.last.fecha.subtract(Duration(days: dias));
    return puntos.where((p) => p.fecha.isAfter(desde)).toList();
  }
}

class CompraVenta {
  final double compra;
  final double venta;

  const CompraVenta(this.compra, this.venta);
}

class Institucion {
  final String id;
  final String nombre;
  final String? modalidad;
  final DateTime fecha;
  final Map<String, CompraVenta> tasas;

  const Institucion({
    required this.id,
    required this.nombre,
    required this.modalidad,
    required this.fecha,
    required this.tasas,
  });

  /// Nombre corto para distinguir las modalidades de BANMET y CADECA.
  String get etiqueta {
    final m = modalidad;
    if (m == null || m == 'Casas de cambio') return nombre;
    if (m.startsWith('Hoteles')) return '$nombre hoteles';
    return '$nombre ${m.toLowerCase()}';
  }
}

/// Respuesta de `/v2/tasas-formales`: BCC, bancos y CADECA.
class Formales {
  final DateTime? fechaBcc;
  final Map<String, double> bcc;
  final List<Institucion> instituciones;

  const Formales({
    required this.fechaBcc,
    required this.bcc,
    required this.instituciones,
  });

  factory Formales.parse(String body) {
    final json = jsonDecode(body) as Map<String, dynamic>;
    final oficial = json['oficial_bcc'] as Map<String, dynamic>?;

    return Formales(
      fechaBcc: oficial == null
          ? null
          : DateTime.tryParse(oficial['fecha'] as String? ?? ''),
      bcc: {
        for (final e
            in (oficial?['tasas'] as Map<String, dynamic>? ?? {}).entries)
          if (_numero((e.value as Map)['tasa']) != null)
            e.key: _numero((e.value as Map)['tasa'])!,
      },
      instituciones: [
        for (final i
            in (json['instituciones'] as List).cast<Map<String, dynamic>>())
          Institucion(
            id: i['id'] as String,
            nombre: i['nombre'] as String,
            modalidad: i['modalidad'] as String?,
            fecha: DateTime.parse(i['fecha'] as String),
            tasas: {
              for (final e in (i['tasas'] as Map<String, dynamic>).entries)
                e.key: CompraVenta(
                  _numero((e.value as Map)['compra']) ?? 0,
                  _numero((e.value as Map)['venta']) ?? 0,
                ),
            },
          ),
      ],
    );
  }
}
