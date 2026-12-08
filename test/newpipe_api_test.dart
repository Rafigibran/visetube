import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:visetube/data/newpipe_api.dart';

Map<String, dynamic> _videoRenderer({
  String videoId = 'vidcontoh01',
  String title = 'Video Contoh Satu',
}) {
  return <String, dynamic>{
    'videoId': videoId,
    'title': <String, dynamic>{
      'runs': <dynamic>[
        <String, dynamic>{'text': title},
      ],
    },
    'longBylineText': <String, dynamic>{
      'runs': <dynamic>[
        <String, dynamic>{
          'text': 'Channel Contoh',
          'navigationEndpoint': <String, dynamic>{
            'browseEndpoint': <String, dynamic>{'browseId': 'UCcontoh'},
          },
        },
      ],
    },
    'lengthText': <String, dynamic>{'simpleText': '12:34'},
    'viewCountText': <String, dynamic>{'simpleText': '45 rb x ditonton'},
    'publishedTimeText': <String, dynamic>{'simpleText': '2 hari lalu'},
    'thumbnail': <String, dynamic>{
      'thumbnails': <dynamic>[
        <String, dynamic>{'url': '//i.ytimg.com/vi/$videoId/default.jpg'},
        <String, dynamic>{
          'url': 'https://i.ytimg.com/vi/$videoId/hqdefault.jpg',
        },
      ],
    },
    'detailedMetadataSnippets': <dynamic>[
      <String, dynamic>{
        'snippetText': <String, dynamic>{
          'runs': <dynamic>[
            <String, dynamic>{'text': 'Deskripsi contoh'},
          ],
        },
      },
    ],
  };
}

Map<String, dynamic> _searchBody() {
  return <String, dynamic>{
    'contents': <String, dynamic>{
      'twoColumnSearchResultsRenderer': <String, dynamic>{
        'primaryContents': <String, dynamic>{
          'sectionListRenderer': <String, dynamic>{
            'contents': <dynamic>[
              <String, dynamic>{
                'itemSectionRenderer': <String, dynamic>{
                  'contents': <dynamic>[
                    <String, dynamic>{'videoRenderer': _videoRenderer()},
                    <String, dynamic>{
                      'reelItemRenderer': <String, dynamic>{
                        'videoId': 'shortcontoh1',
                        'headline': <String, dynamic>{
                          'simpleText': 'Short Contoh',
                        },
                        'viewCountText': <String, dynamic>{
                          'simpleText': '1,2 jt x ditonton',
                        },
                        'thumbnail': <String, dynamic>{
                          'thumbnails': <dynamic>[
                            <String, dynamic>{
                              'url': 'https://example.test/short.jpg',
                            },
                          ],
                        },
                      },
                    },
                    <String, dynamic>{
                      'channelRenderer': <String, dynamic>{
                        'channelId': 'UCcontoh',
                        'title': <String, dynamic>{
                          'simpleText': 'Channel Contoh',
                        },
                      },
                    },
                  ],
                },
              },
              <String, dynamic>{
                'itemSectionRenderer': <String, dynamic>{
                  'contents': <dynamic>[
                    <String, dynamic>{
                      'continuationItemRenderer': <String, dynamic>{
                        'continuationEndpoint': <String, dynamic>{
                          'continuationCommand': <String, dynamic>{
                            'token': 'TOKEN123',
                          },
                        },
                      },
                    },
                  ],
                },
              },
            ],
          },
        },
      },
    },
  };
}

Map<String, dynamic> _trendingBody() {
  return <String, dynamic>{
    'contents': <String, dynamic>{
      'twoColumnBrowseResultsRenderer': <String, dynamic>{
        'richGridRenderer': <String, dynamic>{
          'contents': <dynamic>[
            <String, dynamic>{
              'richItemRenderer': <String, dynamic>{
                'content': <String, dynamic>{
                  'videoRenderer': _videoRenderer(
                    videoId: 'vidcontoh02',
                    title: 'Video Trending Contoh',
                  ),
                },
              },
            },
            <String, dynamic>{
              'richItemRenderer': <String, dynamic>{
                'content': <String, dynamic>{
                  'shortsLockupViewModel': <String, dynamic>{
                    'overlayMetadata': <String, dynamic>{
                      'primaryText': <String, dynamic>{
                        'content': 'Short Lockup',
                      },
                      'secondaryText': <String, dynamic>{
                        'content': '10 rb x ditonton',
                      },
                    },
                    'onTap': <String, dynamic>{
                      'innertubeCommand': <String, dynamic>{
                        'reelWatchEndpoint': <String, dynamic>{
                          'videoId': 'lockupshort1',
                        },
                      },
                    },
                    'thumbnail': <String, dynamic>{
                      'sources': <dynamic>[
                        <String, dynamic>{'url': '//example.test/lockup.jpg'},
                      ],
                    },
                  },
                },
              },
            },
          ],
        },
      },
    },
  };
}

