import 'package:material_ui/material_ui.dart';

import '../core/api.dart';

const Color _green = Color(0xff175b48);

InputDecoration _deco(String label, [IconData? icon]) {
  return InputDecoration(
    labelText: label,
    prefixIcon: icon == null ? null : Icon(icon),
    border: const OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
    ),
    filled: true,
    fillColor: const Color(0xfff2f2f2),
  );
}

class LibraryPage extends StatefulWidget {
  final Api api;

  const LibraryPage({super.key, required this.api});

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  static const Map<String, String> _tabLabels = {
    'Catalog': 'Catálogo',
    'Historial': 'Mis préstamos',
    'MyBookRequests': 'Mis solicitudes',
    'Requests': 'Préstamos',
    'BookRequests': 'Altas de libros',
    'Users': 'Usuarios',
    'Dashboard': 'Panel',
  };

  static const Map<String, String> _statusLabels = {
    'pending': 'Pendiente',
    'approved': 'Aprobado',
    'rejected': 'Rechazado',
    'returned': 'Devuelto',
  };

  final email = TextEditingController();
  final password = TextEditingController();
  final name = TextEditingController();
  final search = TextEditingController();

  Map<String, dynamic>? user;
  List<dynamic> items = [];
  String tab = 'Catalog';
  String? error;
  bool busy = false;
  bool registering = false;

  Api get api => widget.api;
  bool get admin => user?['role'] == 'admin';

  String get tabTitle =>
      tab == 'External search' ? 'Resultados de Open Library' : (_tabLabels[tab] ?? tab);

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    name.dispose();
    search.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- helpers

  void notify(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> run(Future<void> Function() action, {String? success}) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
      if (success != null) notify(success);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  // ---------------------------------------------------------------- actions

  Future<void> load(String page) async {
    final path = switch (page) {
      'Catalog' => '/books',
      'Historial' => '/loans/me',
      'MyBookRequests' => '/book-requests/me',
      'Requests' => '/loans',
      'BookRequests' => '/book-requests',
      'Users' => '/users',
      _ => '/dashboard',
    };
    final data = await api.call('GET', path);
    if (mounted) {
      setState(() {
        tab = page;
        items = data is List ? data : [data];
      });
    }
  }

  Future<void> login() async {
    final mail = email.text.trim();
    if (mail.isEmpty || password.text.isEmpty) {
      throw const ApiException('Escribe tu correo y tu contraseña.');
    }
    if (registering) {
      if (name.text.trim().length < 2) {
        throw const ApiException('Escribe tu nombre completo.');
      }
      await api.call('POST', '/auth/register', {
        'fullName': name.text.trim(),
        'email': mail,
        'password': password.text,
      });
    }

    final data = await api.call('POST', '/auth/login', {
      'email': mail,
      'password': password.text,
    });
    api.token = data['token'] as String?;
    final profile = await api.call('GET', '/users/me');
    if (mounted) {
      setState(() {
        user = Map<String, dynamic>.from(profile as Map);
        registering = false;
        password.clear();
      });
    }
    await load('Catalog');
  }

  Future<void> logout() async {
    try {
      await api.call('POST', '/auth/logout');
    } catch (_) {
      // Aunque el servidor falle, cerramos la sesión localmente.
    }
    api.token = null;
    if (mounted) {
      setState(() {
        user = null;
        items = [];
        tab = 'Catalog';
        error = null;
        password.clear();
      });
    }
  }

  Future<void> find() async {
    final q = search.text.trim();
    if (q.length < 2) {
      throw const ApiException('Escribe al menos 2 letras para buscar en Open Library.');
    }
    final data = await api.call(
      'GET',
      '/external-books/search?q=${Uri.encodeQueryComponent(q)}',
    );
    if (mounted) {
      setState(() {
        tab = 'External search';
        items = data is List ? data : [];
      });
    }
  }

  Future<void> editBook([Map<String, dynamic>? book]) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _BookDialog(book: book),
    );
    if (result == null || !mounted) return;

