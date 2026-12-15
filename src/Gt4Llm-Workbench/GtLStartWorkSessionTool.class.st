"
I am the startWorkSession MCP tool: I start the image of a stopped work session, without its agent, and answer the summary or the refusal reason.
"
Class {
	#name : 'GtLStartWorkSessionTool',
	#superclass : 'GtLWorkbenchTool',
	#category : 'Gt4Llm-Workbench-Manager',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Manager'
}

{ #category : 'accessing' }
GtLStartWorkSessionTool >> description [
	^ 'Starts the image of a stopped work session (its MCP server and control channel); the agent does not start: when the session is running (waitUntilWorkSession state running), give it a prompt with sendPrompt. Answers the summary with the outcome, or an error with the reason when the start is refused (not stopped, busy, capacity, ...).'
]

{ #category : 'accessing' }
GtLStartWorkSessionTool >> name [
	^ 'startWorkSession'
]

{ #category : 'executing' }
GtLStartWorkSessionTool >> privatePerformToolCall: aToolCall inContext: anExecutionContext [
	^ self
		workSessionIn: aToolCall
		ifFound: [ :aWorkSession | self outcomeOf: (aWorkSession submitWithoutConfirmation: #startImage) ]
]

{ #category : 'magritte' }
GtLStartWorkSessionTool >> workSessionIdDescription [
	<magritteDescription>
	^ self class workSessionIdDescription
]
