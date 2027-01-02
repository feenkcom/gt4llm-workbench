"
I am the guard of a change of run mode: the work session's agent can run in my run mode now, with no live run, MCP servers that run mode can carry and, for a Terminal, a terminal application ({{gtMethod:GtLWorkSession>>#refusalToRunIn:}}), and what only the host tells when asked, such as a Linux host without a terminal program ({{gtMethod:GtLAgentRunMode>>#hostRefusalToStartIn:}}). I change nothing; I fail with the reason when it cannot.
"
Class {
	#name : 'GtLCheckRunModeAction',
	#superclass : 'GtLWorkSessionAction',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'instance creation' }
GtLCheckRunModeAction class >> choice: aChoice [
	^ self
		with: (Dictionary new
				at: 'runMode' put: aChoice asString;
				yourself)
]

{ #category : 'declaring' }
GtLCheckRunModeAction class >> jsonType [
	^ 'session.checkRunMode'
]

{ #category : 'declaring' }
GtLCheckRunModeAction class >> parameters [
	^ {GtLActionParameter named: #runMode kind: #string}
]

{ #category : 'accessing' }
GtLCheckRunModeAction >> intent [
	^ 'refuses what a start in this run mode would refuse: a live agent run or one of unknown liveness, an agent that cannot run in it, an MCP server it cannot carry, a missing terminal; nothing is changed yet'
]

{ #category : 'accessing' }
GtLCheckRunModeAction >> label [
	^ 'Check where the agent can run'
]

{ #category : 'running' }
GtLCheckRunModeAction >> performIn: aContext [
	"Again when it runs, since the plan was made: what refuses the run mode (GtLWorkSession>>#refusalToRunIn:), then what only the host can tell (GtLAgentRunMode>>#hostRefusalToStartIn:), such as a Linux host with no terminal program. A change to a Terminal tells what the agent would stop at there before the prompt (GtLAgentKind>>#onboardingNoteIn:)."

	| aWorkSession aChoice aMode |
	aWorkSession := self workSessionIn: aContext.
	aChoice := (self at: #runMode) asSymbol.
	(aWorkSession refusalToRunIn: aChoice)
		ifNotNil: [ :aReason | ^ self error: aReason ].
	aMode := aWorkSession runModeFor: aChoice.
	(aMode hostRefusalToStartIn: aWorkSession)
		ifNotNil: [ :aReason | ^ self error: aReason ].
	aContext
		message: 'the agent can run ' , aMode runsInPhrase
				, (aMode drivesTheAgentThroughAcp
						ifTrue: [ '' ]
						ifFalse: [ (aWorkSession spec agentKind onboardingNoteIn: aWorkSession)
								ifNil: [ '' ]
								ifNotNil: [ :aNote | '; ' , aNote ] ])
]
