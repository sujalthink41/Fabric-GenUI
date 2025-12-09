import 'package:flutter/material.dart';
import 'package:genui/genui.dart';
import 'package:json_schema_builder/json_schema_builder.dart' as S;

/// -------------------------------------------
/// PROJECT LIST COMPONENT
/// -------------------------------------------
final projectListCatalogItem = CatalogItem(
  name: 'ProjectList',
  dataSchema: S.Schema.object(
    properties: {
      'projects': S.Schema.list(
        items: S.Schema.object(
          properties: {
            'id': S.Schema.string(),
            'name': S.Schema.string(),
            'description': S.Schema.string(),
            'is_active': S.Schema.boolean(),
            'team_members': S.Schema.list(items: S.Schema.string()),
          },
        ),
      ),
    },
  ),
  widgetBuilder: (context) {
    try {
      final props = context.data as Map<String, dynamic>? ?? {};
      final projectsRaw = props['projects'];

      // Handle different possible formats
      List<dynamic> projects = [];
      if (projectsRaw is List) {
        projects = projectsRaw;
      } else if (projectsRaw != null) {
        // Try to convert if it's not null but not a list
        projects = [projectsRaw];
      }

      if (projects.isEmpty) {
        return const Card(
          child: Padding(
            padding: EdgeInsets.all(16.0),
            child: Text('No projects found.'),
          ),
        );
      }

      return Card(
        margin: const EdgeInsets.all(8.0),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Projects',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ...projects.map((project) {
                final p = project is Map<String, dynamic>
                    ? project
                    : <String, dynamic>{};
                final isActive = p['is_active'] as bool? ?? false;
                final teamMembersRaw = p['team_members'];
                final teamMembers = teamMembersRaw is List
                    ? teamMembersRaw.cast<String>()
                    : <String>[];

                return Card(
                  margin: const EdgeInsets.only(bottom: 8.0),
                  color: Colors.grey.shade100,
                  child: ListTile(
                    title: Text(p['name']?.toString() ?? 'Unnamed Project'),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (p['description'] != null)
                          Text(p['description']?.toString() ?? ''),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: isActive ? Colors.green : Colors.grey,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                isActive ? 'Active' : 'Inactive',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            if (teamMembers.isNotEmpty) ...[
                              const SizedBox(width: 8),
                              Text(
                                'Team: ${teamMembers.join(", ")}',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ],
          ),
        ),
      );
    } catch (e) {
      // Return error widget if something goes wrong
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text('Error rendering projects: $e'),
        ),
      );
    }
  },
);

/// -------------------------------------------
/// PROJECT DETAIL COMPONENT
/// -------------------------------------------
final projectDetailCatalogItem = CatalogItem(
  name: 'ProjectDetail',
  dataSchema: S.Schema.object(
    properties: {
      'project': S.Schema.object(
        properties: {
          'id': S.Schema.string(),
          'name': S.Schema.string(),
          'description': S.Schema.string(),
          'is_active': S.Schema.boolean(),
          'team_members': S.Schema.list(items: S.Schema.string()),
        },
      ),
    },
  ),
  widgetBuilder: (context) {
    try {
      final props = context.data as Map<String, dynamic>? ?? {};
      final projectRaw = props['project'];

      final project = projectRaw is Map<String, dynamic>
          ? projectRaw
          : <String, dynamic>{};

      if (project.isEmpty) {
        return const Card(
          child: Padding(
            padding: EdgeInsets.all(16.0),
            child: Text('Project not found.'),
          ),
        );
      }

      final name = project['name']?.toString() ?? 'Unnamed Project';
      final description = project['description']?.toString() ?? '';
      final isActive = project['is_active'] as bool? ?? false;
      final teamMembersRaw = project['team_members'];
      final teamMembers = teamMembersRaw is List
          ? teamMembersRaw.cast<String>()
          : <String>[];

      return Card(
        margin: const EdgeInsets.all(16.0),
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isActive
                  ? [Colors.blue.shade50, Colors.blue.shade100]
                  : [Colors.grey.shade100, Colors.grey.shade200],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header with name and status
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: isActive ? Colors.green : Colors.grey,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: (isActive ? Colors.green : Colors.grey)
                                .withOpacity(0.3),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Text(
                        isActive ? 'Active' : 'Inactive',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Description
                if (description.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Description',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          description,
                          style: const TextStyle(
                            fontSize: 16,
                            height: 1.5,
                            color: Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                // Team Members
                if (teamMembers.isNotEmpty) ...[
                  const Text(
                    'Team Members',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: teamMembers.map((member) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.person,
                              size: 16,
                              color: Colors.blue.shade700,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              member,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    } catch (e) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text('Error rendering project: $e'),
        ),
      );
    }
  },
);

/// -------------------------------------------
/// FINAL CATALOG
/// -------------------------------------------
final Catalog appCatalog = Catalog([
  projectListCatalogItem,
  projectDetailCatalogItem,
]);
