from google import genai
from google.genai import types
from typing import List, Dict, Any
from server.app.prompts.systemprompt import SYSTEM_PROMPT
from server.app.schema.chat import ProjectCreate
from server.app.tools.project_tools import ProjectTools

from server.app.core.config import settings
import logging

logger = logging.getLogger(__name__)

class GeminiService:
    def __init__(self):
        self.client = genai.Client(api_key=settings.GEMINI_API_KEY)
        self.model_name = "gemini-2.5-flash"
        self.system_prompt = SYSTEM_PROMPT
        self.project_tools = ProjectTools()

    def _execute_tool(self, function_name: str, args: Dict[str, Any] = None) -> Dict[str, Any]:
        """Execute a tool function and return the result"""
        args = args or {}
        
        if function_name == "get_all_projects":
            logger.info("Executing get_all_projects tool", extra={"function_name": function_name})
            return self.project_tools.get_all_projects()
        elif function_name == "get_active_projects":
            logger.info("Executing get_active_projects tool", extra={"function_name": function_name})
            return self.project_tools.get_active_projects()
        elif function_name == "add_team_members":
            project_name = args.get("project_name")
            team_members = args.get("team_members", [])
            logger.info("Executing add_team_members tool", extra={"function_name": function_name, "project_name": project_name, "team_members": team_members})
            return self.project_tools.add_team_members(project_name, team_members)
        elif function_name == "create_project":
            project = args.get("project")
            logger.info("Executing create_project tool", extra={"function_name": function_name, "project": project})
            return self.project_tools.create_project(ProjectCreate.model_validate(project))
        else:
            logger.error("Unknown function", extra={"function_name": function_name})
            return {"error": f"Unknown function: {function_name}"}

    def generate_response(self, messages: List[Dict[str, str]], is_new_chat: bool = False) -> str:
        logger.info("Generating response", extra={"is_new_chat": is_new_chat, "message_count": len(messages)})
        
        # Build contents array with conversation history
        contents = []
        
        if is_new_chat:
            # New chat: Only current user message (system prompt is in config)
            current_message = messages[-1]["parts"][0]
            logger.info("New chat - sending only current message", extra={"message_preview": current_message[:50]})
            contents.append({
                "role": "user",
                "parts": [{"text": current_message}]
            })
        else:
            # Existing conversation: Add last 10 context messages + current user message
            logger.info("Existing conversation - adding context messages", extra={"context_count": len(messages) - 1})
            # Add context messages (all except the last one which is current user message)
            for msg in messages[:-1]:
                contents.append({
                    "role": msg["role"],
                    "parts": [{"text": msg["parts"][0]}]
                })
            
            # Add current user message
            current_message = messages[-1]["parts"][0]
            contents.append({
                "role": "user",
                "parts": [{"text": current_message}]
            })
        
        # Get tool definitions
        tools = self.project_tools.get_tool_definitions()
        logger.info("Tools available", extra={"tool_count": len(tools), "tools": [t["name"] for t in tools]})
        
        # Generate response with system prompt and tools in config
        config = types.GenerateContentConfig(
            system_instruction=self.system_prompt,
            tools=[types.Tool(function_declarations=tools)]
        )
        
        logger.info("Calling Gemini API", extra={"model": self.model_name})
        response = self.client.models.generate_content(
            model=self.model_name,
            contents=contents,
            config=config
        )
        logger.info("Received response from Gemini")
        
        # Handle function calls if any
        max_iterations = 5
        iteration = 0
        
        while iteration < max_iterations:
            logger.debug(f"Function call loop iteration: {iteration + 1}/{max_iterations}")
            
            # Check if response has function calls
            if hasattr(response, 'candidates') and response.candidates:
                candidate = response.candidates[0]
                if hasattr(candidate, 'content') and candidate.content:
                    parts = candidate.content.parts
                    
                    # Check for function calls in parts
                    function_calls = []
                    for part in parts:
                        if hasattr(part, 'function_call') and part.function_call is not None:
                            if hasattr(part.function_call, 'name'):
                                function_calls.append(part.function_call)
                    
                    if not function_calls:
                        # No function calls, return text response
                        logger.info("No function calls detected - returning text response")
                        text_parts = [part.text for part in parts if hasattr(part, 'text') and part.text]
                        if text_parts:
                            logger.info("Response generated successfully", extra={"response_length": len(''.join(text_parts))})
                            return ''.join(text_parts)
                        elif hasattr(response, 'text'):
                            logger.info("Response generated successfully", extra={"response_length": len(response.text)})
                            return response.text
                        break
                    
                    # Execute function calls
                    logger.info("Function calls detected", extra={"function_count": len(function_calls), "functions": [fc.name for fc in function_calls if hasattr(fc, 'name')]})
                    
                    for func_call in function_calls:
                        if func_call is None or not hasattr(func_call, 'name'):
                            logger.warning("Skipping invalid function call", extra={"func_call": func_call})
                            continue
                            
                        func_name = func_call.name
                        func_args = getattr(func_call, 'args', {}) or {}
                        logger.info(f"Executing function: {func_name}", extra={"function_args": func_args})
                        func_result = self._execute_tool(func_name, args=func_args)
                        logger.info(f"Function {func_name} executed successfully", extra={"result_keys": list(func_result.keys()) if isinstance(func_result, dict) else "non-dict"})
                        
                        # Add model's function call to contents
                        contents.append({
                            "role": "model",
                            "parts": [{"function_call": {
                                "name": func_name,
                                "args": getattr(func_call, 'args', {})
                            }}]
                        })
                        
                        # Add function response to contents
                        contents.append({
                            "role": "function",
                            "parts": [{"function_response": {
                                "name": func_name,
                                "response": func_result
                            }}]
                        })
                    
                    # Generate new response with function results
                    logger.info("Requesting new response from Gemini with function results")
                    response = self.client.models.generate_content(
                        model=self.model_name,
                        contents=contents,
                        config=config
                    )
                    logger.info("Received updated response from Gemini")
                    iteration += 1
                else:
                    logger.warning("Response candidate has no content")
                    break
            else:
                logger.warning("Response has no candidates")
                break
        
        # Return final response
        if hasattr(response, 'text'):
            logger.info("Returning final response", extra={"response_length": len(response.text)})
            return response.text
        
        logger.error("Failed to generate response - no text found")
        return "I apologize, but I couldn't generate a response."