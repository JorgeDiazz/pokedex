import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The headers that firebase.json gives every answer.
const _served = {
  'cross-origin-opener-policy': 'same-origin',
  'cross-origin-embedder-policy': 'require-corp',
  'cache-control': 'no-cache',
};

void main() {
  // The script asks a site over HTTP. Here the site is a server of the test,
  // on this machine, that answers the way firebase.json makes Hosting
  // answer, except for the worker, whose answer each test chooses.
  group('check_hosting.sh', () {
    late HttpServer site;
    late Map<String, String>? worker;
    late int workerMissesFirst;

    setUp(() async {
      worker = {..._served, 'content-type': 'text/javascript; charset=utf-8'};
      workerMissesFirst = 0;
      site = await HttpServer.bind(InternetAddress.loopbackIPv4, 0)
        ..listen((request) async {
          final response = request.response;
          final (status, headers, body) = switch (request.uri.path) {
            '/' || '/pokemon/25' || '/index.html' => (
              200,
              {..._served, 'content-type': 'text/html; charset=utf-8'},
              '<!DOCTYPE html>',
            ),
            '/precache_manifest.json' => (
              200,
              {..._served, 'content-type': 'application/json'},
              jsonEncode({
                'version': 1,
                'entries': [
                  {
                    'url': 'index.html',
                    'hash': '0123abcd',
                    'size': 15,
                    'urlHashed': false,
                  },
                ],
              }),
            ),
            '/service_worker.js'
                when worker != null && workerMissesFirst-- <= 0 =>
              (200, worker!, '//'),
            _ => (404, _served, 'Not found'),
          };
          response.statusCode = status;
          headers.forEach(response.headers.set);
          response.write(body);
          await response.close();
        });
    });

    tearDown(() => site.close(force: true));

    Future<ProcessResult> check({Map<String, String>? environment}) =>
        Process.run('bash', [
          'tool/check_hosting.sh',
          'http://${site.address.address}:${site.port}',
        ], environment: environment);

    test('AC-O11 passes a site that serves the service worker of the app '
        'for the browser to check it on every load', () async {
      final result = await check();

      expect(result.exitCode, equals(0), reason: '${result.stderr}');
    });

    test('AC-O11 fails a site that lets the browser keep the service worker '
        'for long', () async {
      worker = {...?worker, 'cache-control': 'public, max-age=86400'};

      final result = await check();

      expect(result.exitCode, equals(1));
      expect(result.stderr, contains('/service_worker.js'));
    });

    test('AC-O11 fails a site that serves the service worker without the '
        'isolation of the origin', () async {
      worker = {...?worker}..remove('cross-origin-embedder-policy');

      final result = await check();

      expect(result.exitCode, equals(1));
      expect(result.stderr, contains('/service_worker.js'));
    });

    test('AC-O11 fails a site that serves the service worker as something '
        'other than JavaScript', () async {
      worker = {...?worker, 'content-type': 'text/html; charset=utf-8'};

      final result = await check();

      expect(result.exitCode, equals(1));
      expect(result.stderr, contains('/service_worker.js'));
    });

    test('AC-E12 waits for a deploy that is still reaching the edge when '
        'it is told to try again', () async {
      // Right after a deploy, the edge may still answer a new file with the
      // 404 of the build before it.
      workerMissesFirst = 1;

      final result = await check(
        environment: {'CHECK_HOSTING_ATTEMPTS': '3', 'CHECK_HOSTING_WAIT': '0'},
      );

      expect(result.exitCode, equals(0), reason: '${result.stderr}');
    });

    test('AC-E12 fails on the first attempt when it is not told to try '
        'again', () async {
      workerMissesFirst = 1;

      final result = await check();

      expect(result.exitCode, equals(1));
      expect(result.stderr, contains('/service_worker.js'));
    });

    test('AC-E12 still fails a broken site after every attempt', () async {
      worker = null;

      final result = await check(
        environment: {'CHECK_HOSTING_ATTEMPTS': '3', 'CHECK_HOSTING_WAIT': '0'},
      );

      expect(result.exitCode, equals(1));
      expect(result.stderr, contains('/service_worker.js'));
    });

    test('AC-O11 fails a site without the service worker', () async {
      worker = null;

      final result = await check();

      expect(result.exitCode, equals(1));
      expect(result.stderr, contains('/service_worker.js'));
    });
  });
}
