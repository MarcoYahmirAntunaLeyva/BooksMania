import 'package:material_ui/material_ui.dart';

import 'core/api.dart';
import 'features/library_page.dart';

void main() => runApp(const LibraryApp());

class LibraryApp extends StatelessWidget {
  const LibraryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'BooksMania',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff175b48)),
        scaffoldBackgroundColor: const Color(0xfff7f4eb),
      ),
      home: LibraryPage(api: Api()),
    );
  }
}
