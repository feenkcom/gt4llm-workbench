Extension { #name : 'GtLWorkSessionSpec' }

{ #category : '*Gt4Llm-Workbench' }
GtLWorkSessionSpec >> folderConfigurationDigest [
	^ agent folderConfigurationDigest
]

{ #category : '*Gt4Llm-Workbench' }
GtLWorkSessionSpec >> runModeOrNoAgent [
	"My run mode, or the null object GtLNoAgentRunMode when I have none (a profile without an agent)."

	^ self runMode ifNil: [ GtLNoAgentRunMode new ]
]