    await run(() async {
      await api.call(
        book == null ? 'POST' : 'PATCH',
        book == null ? '/books' : '/books/${book['id']}',
        result,
      );
      await load('Catalog');
    }, success: book == null ? 'Libro agregado.' : 'Libro actualizado.');
  }

  Future<void> requestManualBook() async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => const _BookDialog(isRequest: true),
    );
    if (result == null || !mounted) return;

    await run(() async {
      await api.call('POST', '/book-requests', result);
      await load('MyBookRequests');
    }, success: 'Solicitud enviada. Un administrador la revisará.');
  }

  Future<void> approveBookRequest(Map<String, dynamic> request) async {
    final copies = await showDialog<int>(
      context: context,
      builder: (_) => _ApproveCopiesDialog(
        title: (request['title'] ?? '').toString(),
        author: (request['author'] ?? '').toString(),
      ),
    );
    if (copies == null || !mounted) return;

    await run(() async {
      await api.call(
        'PATCH',
        '/book-requests/${request['id']}/approve',
        {'copies': copies},
      );
      await load('BookRequests');
    }, success: 'Solicitud aprobada y libro añadido al catálogo.');
  }

  Future<bool> _confirm(String title, String text) async {
    final r = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: Text(text),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Eliminar')),
        ],
      ),
    );
    return r == true;
  }

  /// Edita un usuario. self=true: el usuario edita su propio perfil (/users/me).
  /// self=false: un administrador edita a otro usuario (/users/:id).
  Future<void> editUser(Map<String, dynamic> target, {required bool self}) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _UserDialog(target: target, self: self, canDelete: self && !admin),
    );
    if (result == null || !mounted) return;

    if (result['_delete'] == true) {
      final sure = await _confirm(
        'Eliminar mi cuenta',
        'Se borrará tu cuenta y tu historial de préstamos. Esta acción no se puede deshacer.',
      );
      if (!sure || !mounted) return;
      await run(() async {
        await api.call('DELETE', '/users/me', {'password': result['currentPassword']});
        api.token = null;
        if (mounted) {
          setState(() {
            user = null;
            items = [];
            tab = 'Catalog';
            password.clear();
          });
        }
      }, success: 'Tu cuenta fue eliminada.');
      return;
    }

    await run(() async {
      if (self) {
        final p = await api.call('PATCH', '/users/me', result);
        if (mounted) setState(() => user = Map<String, dynamic>.from(p as Map));
      } else {
        await api.call('PATCH', '/users/${target['id']}', result);
        if (target['id'] == user?['id']) {
          final p = await api.call('GET', '/users/me');
          if (mounted) setState(() => user = Map<String, dynamic>.from(p as Map));
        }
        await load('Users');
      }
    }, success: self ? 'Perfil actualizado.' : 'Usuario actualizado.');
  }

  Future<void> deleteUser(Map<String, dynamic> target) async {
    final sure = await _confirm(
      'Eliminar usuario',
      '¿Eliminar a ${target['full_name']} (${target['email']})? También se borrará su historial de préstamos.',
    );
    if (!sure || !mounted) return;
    await run(() async {
      await api.call('DELETE', '/users/${target['id']}');
      await load('Users');
    }, success: 'Usuario eliminado.');
  }

  // ---------------------------------------------------------------- widgets

  Widget _cover(Object? cover) {
    final placeholder = Container(
      color: Colors.grey[200],
      child: const Icon(Icons.menu_book, size: 40, color: Colors.grey),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: 72,
        height: 104,
        child: cover == null
            ? placeholder
            : Image.network(
                cover.toString(),
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => placeholder,
              ),
      ),
    );
  }

  Widget _action(String label, Future<void> Function() action, {String? success}) {
    return TextButton(
      onPressed: busy ? null : () => run(action, success: success),
      child: Text(label),
    );
  }

  Widget _card(Widget child) {
    return Card(
      color: Colors.white,
      elevation: 3,
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
  }

  Widget dashboardCard(Map<String, dynamic> item) {
    final loans = item['loans'] is List ? item['loans'] as List : [];
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Resumen del sistema', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text('Libros registrados: ${item['books']}'),
          Text('Usuarios registrados: ${item['users']}'),
          const SizedBox(height: 8),
          Text('Préstamos por estado', style: Theme.of(context).textTheme.titleSmall),
          if (loans.isEmpty) const Text('Aún no hay préstamos.'),
          for (final l in loans)
            Text('${_statusLabels[l['status']] ?? l['status']}: ${l['total']}'),
        ],
      ),
    );
  }

  Widget tile(Map<String, dynamic> item) {
    if (tab == 'Dashboard') return dashboardCard(item);

    final id = item['id'];
    final status = item['status']?.toString();
    final showCover =
        tab == 'Catalog' ||
        tab == 'External search' ||
        tab == 'MyBookRequests' ||
        tab == 'BookRequests';

    final lines = <String>[];
    if (tab == 'Catalog') {
      lines.add('${item['author'] ?? ''}');
      final copies = int.tryParse('${item['copies']}') ?? 0;
      final borrowed = int.tryParse('${item['borrowed']}') ?? 0;
      lines.add('Disponibles: ${copies - borrowed} de $copies');
    } else if (tab == 'External search') {
      lines.add('${item['author'] ?? ''}');
    } else if (tab == 'MyBookRequests') {
      lines.add('${item['author'] ?? ''}');
      lines.add(
        'Origen: ${item['external_key'] == null ? 'Registro manual' : 'Open Library'}',
      );
      lines.add('Estado: ${_statusLabels[status] ?? status ?? ''}');
    } else if (tab == 'BookRequests') {
      lines.add('${item['author'] ?? ''}');
      if (item['user_name'] != null) {
        lines.add('Solicitado por: ${item['user_name']}');
      }
      lines.add(
        'Origen: ${item['external_key'] == null ? 'Registro manual' : 'Open Library'}',
      );
    } else if (tab == 'Historial' || tab == 'Requests') {
      if (tab == 'Requests' && item['user_name'] != null) {
        lines.add('Estudiante: ${item['user_name']}');
      }
      lines.add('Estado: ${_statusLabels[status] ?? status ?? ''}');
      final due = item['due_at'];
      if (status == 'approved' && due is String && due.length >= 10) {
        lines.add('Vence: ${due.substring(0, 10)}');
      }
    } else if (tab == 'Users') {
      lines.add('${item['email'] ?? ''}');
      lines.add('Rol: ${item['role'] == 'admin' ? 'Administrador' : 'Estudiante'}');
    }

    final title = (item['title'] ?? item['full_name'] ?? '').toString();

    return _card(
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showCover) ...[
            _cover(item['cover_url'] ?? item['coverUrl']),
            const SizedBox(width: 16),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                for (final line in lines) Text(line),
                if (tab == 'Catalog' && !admin)
                  _action('Solicitar préstamo', () async {
                    await api.call('POST', '/loans', {'bookId': id});
                    await load('Historial');
                  }, success: 'Solicitud enviada. Un administrador la revisará.'),
                if (tab == 'Catalog' && admin)
                  TextButton(
                    onPressed: busy ? null : () => editBook(item),
                    child: const Text('Editar'),
                  ),
                if (tab == 'External search' && admin)
                  _action('Importar 1 copia', () async {
                    await api.call('POST', '/books/import', {
                      'key': item['key'],
                      'copies': 1,
                    });
                    await load('Catalog');
                  }, success: 'Libro importado al catálogo.'),
                if (tab == 'External search' && !admin)
                  _action('Solicitar registro', () async {
                    await api.call('POST', '/book-requests', {'key': item['key']});
                    await load('MyBookRequests');
                  }, success: 'Solicitud enviada. Un administrador la revisará.'),
                if (tab == 'BookRequests')
                  Wrap(
                    children: [
                      TextButton(
                        onPressed: busy ? null : () => approveBookRequest(item),
                        child: const Text('Aprobar'),
                      ),
                      _action('Rechazar', () async {
                        await api.call('PATCH', '/book-requests/$id/reject');
                        await load('BookRequests');
                      }, success: 'Solicitud rechazada.'),
                    ],
                  ),
                if (tab == 'Users')
                  Wrap(
                    children: [
                      TextButton(
                        onPressed: busy ? null : () => editUser(item, self: false),
                        child: const Text('Editar'),
                      ),
                      if (id != user?['id'])
                        TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: Theme.of(context).colorScheme.error,
                          ),
                          onPressed: busy ? null : () => deleteUser(item),
                          child: const Text('Eliminar'),
                        ),
                    ],
                  ),
                if (tab == 'Requests' && status == 'pending')
                  Wrap(
                    children: [
                      _action('Aprobar', () async {
                        await api.call('PATCH', '/loans/$id/approve');
                        await load('Requests');
                      }, success: 'Préstamo aprobado.'),
                      _action('Rechazar', () async {
                        await api.call('PATCH', '/loans/$id/reject');
                        await load('Requests');
                      }, success: 'Préstamo rechazado.'),
                    ],
                  ),
                if (tab == 'Requests' && status == 'approved')
                  _action('Registrar devolución', () async {
                    await api.call('POST', '/loans/$id/return');
                    await load('Requests');
                  }, success: 'Devolución registrada.'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget loginView() {
    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (busy) const LinearProgressIndicator(),
            const SizedBox(height: 12),
            const Icon(Icons.auto_stories, size: 90, color: _green),
            const SizedBox(height: 12),
            Text(
              'Bienvenido a BooksMania',
              style: Theme.of(context)
                  .textTheme
                  .headlineMedium
                  ?.copyWith(fontWeight: FontWeight.bold, color: _green),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Accede o regístrate para explorar y gestionar tus libros.',
              style: Theme.of(context).textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  error!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            if (registering) ...[
              TextField(
                controller: name,
                textInputAction: TextInputAction.next,
                decoration: _deco('Nombre completo', Icons.person),
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: email,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: _deco('Correo electrónico', Icons.email),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: password,
              obscureText: true,
              onSubmitted: (_) => run(login),
              decoration: _deco('Contraseña', Icons.lock),
            ),
            const SizedBox(height: 18),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: _green,
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: busy ? null : () => run(login),
              child: Text(registering ? 'Registrarse' : 'Iniciar sesión'),
            ),
            TextButton(
              onPressed: busy
                  ? null
                  : () => setState(() {
                        registering = !registering;
                        error = null;
                      }),
              child: Text(registering ? 'Volver al login' : 'Crear cuenta de estudiante'),
            ),
          ],
        ),
      ),
    );
  }

  Widget mainView() {
    final pages = [
      'Catalog',
      'Historial',
      if (!admin) 'MyBookRequests',
      if (admin) ...['Requests', 'BookRequests', 'Users', 'Dashboard'],
    ];
    return Column(
      children: [
        if (busy) const LinearProgressIndicator(),
        if (error != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Hola, ${user?['full_name'] ?? ''}',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final page in pages)
                ChoiceChip(
                  label: Text(_tabLabels[page] ?? page),
                  selected: tab == page,
                  onSelected: busy ? null : (_) => run(() => load(page)),
                ),
              if (admin)
                ActionChip(
                  label: const Text('Agregar libro'),
                  onPressed: busy ? null : () => editBook(),
                ),
              if (!admin)
                ActionChip(
                  label: const Text('Solicitar libro'),
                  onPressed: busy ? null : () => requestManualBook(),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: search,
                decoration: _deco('Buscar en Open Library', Icons.search),
                onSubmitted: (_) => run(find),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: Text(tabTitle, style: Theme.of(context).textTheme.titleMedium),
        ),
        Expanded(
          child: items.isEmpty
              ? const Center(child: Text('Sin registros.'))
              : ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (context, i) =>
                      tile(Map<String, dynamic>.from(items[i] as Map)),
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('BooksMania'),
        actions: [
          if (user != null)
            IconButton(
              tooltip: 'Mi perfil',
              icon: const Icon(Icons.account_circle),
              onPressed: busy ? null : () => editUser(user!, self: true),
            ),
          if (user != null)
            IconButton(
              tooltip: 'Cerrar sesión',
              icon: const Icon(Icons.logout),
              onPressed: busy ? null : () => run(logout),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 850),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: user == null ? loginView() : mainView(),
            ),
          ),
        ),
      ),
    );
  }
}

