import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:teacher_sathi/core/session.dart';
import 'package:teacher_sathi/services/api.dart';

void main() {
  const host = 'https://school.example';
  test('only the hosted dashboard alias skips the 308 redirect', () {
    const hosted = 'https://www.teachersathi.xyz';
    expect(dashboardUrl('https://teachersathi.xyz/api/app/'), hosted);
    expect(dashboardUrl('https://teachersathi.xyz:443'), hosted);
    expect(dashboardUrl('http://teachersathi.xyz'), hosted);
    expect(dashboardUrl(hosted), hosted);
    for (final other in [
      'https://teachersathi.xyz:8443',
      'https://school.teachersathi.xyz',
      'https://teachersathi.xyz.example',
    ]) {
      expect(dashboardUrl(other), other);
    }
  });

  test('a custom school redirect never receives the login code', () async {
    var requests = 0;
    final api = Api(
      host,
      client: MockClient((req) async {
        requests++;
        expect(req.url.origin, host);
        return http.Response(
          'Redirecting...',
          308,
          headers: {'location': 'https://other.example/api/app/login'},
        );
      }),
    );
    addTearDown(api.close);
    await expectLater(
      api.login('teacher@example.invalid', '123456'),
      throwsA(
        isA<ApiException>()
            .having((e) => e.status, 'status', 308)
            .having((e) => e.message, 'message', contains('dashboard URL')),
      ),
    );
    expect(requests, 1);
  });

  test('school addresses use the dashboard origin', () {
    expect(dashboardUrl(' $host/api/app/ '), host);
    expect(dashboardUrl('http://10.0.2.2:3000/'), 'http://10.0.2.2:3000');
    for (final invalid in [
      'localhost',
      'ftp://school.example',
      '$host/login',
      '$host?x=1',
      'https://a:b@school.example',
    ]) {
      expect(dashboardUrl(invalid), isNull);
    }
  });

  test('request code and login use the Next.js email OTP contract', () async {
    const email = 'teacher@example.invalid';
    final api = Api(
      host,
      client: MockClient((req) async {
        expect(req.method, 'POST');
        expect(req.headers.containsKey('Authorization'), isFalse);
        if (req.url.path == '/api/app/login/code') {
          expect(jsonDecode(req.body), {'email': email});
          return http.Response('{"sent":true}', 200);
        }
        expect(req.url.path, '/api/app/login');
        expect(jsonDecode(req.body), {'email': email, 'code': '123456'});
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'token': 'sample',
              'teacher': {'name': 'सीता', 'email': email},
            }),
          ),
          200,
        );
      }),
    );
    addTearDown(api.close);
    await api.requestCode(email);
    expect(await api.login(email, '123456'), (
      token: 'sample',
      name: 'सीता',
      email: email,
    ));
  });

  test('a web page cannot be mistaken for a sent code', () async {
    final api = Api(
      host,
      client: MockClient((_) async => http.Response('<html></html>', 200)),
    );
    addTearDown(api.close);
    await expectLater(
      api.requestCode('a@example.invalid'),
      throwsA(isA<ApiException>()),
    );
  });

  test('a refresh uses the bearer token and surfaces 401', () async {
    final api = Api(
      host,
      token: 'sample',
      client: MockClient((req) async {
        expect(req.method, 'GET');
        expect(req.url.path, '/api/app/sync');
        expect(req.headers['Authorization'], 'Bearer sample');
        return http.Response('{"error":"Please log in again."}', 401);
      }),
    );
    addTearDown(api.close);
    await expectLater(
      api.sync({'marks': []}),
      throwsA(
        isA<ApiException>().having((e) => e.loggedOut, 'expired', isTrue),
      ),
    );
  });

  test(
    'large offline queues send exams first and preserve rejection messages',
    () async {
      final sizes = <String>[];
      final api = Api(
        host,
        token: 'sample',
        client: MockClient((req) async {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          final key = body.keys.single;
          sizes.add('$key/${body[key].length}');
          return http.Response(
            jsonEncode({
              'serverTime': sizes.length,
              'rejected': [
                if (sizes.length == 2)
                  {'kind': 'mark', 'id': 'test/1', 'reason': 'Removed'},
              ],
            }),
            200,
          );
        }),
      );
      addTearDown(api.close);
      final reply = await api.sync({
        'exams': [
          {'id': 'test'},
        ],
        'deletedExams': [],
        'marks': List.generate(
          5001,
          (i) => {'examId': 'test', 'studentId': i + 1},
        ),
      });
      expect(sizes, ['exams/1', 'marks/5000', 'marks/1']);
      expect(reply['serverTime'], 3);
      expect(reply['rejected'].single['reason'], 'Removed');
    },
  );
}
