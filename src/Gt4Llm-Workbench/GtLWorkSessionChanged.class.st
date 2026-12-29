"
I am announced when something of a work session changed, with the aspect that changed.

A work session announces me on its own announcer and on its workbench's ({{gtMethod:GtLWorkSession>>#announceAspect:}}, {{gtMethod:GtLWorkbench>>#announcer}}), so a view of one work session and a list of all of them both update on me. My aspect is one of #status, #operation, #agent, #activity (of its transcript), #title, #settings, #mcpServers, #imageToolCall (a tool call of its image) and #agentSessionProperties (of its live agent session); a subscriber that follows only some of them tests the aspect. {{gtClass:GtLPendingAgentRequests}} and {{gtClass:GtLCodePolicyPage}} announce me on announcers of their own, with #pendingRequests and #codePolicy. The monitor announces me only when a probe or a record it applied changed something, and only after the change is persisted.
"
Class {
	#name : 'GtLWorkSessionChanged',
	#superclass : 'Announcement',
	#instVars : [
		'workSession',
		'aspect'
	],
	#category : 'Gt4Llm-Workbench-Status',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Status'
}

{ #category : 'accessing' }
GtLWorkSessionChanged >> aspect [
	^ aspect
]

{ #category : 'accessing' }
GtLWorkSessionChanged >> aspect: aSymbol [
	aspect := aSymbol
]

{ #category : 'accessing' }
GtLWorkSessionChanged >> workSession [
	^ workSession
]

{ #category : 'accessing' }
GtLWorkSessionChanged >> workSession: aWorkSession [
	workSession := aWorkSession
]

{ #category : 'accessing' }
GtLWorkSessionChanged >> workbench [
	^ workSession workbench
]
