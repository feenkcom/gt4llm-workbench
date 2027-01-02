"
I am the listWorkSessions tool: I answer the summaries of all work sessions of the workbench ({{gtClass:GtLWorkSessionSummaries}}), from what the monitor last observed.
"
Class {
	#name : 'GtLListWorkSessionsTool',
	#superclass : 'GtLWorkbenchMcpTool',
	#category : 'Gt4Llm-Workbench-McpTools',
	#package : 'Gt4Llm-Workbench',
	#tag : 'McpTools'
}

{ #category : 'accessing' }
GtLListWorkSessionsTool >> description [
	^ 'Answers the summaries of all work sessions of the Agent Workbench, from the facts the monitor last observed: workSessionId, conversationId, title, agent (claude, codex, or none for an image only), runMode (terminal or acp: where the next start runs the agent, the run mode the work session was last started in or set to), memory (where the agent keeps its memory for the next run: for Claude Code agentFolder, off, the name of a memory folder under the root or the path of another; for Codex codexHome, on or off; null without an agent), status (its label), state (the state key waitUntilWorkSession takes: running, stopped, incomplete, busy, ...), agentState (working, waitingForYou, needsPermission, ended, ...), agentRunning, workspace, agentFolder, sharedAgentFolder (the name of the shared agent folder <root>/agents-shared/<name> the agent starts in, as launchWorkSession takes it; null for a folder of its own or an existing folder), agentFolderSharedWith (the other work sessions whose agent starts in the same agent folder; empty when no other one does), ports, mcpUrl, now (what the agent does at the moment: its current tool, or its last answer after a turn), lastAnswer, lastOutcome (how the last operation of the work session ended) and notes (what a launch or a start tells without refusing it, such as why the Default shared agent folder was not taken or that Claude Code in a Terminal stops at its first-run onboarding; empty here and when there is nothing to tell). A launched session has finished its task when its agentState is waitingForYou; lastAnswer is then its final message. lastAnswer is the answer of the latest turn the agent ended, as the Chat shows it: all its answer messages together, never an answer a retry left, and the answer a Stop hook carried while the transcript does not have it yet; when the agent stopped or was interrupted in a later turn (also a prompt cancelled in an ACP session), it belongs to an earlier prompt, and then says that the latest prompt has no answer.'
]

{ #category : 'accessing' }
GtLListWorkSessionsTool >> name [
	^ 'listWorkSessions'
]

{ #category : 'executing' }
GtLListWorkSessionsTool >> privatePerformToolCall: aToolCall inContext: anExecutionContext [
	^ GtLWorkSessionSummaries of: self workbench workSessions
]
