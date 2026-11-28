import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Ciclo de 19 dias a partir de 11/11/2026: true = TRABALHO, false = FOLGA
const List<bool> ciclo = [
  true, true, false, false, false, // 2T 3F
  true, true, false, false, // 2T 2F
  true, true, true, false, false, // 3T 2F
  true, true, false, false, false, // 2T 3F
];
final DateTime inicio = DateTime.utc(2026, 11, 11);

DateTime soData(DateTime d) => DateTime.utc(d.year, d.month, d.day);

bool ehTrabalho(DateTime d) {
  final diff = soData(d).difference(inicio).inDays;
  final idx = ((diff % 19) + 19) % 19;
  return ciclo[idx];
}

String chave(DateTime d) => 'nota_${DateFormat('yyyy-MM-dd').format(d)}';

const verde = Color(0xFF22C55E);
const cinza = Color(0xFF3A3F47);
const fundo = Color(0xFF121417);
const superficie = Color(0xFF1C1F24);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('pt_BR', null);
  Intl.defaultLocale = 'pt_BR';
  runApp(const EscalaApp());
}

class EscalaApp extends StatelessWidget {
  const EscalaApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Escala H2',
      debugShowCheckedModeBanner: false,
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: fundo,
        colorScheme: const ColorScheme.dark(primary: verde, surface: superficie),
        useMaterial3: true,
      ),
      home: const TelaPrincipal(),
    );
  }
}

class TelaPrincipal extends StatefulWidget {
  const TelaPrincipal({super.key});
  @override
  State<TelaPrincipal> createState() => _TelaPrincipalState();
}

class _TelaPrincipalState extends State<TelaPrincipal> {
  late DateTime mes;
  Set<String> comNota = {};

  @override
  void initState() {
    super.initState();
    final h = DateTime.now();
    mes = DateTime(h.year, h.month);
    _carregarNotas();
  }

  Future<void> _carregarNotas() async {
    final p = await SharedPreferences.getInstance();
    setState(() => comNota = p.getKeys().where((k) => k.startsWith('nota_')).toSet());
  }

  DateTime _proximo(bool trabalho) {
    var d = DateTime.now();
    d = DateTime(d.year, d.month, d.day + 1);
    while (ehTrabalho(d) != trabalho) {
      d = DateTime(d.year, d.month, d.day + 1);
    }
    return d;
  }

