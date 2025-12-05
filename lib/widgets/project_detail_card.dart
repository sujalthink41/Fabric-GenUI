import 'package:flutter/material.dart';

import '../models/project.dart';

class ProjectDetailCard extends StatelessWidget {
  const ProjectDetailCard({super.key, required this.project});

  final ProjectDetail project;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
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
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: (project.isActive ? colorScheme.primary : colorScheme.error)
                        .withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    project.isActive ? 'Active' : 'Inactive',
                    style: TextStyle(
                      color: project.isActive ? colorScheme.primary : colorScheme.error,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              project.description.isEmpty ? 'No description provided.' : project.description,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    height: 1.5,
                    color: colorScheme.onSurface.withOpacity(0.8),
                  ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: project.teamMembers.isEmpty
                  ? [
                      Chip(
                        label: const Text('No team'),
                        backgroundColor: colorScheme.surfaceVariant.withOpacity(0.6),
                      ),
                    ]
                  : project.teamMembers
                      .map(
                        (member) => Chip(
                          label: Text(member),
                          backgroundColor: colorScheme.surfaceVariant.withOpacity(0.6),
                        ),
                      )
                      .toList(),
            ),
          ],
        ),
      ),
    );
  }
}