Map<String, dynamic> _playerBody({bool ciphered = false}) {
  final formats = ciphered
      ? <dynamic>[
          <String, dynamic>{
            'itag': 18,
            'mimeType': 'video/mp4',
            'signatureCipher':
                'url=https%3A%2F%2Fexample.test%2Fv.mp4&s=abc&sp=sig',
            'bitrate': 500000,
          },
        ]
      : <dynamic>[
          <String, dynamic>{
            'itag': 18,
            'mimeType': 'video/mp4; codecs="avc1.42001E, mp4a.40.2"',
            'url': 'https://example.test/video.mp4',
            'bitrate': 500000,
          },
        ];
  return <String, dynamic>{
    'playabilityStatus': <String, dynamic>{'status': 'OK'},
    'videoDetails': <String, dynamic>{
      'videoId': 'vidcontoh01',
      'title': 'Video Contoh Satu',
      'author': 'Channel Contoh',
      'channelId': 'UCcontoh',
      'lengthSeconds': '95',
      'viewCount': '1234',
      'shortDescription': 'Deskripsi player contoh',
      'thumbnail': <String, dynamic>{
        'thumbnails': <dynamic>[
          <String, dynamic>{'url': 'https://example.test/t.jpg'},
        ],
      },
    },
    'streamingData': <String, dynamic>{
      'formats': formats,
      'adaptiveFormats': <dynamic>[],
    },
  };
}

Map<String, dynamic> _playerBodyCustom({
  List<Map<String, dynamic>> formats = const <Map<String, dynamic>>[],
  List<Map<String, dynamic>> adaptiveFormats = const <Map<String, dynamic>>[],
  String? hlsManifestUrl,
  String? dashManifestUrl,
}) {
  final streamingData = <String, dynamic>{
    'formats': formats,
    'adaptiveFormats': adaptiveFormats,
  };
  if (hlsManifestUrl != null) {
    streamingData['hlsManifestUrl'] = hlsManifestUrl;
  }
  if (dashManifestUrl != null) {
    streamingData['dashManifestUrl'] = dashManifestUrl;
  }
  return <String, dynamic>{
    'playabilityStatus': <String, dynamic>{'status': 'OK'},
    'videoDetails': <String, dynamic>{
      'videoId': 'vidcontoh01',
      'title': 'Video Contoh Satu',
      'author': 'Channel Contoh',
      'channelId': 'UCcontoh',
      'lengthSeconds': '95',
      'viewCount': '1234',
      'shortDescription': 'Deskripsi player contoh',
      'thumbnail': <String, dynamic>{
        'thumbnails': <dynamic>[
          <String, dynamic>{'url': 'https://example.test/t.jpg'},
        ],
      },
    },
    'streamingData': streamingData,
  };
}

Map<String, dynamic> _unplayableBody() {
  return <String, dynamic>{
    'playabilityStatus': <String, dynamic>{
      'status': 'UNPLAYABLE',
      'reason': 'Halaman perlu dimuat ulang.',
    },
    'videoDetails': <String, dynamic>{'videoId': 'vidcontoh01'},
  };
}

Map<String, dynamic> _continuationBody() {
  return <String, dynamic>{
    'onResponseReceivedCommands': <dynamic>[
      <String, dynamic>{
        'appendContinuationItemsAction': <String, dynamic>{
          'continuationItems': <dynamic>[
            <String, dynamic>{
              'itemSectionRenderer': <String, dynamic>{
                'contents': <dynamic>[
                  <String, dynamic>{
                    'videoRenderer': _videoRenderer(
                      videoId: 'vidcontoh03',
                      title: 'Video Lanjutan',
                    ),
                  },
                ],
              },
            },
            <String, dynamic>{
              'continuationItemRenderer': <String, dynamic>{
                'continuationEndpoint': <String, dynamic>{
                  'continuationCommand': <String, dynamic>{'token': 'TOKEN2'},
                },
              },
            },
          ],
        },
      },
    ],
  };
}

