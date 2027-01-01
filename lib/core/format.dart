const List<String> _meses = [
  'ene', 'feb', 'mar', 'abr', 'may', 'jun',
  'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
];

String _conMiles(String numero) {
  final negativo = numero.startsWith('-');
  final partes = (negativo ? numero.substring(1) : numero).split('.');
  final entero = partes.first;
  final buffer = StringBuffer(negativo ? '-' : '');
  for (var i = 0; i < entero.length; i++) {
    if (i > 0 && (entero.length - i) % 3 == 0) buffer.write(',');
    buffer.write(entero[i]);
  }
  if (partes.length > 1) buffer.write('.${partes[1]}');
  return buffer.toString();
}

/// Valor de una tasa en CUP: 970, 1,002.50, 54.19, 0.177
String fmtValor(double valor) {
  final abs = valor.abs();
  final decimales = abs != 0 && abs < 1 ? 3 : 2;
  var texto = valor.toStringAsFixed(decimales);
  if (texto.endsWith('.00')) texto = texto.substring(0, texto.length - 3);
  return _conMiles(texto);
}

/// Resultado de una conversión: conserva precisión en montos pequeños.
String fmtMonto(double valor) {
  final abs = valor.abs();
  if (abs == 0) return '0';
  if (abs < 0.01) return valor.toStringAsFixed(6);
  if (abs < 1) return valor.toStringAsFixed(4);
  return fmtValor(valor);
}

String fmtVariacion(double valor) => '${valor > 0 ? '+' : ''}${fmtValor(valor)}';

String fmtDia(DateTime fecha) => '${fecha.day} ${_meses[fecha.month - 1]}';

String fmtDiaAnio(DateTime fecha) => '${fmtDia(fecha)} ${fecha.year}';

String fmtHora(DateTime instante) {
  final local = instante.toLocal();
  return '${local.hour.toString().padLeft(2, '0')}:'
      '${local.minute.toString().padLeft(2, '0')}';
}

/// "hace 5 min", "hace 3 h", "el 30 dic"
String hace(DateTime instante, {DateTime? ahora}) {
  final diff = (ahora ?? DateTime.now()).difference(instante);
  if (diff.inMinutes < 1) return 'hace un momento';
  if (diff.inMinutes < 60) return 'hace ${diff.inMinutes} min';
  if (diff.inHours < 24) return 'hace ${diff.inHours} h';
  return 'el ${fmtDia(instante.toLocal())}';
}
