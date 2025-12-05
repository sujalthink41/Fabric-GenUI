import 'package:flutter/material.dart';

import '../models/project.dart';

class ProjectCarousel extends StatelessWidget {
  const ProjectCarousel({super.key, required this.projects});

  final List<ProjectDetail> projects;

  @override
  Widget build(BuildContext context) {
    final controller = PageController(viewportFraction: 0.85);
    return SizedBox(
      height: 210,
      child: PageView.builder(
        controller: controller,
        itemCount: projects.length,
        itemBuilder: (context, index) {
          final project = projects[index];
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: _ProjectCard(project: project),
          );
        },
      ),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({required this.project});

  final ProjectDetail project;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    project.name,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: (project.isActive ? colorScheme.primary : colorScheme.outline)
                        .withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    project.isActive ? 'Active' : 'Inactive',
                    style: TextStyle(
                      color: project.isActive ? colorScheme.primary : colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              project.description.isEmpty ? 'No description provided.' : project.description,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    height: 1.5,
                    color: colorScheme.onSurface.withOpacity(0.75),
                  ),
            ),
            const Spacer(),
            Row(
              children: [
                Icon(Icons.people_alt_rounded, size: 18, color: colorScheme.primary),
                const SizedBox(width: 6),
                Text(
                  '${project.teamMembers.length} member${project.teamMembers.length == 1 ? '' : 's'}',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurface.withOpacity(0.8),
                      ),
                ),
                const Spacer(),
                Icon(Icons.chevron_right_rounded, color: colorScheme.onSurface.withOpacity(0.4)),
              ],
            )
          ],
        ),
      ),
    );
  }
}

