import 'package:flutter_test/flutter_test.dart';
import 'package:nicovid/services/ffmpeg_command.dart';

void main() {
  group('AudioOutputFormat', () {
    test('supports every format exposed in download options', () {
      expect(
        AudioOutputFormat.supported.map((format) => format.id).toList(),
        <String>['mp3', 'm4a', 'aac', 'wav', 'flac', 'opus'],
      );
      expect(AudioOutputFormat.byId('FLAC').extension, '.flac');
      expect(AudioOutputFormat.byId('unknown').id, 'mp3');
    });

    test('lossless formats ignore bitrate, lossy formats clamp it', () {
      expect(AudioOutputFormat.byId('wav').audioCodecArgs(320), <String>[
        '-c:a',
        'pcm_s16le',
      ]);
      expect(AudioOutputFormat.byId('flac').audioCodecArgs(192), <String>[
        '-c:a',
        'flac',
      ]);
      expect(AudioOutputFormat.byId('mp3').audioCodecArgs(320), <String>[
        '-c:a',
        'libmp3lame',
        '-b:a',
        '320k',
      ]);
      expect(AudioOutputFormat.byId('opus').audioCodecArgs(999), <String>[
        '-c:a',
        'libopus',
        '-b:a',
        '320k',
      ]);
    });
  });

  group('FfmpegCommand', () {
    test('extract uses the selected codec and updates the extension', () {
      final args = FfmpegCommand.extractAudio(
        inputPath: '/tmp/A video.mp4',
        outputPath: '/tmp/A video.flac',
        format: 'flac',
        kbps: 320,
      );

      expect(args, <String>[
        '-i',
        '/tmp/A video.mp4',
        '-vn',
        '-c:a',
        'flac',
        '-y',
        '/tmp/A video.flac',
      ]);
      expect(
        FfmpegCommand.audioPathFor('/tmp/A video.mp4', 'm4a'),
        '/tmp/A video.m4a',
      );
      expect(
        FfmpegCommand.audioPathFor('/tmp/no extension', 'opus'),
        '/tmp/no extension.opus',
      );
    });

    test('HLS audio stream encodes directly to the selected format', () {
      final args = FfmpegCommand.encodeAudioStream(
        url: 'https://example.test/master.m3u8',
        outputPath: '/tmp/clip.opus',
        format: 'opus',
        kbps: 192,
        headers: 'Referer: https://example.test/\r\n',
      );

      expect(args.first, '-headers');
      expect(args[1], 'Referer: https://example.test/\r\n');
      expect(args, contains('https://example.test/master.m3u8'));
      expect(
        args,
        containsAll(<String>['-vn', '-c:a', 'libopus', '-b:a', '192k']),
      );
      expect(args.last, '/tmp/clip.opus');
    });

    test('mux maps separate audio and always writes a part file', () {
      final args = FfmpegCommand.muxVideo(
        videoUrl: 'https://example.test/video.m3u8',
        audioUrl: 'https://example.test/audio.m3u8',
        outputPath: '/tmp/clip.mp4.part',
      );

      expect(args.where((arg) => arg == '-headers').length, 2);
      expect(
        args,
        containsAll(<String>[
          '-map',
          '0:v:0',
          '-map',
          '1:a:0',
          '-c',
          'copy',
          '-movflags',
          '+faststart',
          '-y',
          '/tmp/clip.mp4.part',
        ]),
      );
    });

    test('transcode fallback re-encodes instead of stream-copying', () {
      final args = FfmpegCommand.muxVideo(
        videoUrl: 'https://example.test/video.webm',
        audioUrl: 'https://example.test/audio.opus',
        outputPath: '/tmp/clip.mp4.part',
        transcode: true,
      );

      expect(
        args,
        containsAll(<String>[
          '-c:v',
          'libx264',
          '-c:a',
          'aac',
          '-movflags',
          '+faststart',
        ]),
      );
      expect(args, isNot(contains('copy')));
    });

    test('mux without audio does not add a second input', () {
      final args = FfmpegCommand.muxVideo(
        videoUrl: 'https://example.test/video.m3u8',
        outputPath: '/tmp/clip.mkv.part',
      );

      expect(args.where((arg) => arg == '-headers').length, 1);
      expect(args, isNot(contains('-map')));
      expect(args, isNot(contains('+faststart')));
    });
  });
}
