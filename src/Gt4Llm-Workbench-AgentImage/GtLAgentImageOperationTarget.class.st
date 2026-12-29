"
I am the agent image as the target of its own operations: its startup and the single steps the workbench image asks for.

{{gtClass:GtLAgentImageStartup}} makes me at each start ({{gtMethod:GtLAgentImageOperationTarget class>>#agentImageStartup:}}). My id names the work session (`agentImage:<name>`), my journal is logs/agent-image-journal.jsonl of the session folder, and my one fact is startupSteps, the steps of the descriptor's spec as records, from which {{gtClass:GtLStartupPlanner}} plans. The actions of my operations reach the startup through me ({{gtMethod:GtLAgentImageOperationTarget>>#agentImageStartup}}).
"
Class {
	#name : 'GtLAgentImageOperationTarget',
	#superclass : 'GtLOperationTarget',
	#instVars : [
		'agentImageStartup'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Image',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Image'
}

{ #category : 'instance creation' }
GtLAgentImageOperationTarget class >> agentImageStartup: anAgentImageStartup [
	^ (self
		id: 'agentImage:' , anAgentImageStartup descriptor name
		environment: anAgentImageStartup environment
		journal: (GtLJournal file: anAgentImageStartup journalFile)
		factSource: (GtLBlockFactSource new
				at: 'startupSteps'
					put: [ (anAgentImageStartup steps collect: [ :each | each asSpecDictionary ]) asArray ];
				yourself)) setAgentImageStartup: anAgentImageStartup
]

{ #category : 'accessing' }
GtLAgentImageOperationTarget >> agentImageStartup [
	"The startup of this agent image's VM session: the steps of my operations run with it."

	^ agentImageStartup
]

{ #category : 'initialization' }
GtLAgentImageOperationTarget >> setAgentImageStartup: anAgentImageStartup [
	agentImageStartup := anAgentImageStartup
]
