Extension { #name : 'GtLSessionChatRun' }

{ #category : '*Gt4Llm-Workbench' }
GtLSessionChatRun >> imageToolCallOf: aToolCall [
	"How the agent image ran aToolCall, a tool call of my chat: a chat of a stored session knows no agent image (GtLWorkSessionChatRun>>#imageToolCallOf:)."

	^ nil
]
