import 'dart:convert';

enum GenUiType {
  createProjectForm,
  resultSuccess,
  resultFailure,
  projectCarousel,
  projectDetail,
  unknown
}

class GenUiPayload {
  GenUiPayload({
    required this.type,
    this.title,
    this.description,
    this.data,
  });

  final GenUiType type;
  final String? title;
  final String? description;
  final Map<String, dynamic>? data;

  static GenUiPayload? tryParseFromContent(String content) {
    try {
      final cleaned = content.trim();
      if (!(cleaned.startsWith('{') && cleaned.endsWith('}'))) return null;

      final Map<String, dynamic> data =
          (jsonDecode(cleaned) as Map<String, dynamic>);
      final genui = (data['genui'] ?? data['genUi']) as Map<String, dynamic>?;
      if (genui == null) return null;

      final type = genui['type'] as String? ?? '';
      switch (type) {
        case 'create_project_form':
          return GenUiPayload(
            type: GenUiType.createProjectForm,
            title: genui['title'] as String?,
            description: genui['description'] as String?,
          );
        case 'result_success':
          return GenUiPayload(
            type: GenUiType.resultSuccess,
            title: genui['title'] as String?,
            description: genui['description'] as String?,
          );
        case 'result_failure':
          return GenUiPayload(
            type: GenUiType.resultFailure,
            title: genui['title'] as String?,
            description: genui['description'] as String?,
          );
        case 'project_carousel':
          return GenUiPayload(
            type: GenUiType.projectCarousel,
            title: genui['title'] as String?,
            description: genui['description'] as String?,
            data: (genui['data'] as Map?)?.cast<String, dynamic>(),
          );
        case 'project_detail':
          return GenUiPayload(
            type: GenUiType.projectDetail,
            title: genui['title'] as String?,
            description: genui['description'] as String?,
            data: (genui['data'] as Map?)?.cast<String, dynamic>(),
          );
        default:
          return GenUiPayload(type: GenUiType.unknown);
      }
    } catch (_) {
      return null;
    }
  }
}
