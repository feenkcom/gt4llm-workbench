Extension { #name : 'GtLWorkSessionSpec' }

{ #category : '*Gt4Llm-Workbench' }
GtLWorkSessionSpec >> launchModeOrNoAgent [
	"My launch mode, or the null object GtLNoAgentLaunchMode when I have none (a descriptor or profile written before profiles without an agent used it)."

	^ launchMode ifNil: [ GtLNoAgentLaunchMode new ]
]
