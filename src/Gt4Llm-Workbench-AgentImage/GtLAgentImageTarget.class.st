"
I am the agent image as the target of its own operations: its startup and the single steps the workbench image asks for.

{{gtClass:GtLStartupRun}} makes me at each start ({{gtMethod:GtLAgentImageTarget class>>#startupRun:}}). My id names the work session (`agentImage:<name>`), my journal is logs/agent-image-journal.jsonl of the session folder, and my one fact is startupSteps, the steps of the descriptor's spec as records, from which {{gtClass:GtLStartupPlanner}} plans. The actions of my operations reach the startup run through me ({{gtMethod:GtLAgentImageTarget>>#startupRun}}).
"
Class {
	#name : 'GtLAgentImageTarget',
	#superclass : 'GtLTarget',
	#instVars : [
		'startupRun'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Image',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Image'
}

{ #category : 'instance creation' }
GtLAgentImageTarget class >> startupRun: aStartupRun [
	^ (self
		id: 'agentImage:' , aStartupRun descriptor name
		environment: aStartupRun environment
		journal: (GtLJournal file: aStartupRun journalFile)
		factSource: (GtLBlockFactSource new
				at: 'startupSteps'
					put: [ (aStartupRun steps collect: [ :each | each asSpecDictionary ]) asArray ];
				yourself)) setStartupRun: aStartupRun
]

{ #category : 'initialization' }
GtLAgentImageTarget >> setStartupRun: aStartupRun [
	startupRun := aStartupRun
]

{ #category : 'accessing' }
GtLAgentImageTarget >> startupRun [
	"The startup of this agent image's VM session: the steps of my operations run with it."

	^ startupRun
]