/// Diálogo para crear o editar un libro (admin) o solicitar su registro (estudiante).
class _BookDialog extends StatefulWidget {
  final Map<String, dynamic>? book;
  final bool isRequest;

  const _BookDialog({this.book, this.isRequest = false});

  @override
  State<_BookDialog> createState() => _BookDialogState();
}

class _BookDialogState extends State<_BookDialog> {
  late final TextEditingController title;
  late final TextEditingController author;
  late final TextEditingController copies;
  late final TextEditingController coverUrl;
  String? problem;

  @override
  void initState() {
    super.initState();
    final b = widget.book;
    title = TextEditingController(text: b?['title']?.toString() ?? '');
    author = TextEditingController(text: b?['author']?.toString() ?? '');
    copies = TextEditingController(text: b?['copies']?.toString() ?? '1');
    coverUrl = TextEditingController(
      text: (b?['cover_url'] ?? b?['coverUrl'] ?? '').toString(),
    );
  }

  @override
  void dispose() {
    title.dispose();
    author.dispose();
    copies.dispose();
    coverUrl.dispose();
    super.dispose();
  }

  void fail(String message) => setState(() => problem = message);

  void save() {
    final t = title.text.trim();
    final a = author.text.trim();
    final cover = coverUrl.text.trim();
    if (t.isEmpty) return fail('Escribe el título del libro.');
    if (a.isEmpty) return fail('Escribe el autor del libro.');

    int? parsedCopies;
    if (!widget.isRequest) {
      parsedCopies = int.tryParse(copies.text.trim());
      if (parsedCopies == null || parsedCopies < 1 || parsedCopies > 1000) {
        return fail('Escribe una cantidad válida de copias (entre 1 y 1000).');
      }
    }

    if (cover.isNotEmpty) {
      final uri = Uri.tryParse(cover);
      if (uri == null ||
          !(uri.scheme == 'http' || uri.scheme == 'https') ||
          uri.host.isEmpty) {
        return fail('Escribe una URL válida de portada (http:// o https://).');
      }
    }

    Navigator.pop(context, <String, dynamic>{
      'title': t,
      'author': a,
      if (!widget.isRequest) 'copies': parsedCopies,
      if (cover.isNotEmpty) 'coverUrl': cover,
    });
  }

