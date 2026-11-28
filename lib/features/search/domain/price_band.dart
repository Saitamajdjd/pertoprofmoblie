/// Faixas de preço gravadas em `teachers.priceBand`. Os limites e as chaves
/// precisam coincidir com `validPriceBand` em `firestore.rules`.
enum PriceBand {
  upTo50('ate50', 'Até R\$ 50'),
  from50To100('50a100', 'R\$ 50 a 100'),
  from100To150('100a150', 'R\$ 100 a 150'),
  from150To250('150a250', 'R\$ 150 a 250'),
  above250('acima250', 'Acima de R\$ 250');

  const PriceBand(this.key, this.label);
  final String key;
  final String label;

  static PriceBand of(double hourlyRate) {
    if (hourlyRate <= 50) return upTo50;
    if (hourlyRate <= 100) return from50To100;
    if (hourlyRate <= 150) return from100To150;
    if (hourlyRate <= 250) return from150To250;
    return above250;
  }
}
