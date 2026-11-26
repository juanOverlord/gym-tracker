class Ajustes {
  final bool recordatorioActivo;
  final int diasSinEntrenar;
  final int hora;
  final int minuto;
  final bool avisoSesionAbierta;
  final int minutosSesionAbierta;
  final bool usarLibras;
  final int metaAguaMl;
  final int metaSuenoMin;
  final bool recordatorioAgua;
  final int aguaCadaHoras;
  final int aguaDesde;
  final int aguaHasta;

  const Ajustes({
    this.recordatorioActivo = true,
    this.diasSinEntrenar = 3,
    this.hora = 18,
    this.minuto = 0,
    this.avisoSesionAbierta = true,
    this.minutosSesionAbierta = 30,
    this.usarLibras = false,
    this.metaAguaMl = 2000,
    this.metaSuenoMin = 480,
    this.recordatorioAgua = true,
    this.aguaCadaHoras = 2,
    this.aguaDesde = 9,
    this.aguaHasta = 21,
  });

  Ajustes copyWith({
    bool? recordatorioActivo,
    int? diasSinEntrenar,
    int? hora,
    int? minuto,
    bool? avisoSesionAbierta,
    int? minutosSesionAbierta,
    bool? usarLibras,
    int? metaAguaMl,
    int? metaSuenoMin,
    bool? recordatorioAgua,
    int? aguaCadaHoras,
    int? aguaDesde,
    int? aguaHasta,
  }) {
    return Ajustes(
      recordatorioActivo: recordatorioActivo ?? this.recordatorioActivo,
      diasSinEntrenar: diasSinEntrenar ?? this.diasSinEntrenar,
      hora: hora ?? this.hora,
      minuto: minuto ?? this.minuto,
      avisoSesionAbierta: avisoSesionAbierta ?? this.avisoSesionAbierta,
      minutosSesionAbierta: minutosSesionAbierta ?? this.minutosSesionAbierta,
      usarLibras: usarLibras ?? this.usarLibras,
      metaAguaMl: metaAguaMl ?? this.metaAguaMl,
      metaSuenoMin: metaSuenoMin ?? this.metaSuenoMin,
      recordatorioAgua: recordatorioAgua ?? this.recordatorioAgua,
      aguaCadaHoras: aguaCadaHoras ?? this.aguaCadaHoras,
      aguaDesde: aguaDesde ?? this.aguaDesde,
      aguaHasta: aguaHasta ?? this.aguaHasta,
    );
  }

  Map<String, dynamic> toJson() => {
        'recordatorioActivo': recordatorioActivo,
        'diasSinEntrenar': diasSinEntrenar,
        'hora': hora,
        'minuto': minuto,
        'avisoSesionAbierta': avisoSesionAbierta,
        'minutosSesionAbierta': minutosSesionAbierta,
        'usarLibras': usarLibras,
        'metaAguaMl': metaAguaMl,
        'metaSuenoMin': metaSuenoMin,
        'recordatorioAgua': recordatorioAgua,
        'aguaCadaHoras': aguaCadaHoras,
        'aguaDesde': aguaDesde,
        'aguaHasta': aguaHasta,
      };

  factory Ajustes.fromJson(Map<String, dynamic> j) => Ajustes(
        recordatorioActivo: j['recordatorioActivo'] as bool? ?? true,
        diasSinEntrenar: j['diasSinEntrenar'] as int? ?? 3,
        hora: j['hora'] as int? ?? 18,
        minuto: j['minuto'] as int? ?? 0,
        avisoSesionAbierta: j['avisoSesionAbierta'] as bool? ?? true,
        minutosSesionAbierta: j['minutosSesionAbierta'] as int? ?? 30,
        usarLibras: j['usarLibras'] as bool? ?? false,
        metaAguaMl: j['metaAguaMl'] as int? ?? 2000,
        metaSuenoMin: j['metaSuenoMin'] as int? ?? 480,
        recordatorioAgua: j['recordatorioAgua'] as bool? ?? true,
        aguaCadaHoras: j['aguaCadaHoras'] as int? ?? 2,
        aguaDesde: j['aguaDesde'] as int? ?? 9,
        aguaHasta: j['aguaHasta'] as int? ?? 21,
      );
}