  @override
  Widget build(BuildContext context) {
    final dialogTitle = widget.isRequest
        ? 'Solicitar registro de libro'
        : (widget.book == null ? 'Agregar libro' : 'Editar libro');
    return AlertDialog(
      title: Text(dialogTitle),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (problem != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    problem!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ),
              TextField(controller: title, decoration: _deco('Título')),
              const SizedBox(height: 12),
              TextField(controller: author, decoration: _deco('Autor')),
              if (!widget.isRequest) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: copies,
                  keyboardType: TextInputType.number,
                  decoration: _deco('Copias'),
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                controller: coverUrl,
                keyboardType: TextInputType.url,
                decoration: _deco('URL de portada (opcional)'),
              ),
              if (widget.isRequest)
                const Padding(
                  padding: EdgeInsets.only(top: 10),
                  child: Text(
                    'Tu solicitud será revisada por un administrador, quien definirá la cantidad de copias al aprobarla.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: save,
          child: Text(widget.isRequest ? 'Enviar solicitud' : 'Guardar'),
        ),
      ],
    );
  }
}

/// Diálogo para que el administrador ingrese la cantidad de copias al aprobar un libro.
class _ApproveCopiesDialog extends StatefulWidget {
  final String title;
  final String author;

  const _ApproveCopiesDialog({required this.title, required this.author});

