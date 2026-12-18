import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

/// The script of the step of `deploy-preview.yml` that decides whether what
/// a pull request built is published, exactly as the workflow holds it.
String _acceptingStep() {
  final workflow = loadYaml(
    File('.github/workflows/deploy-preview.yml').readAsStringSync(),
  ) as YamlMap;
  final jobs = workflow['jobs'] as YamlMap;
  final deploy = jobs['deploy'] as YamlMap;
  final steps = (deploy['steps'] as YamlList).cast<YamlMap>();
  return steps.singleWhere((step) => step['id'] == 'build')['run'] as String;
}

void main() {
  group('the step of deploy-preview.yml that accepts a build', () {
    const commit = '3d3c42e5aac5ba805825da76410c181273ba90b1';
    late Directory sandbox;

    setUp(() {
      sandbox = Directory.systemTemp.createTempSync('deploy_preview');
      Directory('${sandbox.path}/work').createSync();
      Directory('${sandbox.path}/bin').createSync();
      File('${sandbox.path}/step.sh').writeAsStringSync(_acceptingStep());
      // GitHub answers with the head commit that the test chooses.
      final gh = File('${sandbox.path}/bin/gh')
        ..writeAsStringSync('#!/bin/sh\necho "\$HEAD_OF_THE_PULL_REQUEST"\n');
      Process.runSync('chmod', ['+x', gh.path]);
    });

    tearDown(() => sandbox.deleteSync(recursive: true));

    /// Runs the step on a build that handed over [number], as GitHub runs it.
    ///
    /// [pullRequests] is what GitHub lists for the run that built it, and
    /// [headOfThePullRequest] the commit the pull request is at.
    ProcessResult accept({
      String? number = '12',
      String pullRequests = '[{"number": 7}, {"number": 12}]',
      String headOfThePullRequest = commit,
      void Function(Directory web)? tamper,
    }) {
      final handed = Directory('${sandbox.path}/temp/preview/web')
        ..createSync(recursive: true);
      File('${handed.path}/index.html').writeAsStringSync('<!DOCTYPE html>');
      if (number != null) {
        File('${handed.parent.path}/number').writeAsStringSync('$number\n');
      }
      tamper?.call(handed);
      return Process.runSync(
        'bash',
        ['-e', '${sandbox.path}/step.sh'],
        workingDirectory: '${sandbox.path}/work',
        environment: {
          'PATH': '${sandbox.path}/bin:${Platform.environment['PATH']}',
          'RUNNER_TEMP': '${sandbox.path}/temp',
          'GITHUB_OUTPUT': '${sandbox.path}/output',
          'GITHUB_REPOSITORY': 'octo/pokedex',
          'GH_TOKEN': 'none',
          'HEAD_SHA': commit,
          'PULL_REQUESTS': pullRequests,
          'HEAD_OF_THE_PULL_REQUEST': headOfThePullRequest,
        },
      );
    }

    String output() {
      final file = File('${sandbox.path}/output');
      return file.existsSync() ? file.readAsStringSync() : '';
    }

    bool published() =>
        Directory('${sandbox.path}/work/build/web').existsSync();

    void expectRejected(ProcessResult result) {
      expect(result.exitCode, isNot(0));
      expect(output(), isEmpty);
      expect(published(), isFalse);
    }

    test('AC-E12 accepts the build of a pull request of the run', () {
      final result = accept();

      expect(result.exitCode, equals(0), reason: '${result.stderr}');
      expect(output(), equals('number=12\n'));
      expect(published(), isTrue);
    });

    for (final (number, why) in [
      ('005', 'starts with a zero'),
      ('0', 'is zero'),
      ('-12', 'is negative'),
      ('12; touch pwned', 'carries a command'),
      ('12\n7', 'has two lines'),
      ('', 'is empty'),
      ('live', 'names the live channel'),
    ]) {
      test('AC-E12 rejects a number that $why', () {
        expectRejected(accept(number: number));
      });
    }

    test('AC-E12 rejects a build without a number', () {
      expectRejected(accept(number: null));
    });

    test('AC-E12 rejects the number of a pull request of another run', () {
      expectRejected(accept(number: '5', pullRequests: '[{"number": 12}]'));
    });

    for (final (pullRequests, what) in [
      ('[]', 'an empty list'),
      ('', 'nothing'),
      ('null', 'null'),
      ('{"number": 12}', 'something that is not a list'),
    ]) {
      test('AC-E12 rejects every build when GitHub lists $what', () {
        expectRejected(accept(pullRequests: pullRequests));
      });
    }

    test('AC-E12 rejects a build of a commit the pull request left', () {
      expectRejected(accept(headOfThePullRequest: 'another commit'));
    });

    test('AC-E12 rejects a build that holds a link', () {
      final result = accept(
        tamper: (web) => Link('${web.path}/passwd').createSync('/etc/passwd'),
      );

      expectRejected(result);
    });
  });
}
