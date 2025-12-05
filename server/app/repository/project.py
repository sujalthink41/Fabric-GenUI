from typing import List, Set, Tuple, Dict
from uuid import UUID
from difflib import get_close_matches
from server.app.db.session import get_session
from server.app.models.chat import Project, User
from server.app.schema.chat import ProjectCreate, ProjectResponse


class ProjectRepository:
    def get_all_projects(self) -> List[ProjectResponse]:
        with get_session() as session:
            projects = session.query(Project).all()
            return [ProjectResponse.model_validate(project) for project in projects]

    def get_active_projects(self) -> List[ProjectResponse]:
        with get_session() as session:
            projects = session.query(Project).filter(Project.is_active == True).all()
            return [ProjectResponse.model_validate(project) for project in projects]

    def get_project_by_name(self, project_name: str) -> ProjectResponse:
        """Find a project by name (case-insensitive)"""
        with get_session() as session:
            project = session.query(Project).filter(
                Project.name.ilike(project_name)
            ).first()
            if not project:
                raise ValueError(f"Project with name '{project_name}' not found")
            return ProjectResponse.model_validate(project)

    def create_project(self, project: ProjectCreate) -> ProjectResponse:
        """Create a new project"""
        with get_session() as session:
            new_project = Project(
                name=project.name,
                description=project.description,
                is_active=project.is_active,
                team_members=project.team_members
            )
            session.add(new_project)
            session.commit()
            session.refresh(new_project)
            return ProjectResponse.model_validate(new_project)

    def validate_users_exist(self, team_member_names: List[str]) -> Tuple[Set[str], Set[str], Dict[str, List[str]]]:
        """
        Check if users exist in the organization by name.
        Returns: (existing_users, missing_users, suggestions_dict)
        where suggestions_dict maps missing names to list of similar existing names
        """
        with get_session() as session:
            # Get all user names from database
            all_users = session.query(User.name).all()
            existing_user_names = {user.name for user in all_users}
            existing_user_names_list = [user.name for user in all_users]
            
            # Check which team members exist
            requested_names = set(team_member_names)
            existing_members = requested_names.intersection(existing_user_names)
            missing_members = requested_names - existing_user_names
            
            # Find similar names for missing members using fuzzy matching
            suggestions = {}
            for missing_name in missing_members:
                # Use get_close_matches with cutoff=0.6 (60% similarity)
                # Returns up to 3 closest matches
                similar_names = get_close_matches(
                    missing_name.lower(),
                    [name.lower() for name in existing_user_names_list],
                    n=3,
                    cutoff=0.6
                )
                # Map back to original case
                if similar_names:
                    suggestions[missing_name] = [
                        next(name for name in existing_user_names_list if name.lower() == similar)
                        for similar in similar_names
                    ]
            
            return existing_members, missing_members, suggestions

    def add_team_members(self, project_id: UUID, team_members: List[str]) -> ProjectResponse:
        """Add team members to a project. Validates users exist first."""
        with get_session() as session:
            project = session.query(Project).filter(Project.id == project_id).first()
            if not project:
                raise ValueError(f"Project with id {project_id} not found")
            
            # Validate all users exist in the organization
            existing_members, missing_members, _ = self.validate_users_exist(team_members)
            
            # If any users don't exist, raise error
            if missing_members:
                missing_names = ", ".join(sorted(missing_members))
                raise ValueError(f"People not present in the organization which you are trying to add: {missing_names}")
            
            # Get existing team members
            existing_team_members = project.team_members or []
            
            # Add new members (avoid duplicates)
            new_members = [member for member in team_members if member not in existing_team_members]
            updated_members = existing_team_members + new_members
            
            # Update project
            project.team_members = updated_members
            session.commit()
            session.refresh(project)
            
            return ProjectResponse.model_validate(project)