  @override
  State<_ApproveCopiesDialog> createState() => _ApproveCopiesDialogState();
}

class _ApproveCopiesDialogState extends State<_ApproveCopiesDialog> {
  final copies = TextEditingController(text: '1');
  String? problem;

  @override
  void dispose() {
    copies.dispose();
    super.dispose();
  }

  void confirm() {
    final parsed = int.tryParse(copies.text.trim());
    if (parsed == null || parsed < 1 || parsed > 1000) {
      setState(() => problem = 'Ingresa una cantidad válida de copias (entre 1 y 1000).');
      return;
    }
    Navigator.pop(context, parsed);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Aprobar registro de libro'),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.title, style: Theme.of(context).textTheme.titleMedium),
            Text(widget.author),
            const SizedBox(height: 12),
            if (problem != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  problem!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            TextField(
              controller: copies,
              autofocus: true,
              keyboardType: TextInputType.number,
              onSubmitted: (_) => confirm(),
              decoration: _deco('Cantidad de copias', Icons.numbers),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: confirm,
          child: const Text('Aprobar y añadir'),
        ),
      ],
    );
  }
}

/// Diálogo para editar un usuario (administrador) o el propio perfil (self).
class _UserDialog extends StatefulWidget {
  final Map<String, dynamic> target;
  final bool self;
  final bool canDelete;

