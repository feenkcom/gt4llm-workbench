"
I am the listWorkSessions MCP tool: I answer the summaries of the workbench's work sessions.
"
Class {
	#name : 'GtLListWorkSessionsTool',
	#superclass : 'GtLWorkbenchTool',
	#category : 'Gt4Llm-Workbench-Manager',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Manager'
}

{ #category : 'accessing' }
GtLListWorkSessionsTool >> description [
	^ 'Answers the summaries of all work sessions of the Agent Workbench, from the facts the monitor last observed: workSessionId, agentSessionId, title, agent (claude, codex, or none for an image only), runMode (terminal or acp), status, agentState (working, waitingForYou, needsPermission, ended, ...), agentRunning, workspace, agentFolder, ports, mcpUrl and lastAnswer. A launched session has finished its task when its agentState is waitingForYou; lastAnswer is then its final message. lastAnswer is the answer of the latest turn the agent ended: when the agent stopped or was interrupted in a later turn, it belongs to an earlier prompt, and now says that the latest prompt has no answer.'
]

{ #category : 'accessing' }
GtLListWorkSessionsTool >> name [
	^ 'listWorkSessions'
]

{ #category : 'executing' }
GtLListWorkSessionsTool >> privatePerformToolCall: aToolCall inContext: anExecutionContext [
	^ GtLWorkSessionSummaries of: self workbench workSessions
]
