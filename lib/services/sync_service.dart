import 'package:hive_flutter/hive_flutter.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'api_service.dart';
import 'package:flutter/foundation.dart';

class SyncService {
  static final SyncService _instance = SyncService._internal();
  factory SyncService() => _instance;
  SyncService._internal();

  final Connectivity _connectivity = Connectivity();

  Future<bool> tieneInternet() async {
    final result = await _connectivity.checkConnectivity();
    //result es List<ConnectivityResult>
    return !result.contains(ConnectivityResult.none);
  }

  // ========== SINCRONIZACIÓN AL INICIAR ==========

  Future<void> sincronizarAlIniciar() async {
    debugPrint('🔄 Iniciando sincronización al iniciar la app...');

    if (!await tieneInternet()) {
      debugPrint('🌐 Sin internet, usando datos locales');
      return;
    }

    try {
      await _descargarUsuarios();
      await _descargarDiario();
      await _descargarVentas();
      await _descargarLogros();
      await _descargarRetos();
      await _descargarRecordatorios();
      debugPrint('Sincronización al iniciar completada');
    } catch (e) {
      debugPrint('❌ Error en sincronización al iniciar: $e');
    }
  }

  // ========== MÉTODOS DE DESCARGA ==========

  Future<void> _descargarUsuarios() async {
    try {
      final result = await ApiService().obtenerTodosUsuarios();
      if (result.ok && result.data != null) {
        final box = await Hive.openBox('usuarios');
        await box.put('lista', result.data!.map((u) => u.toJson()).toList());
        debugPrint('Usuarios descargados: ${result.data!.length}');
      }
    } catch (e) {
      debugPrint('❌ Error descargando usuarios: $e');
    }
  }

  Future<void> _descargarDiario() async {
    try {
      final box = await Hive.openBox('configuracion');
      final usuarioActual = box.get('usuario_actual');
      if (usuarioActual != null) {
        final result = await ApiService().obtenerDiario(usuarioActual);
        if (result.ok && result.data != null) {
          final diarioBox = await Hive.openBox('diario');
          await diarioBox.put('lista', result.data!.map((e) => e.toJson()).toList());
          debugPrint('  Diario descargado: ${result.data!.length} entradas');
        }
      }
    } catch (e) {
      debugPrint('❌ Error descargando diario: $e');
    }
  }

  Future<void> _descargarVentas() async {
    try {
      final result = await ApiService().obtenerTodasVentas();
      if (result.ok && result.data != null) {
        final box = await Hive.openBox('historial_ventas');
        await box.put('lista', result.data!.map((v) => v.toJson()).toList());
        debugPrint('Ventas descargadas: ${result.data!.length}');
      }
    } catch (e) {
      debugPrint('❌ Error descargando ventas: $e');
    }
  }

  Future<void> _descargarLogros() async {
    try {
      final result = await ApiService().obtenerTodosLogros();
      if (result.ok && result.data != null) {
        final box = await Hive.openBox('logros');
        await box.put('lista', result.data!.map((l) => l.toJson()).toList());
        debugPrint('Logros descargados: ${result.data!.length}');
      }
    } catch (e) {
      debugPrint('❌ Error descargando logros: $e');
    }
  }

  Future<void> _descargarRetos() async {
    try {
      final result = await ApiService().obtenerTodosRetos();
      if (result.ok && result.data != null) {
        final box = await Hive.openBox('retos');
        await box.put('lista', result.data!.map((r) => r.toJson()).toList());
        debugPrint('Retos descargados: ${result.data!.length}');
      }
    } catch (e) {
      debugPrint('❌ Error descargando retos: $e');
    }
  }

  Future<void> _descargarRecordatorios() async {
    try {
      final result = await ApiService().obtenerTodosRecordatorios();
      if (result.ok && result.data != null) {
        final box = await Hive.openBox('recordatorios');
        await box.put('lista', result.data!.map((r) => r.toJson()).toList());
        debugPrint('Recordatorios descargados: ${result.data!.length}');
      }
    } catch (e) {
      debugPrint('❌ Error descargando recordatorios: $e');
    }
  }

  // ========== SINCRONIZACIÓN NORMAL ==========

  Future<void> sincronizar() async {
    if (!await tieneInternet()) {
      debugPrint('🌐 Sin internet, no se puede sincronizar');
      return;
    }
    debugPrint('🔄 Iniciando sincronización...');
    await _sincronizarUsuarios();
    await _sincronizarDiario();
    await _sincronizarVentas();
    await _sincronizarCambiosPassword();
    await _sincronizarLogros();
    await _sincronizarRetos();
    await _sincronizarRecordatorios();
    debugPrint('Sincronización completada');
  }

