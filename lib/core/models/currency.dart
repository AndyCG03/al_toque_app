enum Grupo { divisa, pago, cripto }

/// Datos de presentación de una moneda. El valor siempre viene de la API.
class Moneda {
  final String codigo;
  final String corto;
  final String nombre;
  final String icono;
  final Grupo grupo;

  /// BTC queda fuera de la calculadora: el valor que publica elTOQUE es una
  /// referencia y no equivale al precio de un bitcoin completo.
  final bool enCalculadora;

  const Moneda(
    this.codigo,
    this.corto,
    this.nombre,
    this.icono, {
    this.grupo = Grupo.divisa,
    this.enCalculadora = true,
  });
}

const Moneda kCup = Moneda('CUP', 'CUP', 'Peso cubano', '🇨🇺');

/// En el orden en que se muestran.
const List<Moneda> kInformales = [
  Moneda('USD', 'USD', 'Dólar estadounidense', '🇺🇸'),
  Moneda('EUR', 'EUR', 'Euro', '🇪🇺'),
  Moneda('MXN', 'MXN', 'Peso mexicano', '🇲🇽'),
  Moneda('CAD', 'CAD', 'Dólar canadiense', '🇨🇦'),
  Moneda('CLA', 'Clásica', 'Tarjeta Clásica', 'CL'),
  Moneda('ZELLE', 'Zelle', 'USD por Zelle', 'Z', grupo: Grupo.pago),
  Moneda('USDT_TRC20', 'USDT', 'USDT (TRC20)', '₮', grupo: Grupo.cripto),
  Moneda('BTC', 'BTC', 'Bitcoin', '₿',
      grupo: Grupo.cripto, enCalculadora: false),
  Moneda('TRX', 'TRX', 'TRON', 'TRX', grupo: Grupo.cripto),
];

/// Monedas que solo aparecen en las tasas formales.
const List<Moneda> _formales = [
  Moneda('GBP', 'GBP', 'Libra esterlina', '🇬🇧'),
  Moneda('CHF', 'CHF', 'Franco suizo', '🇨🇭'),
  Moneda('JPY', 'JPY', 'Yen japonés', '🇯🇵'),
  Moneda('CNY', 'CNY', 'Yuan chino', '🇨🇳'),
  Moneda('AUD', 'AUD', 'Dólar australiano', '🇦🇺'),
  Moneda('NOK', 'NOK', 'Corona noruega', '🇳🇴'),
  Moneda('SEK', 'SEK', 'Corona sueca', '🇸🇪'),
  Moneda('DKK', 'DKK', 'Corona danesa', '🇩🇰'),
  Moneda('PAB', 'PAB', 'Balboa panameño', '🇵🇦'),
  Moneda('RUB', 'RUB', 'Rublo ruso', '🇷🇺'),
];

Moneda monedaDe(String codigo) {
  if (codigo == kCup.codigo) return kCup;
  for (final m in kInformales) {
    if (m.codigo == codigo) return m;
  }
  for (final m in _formales) {
    if (m.codigo == codigo) return m;
  }
  return Moneda(codigo, codigo, codigo, codigo.substring(0, 1));
}

/// Posición de una moneda en las listas (las desconocidas van al final).
int ordenDe(String codigo) {
  final informal = kInformales.indexWhere((m) => m.codigo == codigo);
  if (informal >= 0) return informal;
  final formal = _formales.indexWhere((m) => m.codigo == codigo);
  return formal >= 0 ? kInformales.length + formal : 1000;
}