  String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  @override
  Widget build(BuildContext context) {
    final hoje = DateTime.now();
    final hojeData = DateTime(hoje.year, hoje.month, hoje.day);
    final proxTrab = _proximo(true);
    final proxFolga = _proximo(false);
    final diasFolga = soData(proxFolga).difference(soData(hojeData)).inDays;
    final fmt = DateFormat("EEEE, d 'de' MMMM", 'pt_BR');

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Escala H2', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(_cap(DateFormat("EEEE, d 'de' MMMM 'de' y", 'pt_BR').format(hoje)),
                  style: const TextStyle(fontSize: 17, color: Colors.white70)),
              const SizedBox(height: 4),
              Text(ehTrabalho(hoje) ? 'Hoje: TRABALHO' : 'Hoje: FOLGA',
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: ehTrabalho(hoje) ? verde : Colors.white60)),
              const SizedBox(height: 16),
              _linha('Proximo trabalho', _cap(fmt.format(proxTrab))),
              _linha('Proxima folga', _cap(fmt.format(proxFolga))),
              _linha('Dias ate a folga', '$diasFolga'),
              const SizedBox(height: 20),
              _cabecalhoMes(),
              const SizedBox(height: 12),
              _calendario(hojeData),
              const SizedBox(height: 16),
              Row(children: [
                _legenda(verde, 'Trabalho'),
                const SizedBox(width: 20),
                _legenda(cinza, 'Folga'),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _linha(String a, String b) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Text('$a: ', style: const TextStyle(fontSize: 16, color: Colors.white60)),
          Flexible(child: Text(b, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
        ]),
      );

  Widget _legenda(Color c, String t) => Row(children: [
        Container(width: 16, height: 16, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(4))),
        const SizedBox(width: 8),
        Text(t, style: const TextStyle(fontSize: 15)),
      ]);

  Widget _cabecalhoMes() {
    return Row(
      children: [
        _botaoSeta(Icons.chevron_left, () => setState(() => mes = DateTime(mes.year, mes.month - 1))),
        Flexible(
          fit: FlexFit.tight,
          child: Text(_cap(DateFormat('MMMM y', 'pt_BR').format(mes)),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
        ),
        _botaoSeta(Icons.chevron_right, () => setState(() => mes = DateTime(mes.year, mes.month + 1))),
      ],
    );
  }

  Widget _botaoSeta(IconData i, VoidCallback f) => SizedBox(
        width: 56,
        height: 56,
        child: IconButton.filledTonal(onPressed: f, icon: Icon(i, size: 30)),
      );

  Widget _calendario(DateTime hoje) {
    const semana = ['Dom', 'Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sab'];
    final primeiro = DateTime(mes.year, mes.month, 1);
    final diasNoMes = DateTime(mes.year, mes.month + 1, 0).day;
    final offset = primeiro.weekday % 7;
    final total = ((offset + diasNoMes + 6) ~/ 7) * 7;

    return Column(children: [
      GridView.count(
        crossAxisCount: 7,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: 1.6,
        children: semana
            .map((s) => Center(child: Text(s, style: const TextStyle(color: Colors.white60, fontWeight: FontWeight.w600))))
            .toList(),
      ),
      GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: total,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7, mainAxisSpacing: 5, crossAxisSpacing: 5, childAspectRatio: 0.72),
        itemBuilder: (_, i) {
          final n = i - offset + 1;
          if (n < 1 || n > diasNoMes) return const SizedBox.shrink();
          final d = DateTime(mes.year, mes.month, n);
          final t = ehTrabalho(d);
          final ehHoje = d == hoje;
          final temNota = comNota.contains(chave(d));
          return Material(
            color: t ? verde : cinza,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => _tocar(d, t),
              child: Container(
                decoration: ehHoje
                    ? BoxDecoration(border: Border.all(color: Colors.white, width: 2.5), borderRadius: BorderRadius.circular(10))
                    : null,
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('$n',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: t ? Colors.black : Colors.white)),
                    FittedBox(
                      child: Text(t ? 'TRABALHO' : 'FOLGA',
                          style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: t ? Colors.black87 : Colors.white70)),
                    ),
                    if (temNota)
                      Container(
                          margin: const EdgeInsets.only(top: 3),
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(color: Colors.black, shape: BoxShape.circle)),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    ]);
  }

  Future<void> _tocar(DateTime d, bool trabalho) async {
    if (!trabalho) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Dia de folga', style: TextStyle(fontSize: 16))));
      return;
    }
    await Navigator.push(context, MaterialPageRoute(builder: (_) => TelaNota(dia: d)));
    _carregarNotas();
  }
}

class TelaNota extends StatefulWidget {
  final DateTime dia;
  const TelaNota({super.key, required this.dia});
  @override
  State<TelaNota> createState() => _TelaNotaState();
}

class _TelaNotaState extends State<TelaNota> {
  final ctrl = TextEditingController();
  bool existe = false;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      final v = p.getString(chave(widget.dia));
      setState(() {
        existe = v != null;
        ctrl.text = v ?? '';
      });
    });
  }

  Future<void> _salvar() async {
    final p = await SharedPreferences.getInstance();
    if (ctrl.text.trim().isEmpty) {
      await p.remove(chave(widget.dia));
    } else {
      await p.setString(chave(widget.dia), ctrl.text);
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _excluir() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Excluir anotacao?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Excluir')),
        ],
      ),
    );
    if (ok != true) return;
    final p = await SharedPreferences.getInstance();
    await p.remove(chave(widget.dia));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final titulo = DateFormat("EEEE, d 'de' MMMM 'de' y", 'pt_BR').format(widget.dia);
    return Scaffold(
      appBar: AppBar(title: const Text('Anotacao'), backgroundColor: fundo),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(titulo[0].toUpperCase() + titulo.substring(1),
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              const Text('Dia de TRABALHO', style: TextStyle(color: verde, fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 16),
              TextField(
                controller: ctrl,
                minLines: 6,
                maxLines: 12,
                style: const TextStyle(fontSize: 17),
                decoration: InputDecoration(
                  hintText: 'Escreva sua anotacao',
                  filled: true,
                  fillColor: superficie,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 60,
                child: FilledButton(
                  onPressed: _salvar,
                  style: FilledButton.styleFrom(backgroundColor: verde, foregroundColor: Colors.black),
                  child: const Text('Salvar', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
                ),
              ),
              if (existe) ...[
                const SizedBox(height: 12),
                SizedBox(
                  height: 60,
                  child: OutlinedButton(
                    onPressed: _excluir,
                    style: OutlinedButton.styleFrom(foregroundColor: Colors.redAccent, side: const BorderSide(color: Colors.redAccent)),
                    child: const Text('Excluir', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
