import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../models/reference_chunk_model.dart';
import '../services/local_db_service.dart';
import '../services/reference_rag_service.dart';
import '../theme/app_theme.dart';

class ReferenceVaultScreen extends StatefulWidget {
  const ReferenceVaultScreen({super.key});

  @override
  State<ReferenceVaultScreen> createState() => _ReferenceVaultScreenState();
}

class _ReferenceVaultScreenState extends State<ReferenceVaultScreen> {
  List<ReferenceChunk> _chunks = [];
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    _loadChunks();
  }

  Future<void> _loadChunks() async {
    final list = await LocalDbService.getReferenceChunks();
    if (mounted) setState(() => _chunks = list);
  }

  Future<void> _pickAndIngestFiles() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.custom,
      allowedExtensions: ['md', 'txt'],
    );
    if (result == null) return;

    setState(() => _isUploading = true);
    for (final pf in result.files) {
      if (pf.path != null) {
        await ReferenceRagService.ingestLocalTextFile(File(pf.path!));
      }
    }
    await _loadChunks();
    if (mounted) {
      setState(() => _isUploading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('References indexed offline for zero-hallucination orders!'),
          backgroundColor: ClinicalColors.normalGreen,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final Map<String, int> fileCounts = {};
    for (final c in _chunks) {
      fileCounts[c.sourceFileName] = (fileCounts[c.sourceFileName] ?? 0) + 1;
    }

    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: ClinicalColors.normalGreen.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: ClinicalColors.normalGreen, width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.shield, color: ClinicalColors.normalGreen),
                    SizedBox(width: 8),
                    Text(
                      'Zero-Hallucination Reference Vault',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  "Upload your exported Gemini / NotebookLM notes (.md / .txt). AI Doctor's Orders will cite ONLY these verified files.",
                  style: TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: ClinicalColors.normalGreen,
                      foregroundColor: ClinicalColors.pureWhite,
                    ),
                    onPressed: _isUploading ? null : _pickAndIngestFiles,
                    icon: const Icon(Icons.upload_file),
                    label: Text(_isUploading
                        ? 'Indexing Reference...'
                        : 'Upload Gemini Note (.md, .txt)'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Indexed Offline Sources (${fileCounts.length} files • ${_chunks.length} sections)',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: fileCounts.isEmpty
                ? const Center(
                    child: Text(
                      'No reference files uploaded yet.\nTap Upload above to add your Gemini / NotebookLM notes.',
                      textAlign: TextAlign.center,
                    ),
                  )
                : ListView(
                    children: fileCounts.entries.map((entry) {
                      return Card(
                        child: ListTile(
                          leading: const Icon(Icons.description,
                              color: ClinicalColors.normalGreen),
                          title: Text(entry.key,
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle:
                              Text('${entry.value} indexed sections'),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline,
                                color: ClinicalColors.emergencyRed),
                            onPressed: () async {
                              await LocalDbService.clearReferenceFile(entry.key);
                              await _loadChunks();
                            },
                          ),
                        ),
                      );
                    }).toList(),
                  ),
          ),
        ],
      ),
    );
  }
}