  const _UserDialog({required this.target, required this.self, this.canDelete = false});

  @override
  State<_UserDialog> createState() => _UserDialogState();
}

class _UserDialogState extends State<_UserDialog> {
  late final TextEditingController name;
  late final TextEditingController email;
  late final TextEditingController current;
  late final TextEditingController newPass;
  String role = 'student';
  String? problem;

  @override
  void initState() {
    super.initState();
    final t = widget.target;
    name = TextEditingController(text: (t['full_name'] ?? '').toString());
    email = TextEditingController(text: (t['email'] ?? '').toString());
    current = TextEditingController();
    newPass = TextEditingController();
    role = t['role'] == 'admin' ? 'admin' : 'student';
  }

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    current.dispose();
    newPass.dispose();
    super.dispose();
  }

  void fail(String message) => setState(() => problem = message);

  void save() {
    final mail = email.text.trim();
    if (name.text.trim().length < 2) return fail('Escribe un nombre válido (mínimo 2 letras).');
    if (!mail.contains('@') || mail.length < 5) return fail('Escribe un correo válido.');
    if (newPass.text.isNotEmpty && newPass.text.length < 8) {
      return fail('La nueva contraseña debe tener al menos 8 caracteres.');
    }
    final oldMail = (widget.target['email'] ?? '').toString().toLowerCase();
    final emailChanged = mail.toLowerCase() != oldMail;
    if (widget.self && (newPass.text.isNotEmpty || emailChanged) && current.text.isEmpty) {
      return fail('Escribe tu contraseña actual para cambiar el correo o la contraseña.');
    }
    Navigator.pop(context, <String, dynamic>{
      'fullName': name.text.trim(),
      'email': mail,
      if (newPass.text.isNotEmpty) 'password': newPass.text,
      if (widget.self && current.text.isNotEmpty) 'currentPassword': current.text,
      if (!widget.self) 'role': role,
    });
  }

  void deleteAccount() {
    if (current.text.isEmpty) {
      return fail('Escribe tu contraseña actual para eliminar tu cuenta.');
    }
    Navigator.pop(context, <String, dynamic>{
      '_delete': true,
      'currentPassword': current.text,
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.self ? 'Mi perfil' : 'Editar usuario'),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (problem != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    problem!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ),
              TextField(controller: name, decoration: _deco('Nombre completo', Icons.person)),
              const SizedBox(height: 12),
              TextField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                decoration: _deco('Correo electrónico', Icons.email),
              ),
              if (!widget.self) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Estudiante'),
                      selected: role == 'student',
                      onSelected: (_) => setState(() => role = 'student'),
                    ),
                    ChoiceChip(
                      label: const Text('Administrador'),
                      selected: role == 'admin',
                      onSelected: (_) => setState(() => role = 'admin'),
                    ),
                  ],
                ),
              ],
              if (widget.self) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: current,
                  obscureText: true,
                  decoration: _deco('Contraseña actual', Icons.lock_outline),
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                controller: newPass,
                obscureText: true,
                decoration: _deco('Nueva contraseña (opcional)', Icons.lock),
              ),
              if (widget.self)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    'La contraseña actual solo es necesaria para cambiar el correo, '
                    'la contraseña o eliminar tu cuenta.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        if (widget.canDelete)
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
            onPressed: deleteAccount,
            child: const Text('Eliminar mi cuenta'),
          ),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(onPressed: save, child: const Text('Guardar')),
      ],
    );
  }
}
