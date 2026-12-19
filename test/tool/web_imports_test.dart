import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/web_imports.dart';

void main() {
  group('nativeImportsOnTheWeb', () {
    late Directory root;

    setUp(() {
      root = Directory.systemTemp.createTempSync('web_imports_test');
      addTearDown(() => root.deleteSync(recursive: true));
    });

    void write(String path, String content) => File('${root.path}/$path')
      ..createSync(recursive: true)
      ..writeAsStringSync(content);

    /// An app whose main imports [dependencies], the file of the composition,
    /// and a package of the workspace.
    void writeApp(String dependencies) {
      write('pubspec.yaml', 'name: app\nworkspace:\n  - packages/data\n');
      write('packages/data/pubspec.yaml', 'name: data\n');
      write('packages/data/lib/data.dart', "import 'dart:convert';\n");
      write(
        'lib/main.dart',
        "import 'package:app/app/dependencies.dart';\n"
            "import 'package:data/data.dart';\n\nvoid main() {}\n",
      );
      write('lib/app/dependencies.dart', dependencies);
    }

    test('G-A8 passes an app that reaches only libraries of the web', () {
      writeApp("import 'dart:async';\nimport 'package:http/http.dart';\n");

      expect(nativeImportsOnTheWeb(root), isEmpty);
    });

    test('G-A8 detects dart:io, which compiles for the web and fails when it '
        'runs', () {
      writeApp("import 'dart:io';\n\nfinal mobile = Platform.isAndroid;\n");

      expect(
        nativeImportsOnTheWeb(root),
        equals(['lib/app/dependencies.dart imports dart:io']),
      );
    });

    test('G-A8 detects the native SQLite of drift, which needs dart:ffi', () {
      writeApp("import 'package:drift/native.dart';\n");

      expect(
        nativeImportsOnTheWeb(root),
        equals(['lib/app/dependencies.dart imports package:drift/native.dart']),
      );
    });

    test('G-A8 detects the HTTP client of dart:io', () {
      writeApp("import 'package:http/io_client.dart';\n");

      expect(
        nativeImportsOnTheWeb(root),
        equals([
          'lib/app/dependencies.dart imports package:http/io_client.dart',
        ]),
      );
    });

    test('G-A8 takes the branch of the web of a conditional import', () {
      writeApp(
        "import 'platform/io.dart'\n"
        "    if (dart.library.js_interop) 'platform/web.dart' as platform;\n",
      );
      write('lib/app/platform/io.dart', "import 'dart:io';\n");
      write('lib/app/platform/web.dart', "import 'dart:ffi';\n");

      expect(
        nativeImportsOnTheWeb(root),
        equals(['lib/app/platform/web.dart imports dart:ffi']),
      );
    });

    test('G-A8 keeps the default of a conditional import that names only '
        'libraries of Android and iOS', () {
      writeApp("export 'stub.dart' if (dart.library.io) 'native.dart';\n");
      write('lib/app/stub.dart', "import 'package:http/io_client.dart';\n");
      write('lib/app/native.dart', "import 'dart:io';\n");

      expect(
        nativeImportsOnTheWeb(root),
        equals(['lib/app/stub.dart imports package:http/io_client.dart']),
      );
    });

    test('G-A8 follows the packages of the workspace', () {
      writeApp("import 'dart:async';\n");
      write('packages/data/lib/data.dart', "import 'src/files.dart';\n");
      write('packages/data/lib/src/files.dart', "import 'dart:io';\n");

      expect(
        nativeImportsOnTheWeb(root),
        equals(['packages/data/lib/src/files.dart imports dart:io']),
      );
    });

    test('G-A8 ignores what the web build does not reach', () {
      writeApp("import 'dart:async';\n");
      write('lib/app/unused.dart', "import 'dart:io';\n");

      expect(nativeImportsOnTheWeb(root), isEmpty);
    });
  });

  group('platformCodeOutsideApp', () {
    late Directory root;

    setUp(() {
      root = Directory.systemTemp.createTempSync('web_imports_test');
      addTearDown(() => root.deleteSync(recursive: true));
      write(root, 'pubspec.yaml', 'name: app\nworkspace:\n  - packages/ui\n');
      write(root, 'packages/ui/pubspec.yaml', 'name: ui\n');
      write(root, 'lib/main.dart', 'void main() {}\n');
      write(
        root,
        'lib/app/dependencies.dart',
        "import 'platform/io.dart' if (dart.library.js_interop) "
            "'platform/platform_web.dart';\n",
      );
      write(root, 'lib/app/platform/platform_web.dart', '');
    });

    test('G-A8 lets lib/app/ hold the code of each platform', () {
      expect(platformCodeOutsideApp(root), isEmpty);
    });

    test('G-A8 detects code only for the web in a package of the '
        'workspace', () {
      write(root, 'packages/ui/lib/src/sown_web.dart', '');

      const problem =
          'packages/ui/lib/src/sown_web.dart is code only for the web '
          'outside lib/app/';

      expect(platformCodeOutsideApp(root), equals([problem]));
    });

    test('G-A8 detects code only for the web in a feature', () {
      write(root, 'lib/pokedex/view/list_web.dart', '');

      const problem =
          'lib/pokedex/view/list_web.dart is code only for the web outside '
          'lib/app/';

      expect(platformCodeOutsideApp(root), equals([problem]));
    });

    test('G-A8 detects a conditional import outside lib/app/', () {
      write(
        root,
        'packages/ui/lib/ui.dart',
        "export 'src/a.dart' if (dart.library.io) 'src/b.dart';\n",
      );

      const problem =
          'packages/ui/lib/ui.dart chooses its code by platform outside '
          'lib/app/';

      expect(platformCodeOutsideApp(root), equals([problem]));
    });

    test('G-A8 does not take a conditional import in a comment', () {
      write(
        root,
        'packages/ui/lib/ui.dart',
        "// import 'a.dart' if (dart.library.io) 'b.dart';\n"
            "/* export 'c.dart' if (dart.library.io) 'd.dart'; */\n",
      );

      expect(platformCodeOutsideApp(root), isEmpty);
    });
  });

  group('importsOf', () {
    test('G-A8 reads every library that a file imports, with each branch, '
        'and none from its comments or its strings', () {
      const source = '''
// import 'package:a/commented.dart';
/* import 'package:a/blocked.dart'; */
import 'package:a/real.dart';
import 'io.dart' if (dart.library.js_interop) 'web.dart' as platform;
export "src/exported.dart" show A;
const text = "import 'package:a/string.dart';";
''';

      expect(
        importsOf(source),
        equals([
          'package:a/real.dart',
          'io.dart',
          'web.dart',
          'src/exported.dart',
        ]),
      );
    });
  });
}

void write(Directory root, String path, String content) =>
    File('${root.path}/$path')
      ..createSync(recursive: true)
      ..writeAsStringSync(content);
