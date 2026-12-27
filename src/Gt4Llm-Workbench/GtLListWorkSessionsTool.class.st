"
I am the listWorkSessions tool: I answer the summaries of all work sessions of the workbench ({{gtClass:GtLWorkSessionSummaries}}), from the facts the monitor last observed.
"
Class {
	#name : 'GtLListWorkSessionsTool',
	#superclass : 'GtLWorkbenchTool',
	#category : 'Gt4Llm-Workbench-WorkbenchTools',
	#package : 'Gt4Llm-Workbench',
	#tag : 'WorkbenchTools'
}

{ #category : 'accessing' }
GtLListWorkSessionsTool >> description [
	^ 'Answers the summaries of all work sessions of the Agent Workbench, from the facts the monitor last observed: workSessionId, conversationId, title, agent (claude, codex, or none for an image only), runMode (terminal or acp), status (its label), state (the state key waitUntilWorkSession takes: running, stopped, incomplete, busy, ...), agentState (working, waitingForYou, needsPermission, ended, ...), agentRunning, workspace, agentFolder, ports, mcpUrl, now (what the agent does at the moment: its current tool, or its last answer after a turn), lastAnswer and lastOutcome (how the last operation of the work session ended). A launched session has finished its task when its agentState is waitingForYou; lastAnswer is then its final message. lastAnswer is the answer of the latest turn the agent ended: when the agent stopped or was interrupted in a later turn, it belongs to an earlier prompt, and then says that the latest prompt has no answer.'
]

{ #category : 'accessing' }
GtLListWorkSessionsTool >> name [
	^ 'listWorkSessions'
]

{ #category : 'executing' }
GtLListWorkSessionsTool >> privatePerformToolCall: aToolCall inContext: anExecutionContext [
	^ GtLWorkSessionSummaries of: self workbench workSessions
]