  //   CORREGIDO: incluye preguntaSeguridad y respuestaSeguridad
  Future<void> _sincronizarUsuarios() async {
    final box = await Hive.openBox('sync_pendientes');
    final pendientes = box.get('usuarios', defaultValue: <Map<String, dynamic>>[]);
    if (pendientes.isEmpty) return;
    for (var usuario in pendientes) {
      try {
        final result = await ApiService().crearUsuario(
          uid: usuario['uid'],
          nombre: usuario['nombre'],
          nombreUsuario: usuario['nombreUsuario'],
          email: usuario['email'],
          preguntaSeguridad: usuario['preguntaSeguridad'] ?? '',
          respuestaSeguridad: usuario['respuestaSeguridad'] ?? '',
          edad: usuario['edad'],
          ciudad: usuario['ciudad'],
          genero: usuario['genero'],
        );
        if (result.ok) {
          pendientes.remove(usuario);
          await box.put('usuarios', pendientes);
          debugPrint('Usuario ${usuario['nombreUsuario']} sincronizado');
        }
      } catch (e) {
        debugPrint('❌ Error sincronizando usuario: $e');
      }
    }
  }

  Future<void> _sincronizarDiario() async {
    final box = await Hive.openBox('sync_pendientes');
    final pendientes = box.get('diario', defaultValue: <Map<String, dynamic>>[]);
    if (pendientes.isEmpty) return;
    for (var entrada in pendientes) {
      try {
        final result = await ApiService().crearEntradaDiario(
          uid: entrada['uid'],
          nota: entrada['nota'],
          estado: entrada['estado'],
          temperatura: entrada['temperatura'],
          tipoResiduo: entrada['tipoResiduo'],
          compostaPunos: entrada['compostaPunos'],
          lixiviadoCucharadas: entrada['lixiviadoCucharadas'],
        );
        if (result.ok) {
          pendientes.remove(entrada);
          await box.put('diario', pendientes);
          debugPrint('Entrada de diario sincronizada');
        }
      } catch (e) {
        debugPrint('❌ Error sincronizando diario: $e');
      }
    }
  }

  Future<void> _sincronizarVentas() async {
    final box = await Hive.openBox('sync_pendientes');
    final pendientes = box.get('ventas', defaultValue: <Map<String, dynamic>>[]);
    if (pendientes.isEmpty) return;
    for (var venta in pendientes) {
      try {
        final result = await ApiService().crearVenta(
          uid: venta['uid'],
          producto: venta['producto'],
          cantidad: venta['cantidad'],
          precioUnitario: venta['precioUnitario'],
          totalGanado: venta['totalGanado'],
          descripcion: venta['descripcion'],
        );
        if (result.ok) {
          pendientes.remove(venta);
          await box.put('ventas', pendientes);
          debugPrint('Venta sincronizada');
        }
      } catch (e) {
        debugPrint('❌ Error sincronizando venta: $e');
      }
    }
  }

  Future<void> guardarCambioPasswordPendiente(Map<String, dynamic> cambio) async {
    final box = await Hive.openBox('sync_pendientes');
    final pendientes = box.get('cambios_password', defaultValue: <Map<String, dynamic>>[]);
    pendientes.add(cambio);
    await box.put('cambios_password', pendientes);
    debugPrint('💾 Cambio de contraseña guardado en pendientes');
  }

  Future<void> _sincronizarCambiosPassword() async {
    final box = await Hive.openBox('sync_pendientes');
    final pendientes = box.get('cambios_password', defaultValue: <Map<String, dynamic>>[]);
    if (pendientes.isEmpty) return;
    for (var cambio in pendientes) {
      try {
        debugPrint('💾 Cambio de contraseña para ${cambio['uid']} (solo Hive)');
        pendientes.remove(cambio);
        await box.put('cambios_password', pendientes);
        debugPrint('Cambio de contraseña procesado');
      } catch (e) {
        debugPrint('❌ Error sincronizando cambio de contraseña: $e');
      }
    }
  }

  Future<void> guardarLogroPendiente(Map<String, dynamic> logro) async {
    final box = await Hive.openBox('sync_pendientes');
    final pendientes = box.get('logros', defaultValue: <Map<String, dynamic>>[]);
    pendientes.add(logro);
    await box.put('logros', pendientes);
    debugPrint('💾 Logro guardado en pendientes');
  }

