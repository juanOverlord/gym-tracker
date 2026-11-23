class Ajustes {
  final bool recordatorioActivo;
  final int diasSinEntrenar;
  final int hora;
  final int minuto;
  final bool avisoSesionAbierta;
  final int minutosSesionAbierta;
  final bool usarLibras;

  const Ajustes({
    this.recordatorioActivo = true,
    this.diasSinEntrenar = 3,
    this.hora = 18,
    this.minuto = 0,
    this.avisoSesionAbierta = true,
    this.minutosSesionAbierta = 30,
    this.usarLibras = false,
  });

  Ajustes copyWith({
    bool? recordatorioActivo,
    int? diasSinEntrenar,
    int? hora,
    int? minuto,
    bool? avisoSesionAbierta,
    int? minutosSesionAbierta,
    bool? usarLibras,
  }) {
    return Ajustes(
      recordatorioActivo: recordatorioActivo ?? this.recordatorioActivo,
      diasSinEntrenar: diasSinEntrenar ?? this.diasSinEntrenar,
      hora: hora ?? this.hora,
      minuto: minuto ?? this.minuto,
      avisoSesionAbierta: avisoSesionAbierta ?? this.avisoSesionAbierta,
      minutosSesionAbierta: minutosSesionAbierta ?? this.minutosSesionAbierta,
      usarLibras: usarLibras ?? this.usarLibras,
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
      };

  factory Ajustes.fromJson(Map<String, dynamic> j) => Ajustes(
        recordatorioActivo: j['recordatorioActivo'] as bool? ?? true,
        diasSinEntrenar: j['diasSinEntrenar'] as int? ?? 3,
        hora: j['hora'] as int? ?? 18,
        minuto: j['minuto'] as int? ?? 0,
        avisoSesionAbierta: j['avisoSesionAbierta'] as bool? ?? true,
        minutosSesionAbierta: j['minutosSesionAbierta'] as int? ?? 30,
        usarLibras: j['usarLibras'] as bool? ?? false,
      );
}