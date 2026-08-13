import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

import '../controllers/homework_providers.dart';

class HomeworkPdfViewerPage extends ConsumerWidget {
  const HomeworkPdfViewerPage({
    super.key,
    required this.attachmentPath,
    required this.title,
  });

  final String attachmentPath;
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final urlAsync = ref.watch(homeworkAttachmentUrlProvider(attachmentPath));

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: urlAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('PDF nahi khul saki: $e', textAlign: TextAlign.center),
          ),
        ),
        data: (url) => SfPdfViewer.network(url),
      ),
    );
  }
}
