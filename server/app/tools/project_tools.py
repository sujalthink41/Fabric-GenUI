from typing import List, Dict, Any
from uuid import UUID
from server.app.repository.project import ProjectRepository
from server.app.schema.chat import ProjectCreate


class ProjectTools:
    def __init__(self):
        self.repository = ProjectRepository()

    def get_all_projects(self) -> Dict[str, Any]:
        """Get all projects from the database"""
        projects = self.repository.get_all_projects()
        return {
            "projects": [
                {
                    "id": str(project.id),
                    "name": project.name,
                    "description": project.description,
                    "is_active": project.is_active,
                    "team_members": project.team_members,
                }
                for project in projects
            ],
            "count": len(projects)
        }

    def get_active_projects(self) -> Dict[str, Any]:
        """Get only active projects from the database"""
        projects = self.repository.get_active_projects()
        return {
            "projects": [
                {
                    "id": str(project.id),
                    "name": project.name,
                    "description": project.description,
                    "is_active": project.is_active,
                    "team_members": project.team_members,
                }
                for project in projects
            ],
            "count": len(projects)
        }

    def create_project(self, project: ProjectCreate) -> Dict[str, Any]:
        """Create a new project"""
        new_project = self.repository.create_project(project)
        return {
            "success": True,
            "message": "Project created successfully",
            "project": {
                "id": str(new_project.id),
                "name": new_project.name,
                "description": new_project.description,
                "is_active": new_project.is_active,
                "team_members": new_project.team_members,
            }
        }

    def add_team_members(self, project_name: str, team_members: List[str]) -> Dict[str, Any]:
        """Add team members to a project by project name. Can add single or multiple members. Validates users exist in organization first."""
        try:
            # Find project by name (case-insensitive)
            project = self.repository.get_project_by_name(project_name)
            
            # Validate users exist before adding (now returns suggestions too)
            existing_members, missing_members, suggestions = self.repository.validate_users_exist(team_members)
            
            if missing_members:
                # Build error message with suggestions
                missing_list = []
                for missing_name in sorted(missing_members):
                    if missing_name in suggestions and suggestions[missing_name]:
                        # Format: "sorya (did you mean: soorya?)"
                        suggested = ", ".join(suggestions[missing_name])
                        missing_list.append(f"{missing_name} (did you mean: {suggested}?)")
                    else:
                        missing_list.append(missing_name)
                
                missing_names = ", ".join(missing_list)
                return {
                    "success": False,
                    "error": f"People not present in the organization which you are trying to add: {missing_names}",
                    "missing_users": list(missing_members),
                    "valid_users": list(existing_members),
                    "suggestions": suggestions
                }
            
            # All users exist, proceed with adding
            updated_project = self.repository.add_team_members(project.id, team_members)
            
            return {
                "success": True,
                "message": f"Successfully added {len(team_members)} team member(s) to project '{updated_project.name}'",
                "project": {
                    "id": str(updated_project.id),
                    "name": updated_project.name,
                    "team_members": updated_project.team_members,
                    "total_members": len(updated_project.team_members)
                }
            }
        except ValueError as e:
            return {
                "success": False,
                "error": str(e)
            }
        except Exception as e:
            return {
                "success": False,
                "error": f"Failed to add team members: {str(e)}"
            }

    def get_tool_definitions(self) -> List[Dict[str, Any]]:
        """Return tool definitions for Gemini"""
        return [
            {
                "name": "get_all_projects",
                "description": "Get all projects from the database. Use this when user asks about projects in general, total number of projects, or wants to see all projects.",
                "parameters": {
                    "type": "object",
                    "properties": {},
                    "required": []
                }
            },
            {
                "name": "get_active_projects",
                "description": "Get only active projects from the database. Use this when user specifically asks for active projects only.",
                "parameters": {
                    "type": "object",
                    "properties": {},
                    "required": []
                }
            },
            {
                "name": "create_project",
                "description": "Create a new project in the database. Use this when user wants to create a new project, start a project, or set up a project. You should gather project details (name, description, optional team members) from the user conversation and create the project.",
                "parameters": {
                    "type": "object",
                    "properties": {
                        "project": {
                            "type": "object",
                            "description": "The project details to create",
                            "properties": {
                                "name": {
                                    "type": "string",
                                    "description": "The name of the project (required)"
                                },
                                "description": {
                                    "type": "string",
                                    "description": "The description of the project (required)"
                                },
                                "is_active": {
                                    "type": "boolean",
                                    "description": "Whether the project is active or not. Defaults to true if not specified."
                                },
                                "team_members": {
                                    "type": "array",
                                    "items": {
                                        "type": "string"
                                    },
                                    "description": "Optional list of team member names to add to the project. Can be empty array if no team members specified."
                                }
                            },
                            "required": ["name", "description"]
                        }
                    },
                    "required": ["project"]
                }
            },
            {
                "name": "add_team_members",
                "description": "Add one or more team members to a project by project name. Use this when user wants to add employees/team members to a specific project. The user will provide the project name (e.g., 'Fabric', 'Project X'), and you should extract it from their message. Do NOT ask for project ID - use the project name directly. If the function returns suggestions for similar names (in the 'suggestions' field), ask the user for confirmation before proceeding (e.g., 'Did you mean soorya?' when they said 'sorya').",
                "parameters": {
                    "type": "object",
                    "properties": {
                        "project_name": {
                            "type": "string",
                            "description": "The name of the project to add team members to (e.g., 'Fabric', 'Project X'). Extract this from the user's message."
                        },
                        "team_members": {
                            "type": "array",
                            "items": {
                                "type": "string"
                            },
                            "description": "List of team member names to add. Can be a single name or multiple names. Extract names from the user's message."
                        }
                    },
                    "required": ["project_name", "team_members"]
                }
            }
        ]