  Future<void> _sincronizarLogros() async {
    final box = await Hive.openBox('sync_pendientes');
    final pendientes = box.get('logros', defaultValue: <Map<String, dynamic>>[]);
    if (pendientes.isEmpty) return;
    for (var logro in pendientes) {
      try {
        final result = await ApiService().crearLogro(
          uid: logro['uid'],
          tipo: logro['tipo'],
          nombre: logro['nombre'],
          descripcion: logro['descripcion'],
        );
        if (result.ok) {
          pendientes.remove(logro);
          await box.put('logros', pendientes);
          debugPrint('Logro sincronizado');
        }
      } catch (e) {
        debugPrint('❌ Error sincronizando logro: $e');
      }
    }
  }

  Future<void> guardarRetoPendiente(Map<String, dynamic> reto) async {
    final box = await Hive.openBox('sync_pendientes');
    final pendientes = box.get('retos', defaultValue: <Map<String, dynamic>>[]);
    pendientes.add(reto);
    await box.put('retos', pendientes);
    debugPrint('💾 Reto guardado en pendientes');
  }

  Future<void> _sincronizarRetos() async {
    final box = await Hive.openBox('sync_pendientes');
    final pendientes = box.get('retos', defaultValue: <Map<String, dynamic>>[]);
    if (pendientes.isEmpty) return;
    for (var reto in pendientes) {
      try {
        final result = await ApiService().crearReto(
          uid: reto['uid'],
          retoId: reto['retoId'],
          medicion: reto['medicion'],
          fotoUrl: reto['fotoUrl'],
        );
        if (result.ok) {
          pendientes.remove(reto);
          await box.put('retos', pendientes);
          debugPrint('Reto sincronizado');
        }
      } catch (e) {
        debugPrint('❌ Error sincronizando reto: $e');
      }
    }
  }

  Future<void> guardarRecordatorioPendiente(Map<String, dynamic> recordatorio) async {
    final box = await Hive.openBox('sync_pendientes');
    final pendientes = box.get('recordatorios', defaultValue: <Map<String, dynamic>>[]);
    pendientes.add(recordatorio);
    await box.put('recordatorios', pendientes);
    debugPrint('💾 Recordatorio guardado en pendientes');
  }

  Future<void> _sincronizarRecordatorios() async {
    final box = await Hive.openBox('sync_pendientes');
    final pendientes = box.get('recordatorios', defaultValue: <Map<String, dynamic>>[]);
    if (pendientes.isEmpty) return;
    for (var recordatorio in pendientes) {
      try {
        final result = await ApiService().crearRecordatorio(
          uid: recordatorio['uid'],
          titulo: recordatorio['titulo'],
          mensaje: recordatorio['mensaje'],
        );
        if (result.ok) {
          pendientes.remove(recordatorio);
          await box.put('recordatorios', pendientes);
          debugPrint('Recordatorio sincronizado');
        }
      } catch (e) {
        debugPrint('❌ Error sincronizando recordatorio: $e');
      }
    }
  }

  //   CORREGIDO: incluye preguntaSeguridad y respuestaSeguridad
  Future<void> guardarUsuarioPendiente(Map<String, dynamic> usuario) async {
    final box = await Hive.openBox('sync_pendientes');
    final pendientes = box.get('usuarios', defaultValue: <Map<String, dynamic>>[]);
    pendientes.add({
      'uid': usuario['uid'],
      'nombre': usuario['nombre'],
      'nombreUsuario': usuario['nombreUsuario'],
      'email': usuario['email'],
      'preguntaSeguridad': usuario['preguntaSeguridad'] ?? '',
      'respuestaSeguridad': usuario['respuestaSeguridad'] ?? '',
      'edad': usuario['edad'],
      'ciudad': usuario['ciudad'],
      'genero': usuario['genero'],
    });
    await box.put('usuarios', pendientes);
    debugPrint('💾 Usuario guardado localmente (pendiente de sincronizar)');
  }

  Future<void> guardarDiarioPendiente(Map<String, dynamic> entrada) async {
    final box = await Hive.openBox('sync_pendientes');
    final pendientes = box.get('diario', defaultValue: <Map<String, dynamic>>[]);
    pendientes.add(entrada);
    await box.put('diario', pendientes);
    debugPrint('💾 Entrada de diario guardada localmente (pendiente de sincronizar)');
  }

  Future<void> guardarVentaPendiente(Map<String, dynamic> venta) async {
    final box = await Hive.openBox('sync_pendientes');
    final pendientes = box.get('ventas', defaultValue: <Map<String, dynamic>>[]);
    pendientes.add(venta);
    await box.put('ventas', pendientes);
    debugPrint('💾 Venta guardada localmente (pendiente de sincronizar)');
  }
}