void main() {
  group('helper parsing Innertube', () {
    test('innertubeText menggabung runs dan membaca simpleText', () {
      expect(
        innertubeText(<String, dynamic>{
          'runs': <dynamic>[
            <String, dynamic>{'text': 'A'},
            <String, dynamic>{'text': 'B'},
          ],
        }),
        'AB',
      );
      expect(innertubeText(<String, dynamic>{'simpleText': 'Saja'}), 'Saja');
      expect(innertubeText(null), '');
    });

    test('innertubeFixThumbnailUrl menormalkan skema', () {
      expect(
        innertubeFixThumbnailUrl('//example.test/a.jpg'),
        'https://example.test/a.jpg',
      );
      expect(
        innertubeFixThumbnailUrl('http://example.test/a.jpg'),
        'https://example.test/a.jpg',
      );
      expect(
        innertubeFixThumbnailUrl('https://example.test/a.jpg'),
        'https://example.test/a.jpg',
      );
    });

    test('innertubeParseViewCount membaca rb, jt, K, dan M', () {
      expect(innertubeParseViewCount('45 rb x ditonton'), 45000);
      expect(innertubeParseViewCount('1,2 jt x ditonton'), 1200000);
      expect(innertubeParseViewCount('210K views'), 210000);
      expect(innertubeParseViewCount('1.2M views'), 1200000);
      expect(innertubeParseViewCount('1,234 views'), 1234);
      expect(innertubeParseViewCount('No views'), 0);
      expect(innertubeParseViewCount(null), 0);
    });

    test('innertubeParseDuration membaca jam, menit, dan detik', () {
      expect(innertubeParseDuration('12:34').inSeconds, 754);
      expect(innertubeParseDuration('1:02:03').inSeconds, 3723);
      expect(innertubeParseDuration('95').inSeconds, 95);
      expect(innertubeParseDuration('SHORTS'), Duration.zero);
      expect(innertubeParseDuration(null), Duration.zero);
    });

    test('buildInnertubeRequestBody memakai context WEB id/ID', () {
      final body = buildInnertubeRequestBody(
        clientVersion: '9.9.9',
        query: 'contoh',
      );
      final client = body['context']['client'] as Map<String, dynamic>;
      expect(client['hl'], 'id');
      expect(client['gl'], 'ID');
      expect(client['clientName'], 'WEB');
      expect(client['clientVersion'], '9.9.9');
      expect(client['platform'], 'DESKTOP');
      expect(body['query'], 'contoh');
    });

    test('buildInnertubeRequestBody player memakai cpn 16 karakter', () {
      final body = buildInnertubeRequestBody(
        clientVersion: '9.9.9',
        videoId: 'vidcontoh01',
        forPlayer: true,
      );
      expect(body['videoId'], 'vidcontoh01');
      expect(body['contentCheckOk'], isTrue);
      expect(body['racyCheckOk'], isTrue);
      expect((body['cpn'] as String).length, 16);
    });
  });

  group('parsing fixture Innertube', () {
    test('parse search membaca video, reel, dan continuation token', () {
      final page = parseInnertubeSearchBody(jsonEncode(_searchBody()));
      expect(page.videos.length, 1);
      final video = page.videos.first;
      expect(video.id, 'vidcontoh01');
      expect(video.title, 'Video Contoh Satu');
      expect(video.channelName, 'Channel Contoh');
      expect(video.channelId, 'UCcontoh');
      expect(video.duration.inSeconds, 754);
      expect(video.viewCount, 45000);
      expect(video.viewsLabel, '45 rb x ditonton');
      expect(video.uploadedAgo, '2 hari lalu');
      expect(
        video.thumbnailUrl,
        'https://i.ytimg.com/vi/vidcontoh01/hqdefault.jpg',
      );
      expect(video.description, 'Deskripsi contoh');
      expect(page.shorts.length, 1);
      expect(page.shorts.first.id, 'shortcontoh1');
      expect(page.shorts.first.title, 'Short Contoh');
      expect(page.continuationToken, 'TOKEN123');
    });

    test('parse trending membaca richGrid dan shortsLockup', () {
      final page = parseInnertubeBrowseBody(jsonEncode(_trendingBody()));
      expect(page.videos.length, 1);
      expect(page.videos.first.id, 'vidcontoh02');
      expect(page.videos.first.title, 'Video Trending Contoh');
      expect(page.shorts.length, 1);
      expect(page.shorts.first.id, 'lockupshort1');
      expect(page.shorts.first.title, 'Short Lockup');
      expect(page.shorts.first.thumbnailUrl, 'https://example.test/lockup.jpg');
    });

    test('parse player memakai url langsung dan menandai ciphered', () {
      final direct = parseInnertubePlayerBody(
        jsonEncode(_playerBody()),
        'vidcontoh01',
      );
      expect(direct.streamUrl, 'https://example.test/video.mp4');
      expect(direct.cipheredOnly, isFalse);
      expect(direct.duration.inSeconds, 95);
      expect(direct.viewCount, 1234);
      expect(direct.channelId, 'UCcontoh');

      final ciphered = parseInnertubePlayerBody(
        jsonEncode(_playerBody(ciphered: true)),
        'vidcontoh01',
      );
      expect(ciphered.streamUrl, isNull);
      expect(ciphered.cipheredOnly, isTrue);
    });

    test('parse player menolak status bukan OK dan alasan bot', () {
      final body = <String, dynamic>{
        'playabilityStatus': <String, dynamic>{
          'status': 'LOGIN_REQUIRED',
          'reason': 'Sign in to confirm you are not a bot',
        },
        'videoDetails': <String, dynamic>{'videoId': 'vidcontoh01'},
      };
      expect(
        () => parseInnertubePlayerBody(jsonEncode(body), 'vidcontoh01'),
        throwsA(
          isA<YoutubeApiException>().having(
            (error) => error.message,
            'message',
            contains('bot'),
          ),
        ),
      );
    });

    test('parse continuation membaca video lanjutan dan token baru', () {
      final page = parseInnertubeContinuationBody(
        jsonEncode(_continuationBody()),
      );
      expect(page.videos.length, 1);
      expect(page.videos.first.id, 'vidcontoh03');
      expect(page.continuationToken, 'TOKEN2');
    });

    test('field hilang tetap menghasilkan video dengan nilai aman', () {
      final video = parseInnertubeVideo(<String, dynamic>{
        'videoId': 'onlyid123',
      });
      expect(video, isNotNull);
      expect(video!.title, 'Tanpa judul');
      expect(video.channelName, 'Channel');
      expect(video.duration, Duration.zero);
      expect(video.viewCount, 0);
      expect(video.thumbnailUrl, isNull);
      expect(parseInnertubeVideo(<String, dynamic>{}), isNull);
    });
  });

  group('NewPipeStyleDataSource dengan MockClient', () {
    test('search mengirim header dan context WEB tanpa key', () async {
      http.Request? captured;
      final mock = MockClient((request) async {
        captured = request;
        return http.Response(
          jsonEncode(_searchBody()),
          200,
          headers: <String, String>{'content-type': 'application/json'},
        );
      });
      final source = NewPipeStyleDataSource(
        client: mock,
        clientVersion: '9.9.9',
      );
      final videos = await source.fetchVideos(query: 'contoh');
      expect(videos.length, 1);
      expect(source.lastContinuationToken, 'TOKEN123');
      final request = captured!;
      expect(request.url.path, contains('/youtubei/v1/search'));
      expect(request.url.queryParameters['prettyPrint'], 'false');
      expect(request.url.queryParameters.containsKey('key'), isFalse);
      expect(request.headers['Origin'], 'https://www.youtube.com');
      expect(request.headers['Referer'], 'https://www.youtube.com');
      expect(request.headers['X-YouTube-Client-Name'], '1');
      expect(request.headers['X-YouTube-Client-Version'], '9.9.9');
      expect(request.headers['Cookie'], 'SOCS=CAE=');
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      expect(body['query'], 'contoh');
      expect(
        (body['context']['client'] as Map<String, dynamic>)['clientVersion'],
        '9.9.9',
      );
    });

    // Test browse lama dihapus alasannya: endpoint browse FEtrending
    // terbukti mengembalikan HTTP 400 INVALID_ARGUMENT dari VM pada
    // 2026-12-08 untuk semua varian (dengan/tanpa params, dengan
    // visitorData), jadi feed tidak lagi memakai browse. Feed
    // memakai search WEB dengan query, seperti test di bawah ini.
    test('feed memakai search WEB dengan query trending', () async {
      final requests = <http.Request>[];
      final mock = MockClient((request) async {
        requests.add(request);
        return http.Response(
          jsonEncode(_searchBody()),
          200,
          headers: <String, String>{'content-type': 'application/json'},
        );
      });
      final source = NewPipeStyleDataSource(
        client: mock,
        clientVersion: '9.9.9',
      );
      final videos = await source.fetchVideos();
      expect(videos.length, 1);
      expect(requests.length, 1);
      expect(requests.first.url.path, contains('/youtubei/v1/search'));
      final body = jsonDecode(requests.first.body) as Map<String, dynamic>;
      expect(body['query'], 'trending');
      expect(body.containsKey('browseId'), isFalse);

      final fresh = await source.fetchVideos(category: 'Baru diupload');
      expect(fresh.length, 1);
      expect(requests.length, 2);
      final secondBody = jsonDecode(requests[1].body) as Map<String, dynamic>;
      expect(secondBody['query'], 'video terbaru');
    });

    test(
      'fetchContinuation memakai token yang disimpan lewat search',
      () async {
        http.Request? captured;
        final mock = MockClient((request) async {
          captured = request;
          return http.Response(
            jsonEncode(_continuationBody()),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        });
        final source = NewPipeStyleDataSource(
          client: mock,
          clientVersion: '9.9.9',
        );
        final videos = await source.fetchContinuation('TOKEN123');
        expect(videos.length, 1);
        expect(videos.first.id, 'vidcontoh03');
        expect(source.lastContinuationToken, 'TOKEN2');
        expect(captured!.url.path, contains('/youtubei/v1/search'));
      },
    );

    test('fetchVideoDetail memanggil player dan membaca streamUrl', () async {
      final mock = MockClient((request) async {
        return http.Response(
          jsonEncode(_playerBody()),
          200,
          headers: <String, String>{'content-type': 'application/json'},
        );
      });
      final source = NewPipeStyleDataSource(
        client: mock,
        clientVersion: '9.9.9',
      );
      final video = await source.fetchVideoDetail('vidcontoh01');
      expect(video, isNotNull);
      expect(video!.streamUrl, 'https://example.test/video.mp4');
    });

    test(
      '403 dan 429 menjadi YoutubeApiException berbahasa Indonesia',
      () async {
        final forbidden = MockClient((request) async {
          return http.Response('Forbidden', 403);
        });
        final source403 = NewPipeStyleDataSource(
          client: forbidden,
          clientVersion: '9.9.9',
        );
        await expectLater(
          source403.fetchVideos(query: 'contoh'),
          throwsA(
            isA<YoutubeApiException>().having(
              (error) => error.statusCode,
              'statusCode',
              403,
            ),
          ),
        );
        final rateLimited = MockClient((request) async {
          return http.Response('Too Many Requests', 429);
        });
        final source429 = NewPipeStyleDataSource(
          client: rateLimited,
          clientVersion: '9.9.9',
        );
        await expectLater(
          source429.fetchVideos(query: 'contoh'),
          throwsA(isA<YoutubeApiException>()),
        );
      },
    );

    test('respons HTML ditolak dengan pesan pemeriksaan bot', () async {
      final mock = MockClient((request) async {
        return http.Response(
          '<html><body>Halaman persetujuan bot contoh yang cukup panjang '
          'untuk melewati batas lima puluh karakter.</body></html>',
          200,
          headers: <String, String>{'content-type': 'text/html'},
        );
      });
      final source = NewPipeStyleDataSource(
        client: mock,
        clientVersion: '9.9.9',
      );
      await expectLater(
        source.fetchVideos(query: 'contoh'),
        throwsA(
          isA<YoutubeApiException>().having(
            (error) => error.message,
            'message',
            contains('HTML'),
          ),
        ),
      );
    });
  });

  group('InnertubeClient client version', () {
    test('versi dibaca dari sw.js_data pada path indeks yang benar', () async {
      final inner = List<dynamic>.filled(17, null);
      inner[16] = '2.20260101.00.00';
      final decoded = <dynamic>[
        <dynamic>[
          null,
          null,
          <dynamic>[
            <dynamic>[inner],
          ],
        ],
      ];
      final mock = MockClient((request) async {
        if (request.url.path.contains('sw.js_data')) {
          return http.Response(
            ")]}'${jsonEncode(decoded)}",
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        return http.Response(
          jsonEncode(_searchBody()),
          200,
          headers: <String, String>{'content-type': 'application/json'},
        );
      });
      final client = InnertubeClient(client: mock);
      expect(await client.clientVersion(), '2.20260101.00.00');
    });

    test('versi fallback dipakai bila sw.js_data dan HTML gagal', () async {
      final mock = MockClient((request) async {
        return http.Response('Gagal', 500);
      });
      final client = InnertubeClient(client: mock);
      expect(
        await client.clientVersion(),
        InnertubeClient.fallbackClientVersion,
      );
    });

    test(
      'versi dibaca dari halaman HTML search bila sw.js_data gagal',
      () async {
        final initialData = <String, dynamic>{
          'responseContext': <String, dynamic>{
            'serviceTrackingParams': <dynamic>[
              <String, dynamic>{
                'service': 'CSI',
                'params': <dynamic>[
                  <String, dynamic>{'key': 'cver', 'value': '2.20261207.00.00'},
                ],
              },
            ],
          },
        };
        final mock = MockClient((request) async {
          if (request.url.path.contains('sw.js_data')) {
            return http.Response('Gagal', 500);
          }
          if (request.url.path.contains('results')) {
            return http.Response(
              'var ytInitialData = ${jsonEncode(initialData)};',
              200,
              headers: <String, String>{'content-type': 'text/html'},
            );
          }
          return http.Response('Gagal', 500);
        });
        final client = InnertubeClient(client: mock);
        expect(await client.clientVersion(), '2.20261207.00.00');
      },
    );

    test('versi dibaca dari regex HTML bila ytInitialData tidak ada', () async {
      final mock = MockClient((request) async {
        if (request.url.path.contains('sw.js_data')) {
          return http.Response('Gagal', 500);
        }
        return http.Response(
          '<html>INNERTUBE_CONTEXT_CLIENT_VERSION":"2.20261208.00.00"</html>',
          200,
          headers: <String, String>{'content-type': 'text/html'},
        );
      });
      final client = InnertubeClient(client: mock);
      expect(await client.clientVersion(), '2.20261208.00.00');
    });
  });

  group('pemilihan stream dan rantai client player', () {
    test('buildInnertubeRequestBody ANDROID memakai MOBILE 20.10.38', () {
      final body = buildInnertubeRequestBody(
        clientVersion: InnertubeClient.androidClientVersion,
        clientName: InnertubeClient.androidClientName,
        platform: InnertubeClient.androidPlatform,
        videoId: 'vidcontoh01',
        forPlayer: true,
      );
      final client = body['context']['client'] as Map<String, dynamic>;
      expect(client['clientName'], 'ANDROID');
      expect(client['clientVersion'], '20.10.38');
      expect(client['platform'], 'MOBILE');
      expect(body['videoId'], 'vidcontoh01');
    });

    test('parse player memilih itag 18, bukan adaptive 137 video-only', () {
      final video = parseInnertubePlayerBody(
        jsonEncode(
          _playerBodyCustom(
            formats: <Map<String, dynamic>>[
              <String, dynamic>{
                'itag': 22,
                'mimeType': 'video/mp4; codecs="avc1.64001F, mp4a.40.2"',
                'url': 'https://example.test/video22.mp4',
                'bitrate': 2000000,
              },
              <String, dynamic>{
                'itag': 18,
                'mimeType': 'video/mp4; codecs="avc1.42001E, mp4a.40.2"',
                'url': 'https://example.test/video18.mp4',
                'bitrate': 500000,
              },
            ],
            adaptiveFormats: <Map<String, dynamic>>[
              <String, dynamic>{
                'itag': 137,
                'mimeType': 'video/mp4; codecs="avc1.640028"',
                'url': 'https://example.test/video137.mp4',
                'bitrate': 8000000,
              },
            ],
          ),
        ),
        'vidcontoh01',
      );
      expect(video.streamUrl, 'https://example.test/video18.mp4');
      expect(video.adaptiveOnly, isFalse);
      expect(video.cipheredOnly, isFalse);
    });

    test('parse player adaptive-only menghasilkan streamUrl null', () {
      final video = parseInnertubePlayerBody(
        jsonEncode(
          _playerBodyCustom(
            adaptiveFormats: <Map<String, dynamic>>[
              <String, dynamic>{
                'itag': 137,
                'mimeType': 'video/mp4; codecs="avc1.640028"',
                'url': 'https://example.test/video137.mp4',
                'bitrate': 8000000,
              },
            ],
          ),
        ),
        'vidcontoh01',
      );
      expect(video.streamUrl, isNull);
      expect(video.adaptiveOnly, isTrue);
      expect(video.cipheredOnly, isFalse);
    });

    test('parse player memakai HLS bila tidak ada progresif', () {
      final video = parseInnertubePlayerBody(
        jsonEncode(
          _playerBodyCustom(
            hlsManifestUrl: 'https://example.test/manifest.m3u8',
          ),
        ),
        'vidcontoh01',
      );
      expect(video.streamUrl, 'https://example.test/manifest.m3u8');
      expect(video.adaptiveOnly, isFalse);
    });

    test('parse player memakai DASH bila tidak ada progresif dan HLS', () {
      final video = parseInnertubePlayerBody(
        jsonEncode(
          _playerBodyCustom(
            dashManifestUrl: 'https://example.test/manifest.mpd',
          ),
        ),
        'vidcontoh01',
      );
      expect(video.streamUrl, 'https://example.test/manifest.mpd');
    });

    test('playability LOGIN_REQUIRED, privat, dan usia dipetakan jelas', () {
      YoutubeApiException botError;
      try {
        parseInnertubePlayerBody(
          jsonEncode(<String, dynamic>{
            'playabilityStatus': <String, dynamic>{
              'status': 'LOGIN_REQUIRED',
              'reason': 'Sign in to confirm you are not a bot',
            },
            'videoDetails': <String, dynamic>{'videoId': 'vidcontoh01'},
          }),
          'vidcontoh01',
        );
        fail('seharusnya melempar');
      } on YoutubeApiException catch (error) {
        botError = error;
      }
      expect(botError.message, contains('bot'));

      expect(
        () => parseInnertubePlayerBody(
          jsonEncode(<String, dynamic>{
            'playabilityStatus': <String, dynamic>{
              'status': 'ERROR',
              'reason': 'This video is private',
            },
            'videoDetails': <String, dynamic>{'videoId': 'vidcontoh01'},
          }),
          'vidcontoh01',
        ),
        throwsA(
          isA<YoutubeApiException>().having(
            (error) => error.message,
            'message',
            contains('privat'),
          ),
        ),
      );

      expect(
        () => parseInnertubePlayerBody(
          jsonEncode(<String, dynamic>{
            'playabilityStatus': <String, dynamic>{
              'status': 'UNPLAYABLE',
              'reason': 'This video is age restricted',
            },
            'videoDetails': <String, dynamic>{'videoId': 'vidcontoh01'},
          }),
          'vidcontoh01',
        ),
        throwsA(
          isA<YoutubeApiException>().having(
            (error) => error.message,
            'message',
            contains('usia'),
          ),
        ),
      );
    });

    test('fetchVideoDetail mencoba ANDROID dulu dengan header 3', () async {
      final requests = <http.Request>[];
      final mock = MockClient((request) async {
        requests.add(request);
        return http.Response(
          jsonEncode(_playerBody()),
          200,
          headers: <String, String>{'content-type': 'application/json'},
        );
      });
      final source = NewPipeStyleDataSource(
        client: mock,
        clientVersion: '9.9.9',
      );
      final video = await source.fetchVideoDetail('vidcontoh01');
      expect(video, isNotNull);
      expect(video!.streamUrl, 'https://example.test/video.mp4');
      expect(requests.length, 1);
      final first = requests.first;
      expect(first.headers['X-YouTube-Client-Name'], '3');
      expect(first.headers['X-YouTube-Client-Version'], '20.10.38');
      final body = jsonDecode(first.body) as Map<String, dynamic>;
      final client = body['context']['client'] as Map<String, dynamic>;
      expect(client['clientName'], 'ANDROID');
      expect(client['platform'], 'MOBILE');
    });

    test(
      'fetchVideoDetail fallback ke WEB bila ANDROID dan VISIONOS UNPLAYABLE',
      () async {
        final requests = <http.Request>[];
        final mock = MockClient((request) async {
          requests.add(request);
          if (request.url.path.contains('visitor_id')) {
            return http.Response(
              jsonEncode(<String, dynamic>{
                'responseContext': <String, dynamic>{
                  'visitorData': 'VISITOR123',
                },
              }),
              200,
              headers: <String, String>{'content-type': 'application/json'},
            );
          }
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final clientName =
              (body['context']['client'] as Map<String, dynamic>)['clientName'];
          final responseBody = clientName == 'WEB'
              ? _playerBody()
              : _unplayableBody();
          return http.Response(
            jsonEncode(responseBody),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        });
        final source = NewPipeStyleDataSource(
          client: mock,
          clientVersion: '9.9.9',
        );
        final video = await source.fetchVideoDetail('vidcontoh01');
        expect(video, isNotNull);
        expect(video!.streamUrl, 'https://example.test/video.mp4');
        final players = requests
            .where((request) => request.url.path.endsWith('/player'))
            .toList();
        expect(players.length, 3);
        final visionOs = players[1];
        expect(visionOs.url.host, 'youtubei.googleapis.com');
        expect(visionOs.url.queryParameters['id'], 'vidcontoh01');
        expect(visionOs.url.queryParameters.containsKey('t'), isTrue);
        expect(
          visionOs.headers['User-Agent'],
          startsWith('com.google.visionos.youtube/1.04'),
        );
        expect(visionOs.headers['X-Goog-Api-Format-Version'], '2');
        final web = players[2];
        expect(web.headers['X-YouTube-Client-Name'], '1');
        expect(web.headers['X-YouTube-Client-Version'], '9.9.9');
        expect(web.headers['Cookie'], 'SOCS=CAE=');
        final body = jsonDecode(web.body) as Map<String, dynamic>;
        expect(
          (body['context']['client'] as Map<String, dynamic>)['clientName'],
          'WEB',
        );
      },
    );

    test(
      'fetchVideoDetail fallback ke WEB bila ANDROID dan VISIONOS hanya cipher',
      () async {
        final mock = MockClient((request) async {
          if (request.url.path.contains('visitor_id')) {
            return http.Response(
              jsonEncode(<String, dynamic>{
                'responseContext': <String, dynamic>{},
              }),
              200,
              headers: <String, String>{'content-type': 'application/json'},
            );
          }
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final clientName =
              (body['context']['client'] as Map<String, dynamic>)['clientName'];
          final responseBody = clientName == 'WEB'
              ? _playerBody()
              : _playerBody(ciphered: true);
          return http.Response(
            jsonEncode(responseBody),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        });
        final source = NewPipeStyleDataSource(
          client: mock,
          clientVersion: '9.9.9',
        );
        final video = await source.fetchVideoDetail('vidcontoh01');
        expect(video, isNotNull);
        expect(video!.streamUrl, 'https://example.test/video.mp4');
      },
    );

    test(
      'fetchVideoDetail melempar error terakhir bila semua client gagal',
      () async {
        final mock = MockClient((request) async {
          return http.Response(
            jsonEncode(_unplayableBody()),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        });
        final source = NewPipeStyleDataSource(
          client: mock,
          clientVersion: '9.9.9',
        );
        await expectLater(
          source.fetchVideoDetail('vidcontoh01'),
          throwsA(
            isA<YoutubeApiException>().having(
              (error) => error.message,
              'message',
              contains('Halaman perlu dimuat ulang'),
            ),
          ),
        );
      },
    );
  });

  group('client VISIONOS', () {
    test('buildVisionOsPlayerBody memakai field client extractor', () {
      final body = buildVisionOsPlayerBody(
        visitorData: 'VISITOR123',
        videoId: 'vidcontoh01',
        cpn: 'cpn0123456789abcd',
      );
      final client = body['context']['client'] as Map<String, dynamic>;
      expect(client['clientName'], 'VISIONOS');
      expect(client['clientVersion'], '1.04');
      expect(client['clientScreen'], 'WATCH');
      expect(client['platform'], 'MOBILE');
      expect(client['deviceMake'], 'Apple');
      expect(client['deviceModel'], 'RealityDevice17,1');
      expect(client['osName'], 'visionOS');
      expect(client['osVersion'], '26.6.0.23O770');
      expect(client['visitorData'], 'VISITOR123');
      expect(client['hl'], 'en-GB');
      expect(client['gl'], 'GB');
      expect(body['videoId'], 'vidcontoh01');
      expect(body['cpn'], 'cpn0123456789abcd');
      expect(body['contentCheckOk'], isTrue);
      expect(body['racyCheckOk'], isTrue);
      expect(body.containsKey('playbackContext'), isFalse);
      expect(client.containsKey('originalUrl'), isFalse);
    });

    test('buildVisionOsPlayerBody tanpa visitorData tetap valid', () {
      final body = buildVisionOsPlayerBody(
        visitorData: null,
        videoId: 'vidcontoh01',
        cpn: 'cpn0123456789abcd',
      );
      final client = body['context']['client'] as Map<String, dynamic>;
      expect(client.containsKey('visitorData'), isFalse);
    });

    test('user agent VISIONOS dan parameter t berbentuk benar', () {
      expect(
        InnertubeClient.visionOsUserAgent(),
        startsWith('com.google.visionos.youtube/1.04(RealityDevice17,1;'),
      );
      final t = generateTParameter();
      expect(t.length, 12);
      expect(RegExp(r'^[A-Za-z0-9_-]{12}$').hasMatch(t), isTrue);
      expect(newContentPlaybackNonce().length, 16);
    });

    test('fetchVideoDetail memakai HLS VISIONOS bila ANDROID gagal', () async {
      http.Request? visionOsRequest;
      final mock = MockClient((request) async {
        if (request.url.path.contains('visitor_id')) {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'responseContext': <String, dynamic>{'visitorData': 'VISITOR123'},
            }),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        if (request.url.host == 'youtubei.googleapis.com') {
          visionOsRequest = request;
          return http.Response(
            jsonEncode(
              _playerBodyCustom(
                adaptiveFormats: <Map<String, dynamic>>[
                  <String, dynamic>{
                    'itag': 137,
                    'mimeType': 'video/mp4; codecs="avc1.640028"',
                    'url': 'https://example.test/video137.mp4',
                    'bitrate': 8000000,
                  },
                ],
                hlsManifestUrl: 'https://example.test/manifest.m3u8',
              ),
            ),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }
        return http.Response(
          jsonEncode(_unplayableBody()),
          200,
          headers: <String, String>{'content-type': 'application/json'},
        );
      });
      final source = NewPipeStyleDataSource(
        client: mock,
        clientVersion: '9.9.9',
      );
      final video = await source.fetchVideoDetail('vidcontoh01');
      expect(video, isNotNull);
      expect(video!.streamUrl, 'https://example.test/manifest.m3u8');
      expect(visionOsRequest, isNotNull);
      final body = jsonDecode(visionOsRequest!.body) as Map<String, dynamic>;
      final client = body['context']['client'] as Map<String, dynamic>;
      expect(client['visitorData'], 'VISITOR123');
      expect(client['clientName'], 'VISIONOS');
    });
  });
}
