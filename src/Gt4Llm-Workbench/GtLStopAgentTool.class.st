"
I am the stopAgent MCP tool: I stop the live agent run of a work session; the image keeps running.
"
Class {
	#name : 'GtLStopAgentTool',
	#superclass : 'GtLWorkbenchTool',
	#category : 'Gt4Llm-Workbench-Manager',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Manager'
}

{ #category : 'accessing' }
GtLStopAgentTool >> description [
	^ 'Stops the agent of a work session (its process and terminal); the image keeps running, so a later sendPrompt can continue the conversation. Answers the summary with the outcome, or an error with the reason when the stop is refused (no live agent, busy with another operation, ...).'
]

{ #category : 'accessing' }
GtLStopAgentTool >> name [
	^ 'stopAgent'
]

{ #category : 'executing' }
GtLStopAgentTool >> privatePerformToolCall: aToolCall inContext: anExecutionContext [
	^ self
		workSessionIn: aToolCall
		ifFound: [ :aWorkSession | self outcomeOf: (aWorkSession submitWithoutConfirmation: #stopAgent) ]
]

{ #category : 'magritte' }
GtLStopAgentTool >> workSessionIdDescription [
	<magritteDescription>
	^ self class workSessionIdDescription
]
