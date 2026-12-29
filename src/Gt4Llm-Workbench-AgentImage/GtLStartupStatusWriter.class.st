"
I write the startup status of an agent image from the events of its operations, so that the workbench image sees each step as it runs.

{{gtClass:GtLAgentImageStartup}} subscribes me to its operation environment ({{gtMethod:GtLOperationEnvironment>>#subscribe:}}). After every step event ({{gtMethod:GtLStartupStatusWriter>>#operation:appended:}}) the step's row in startup-status.json ({{gtClass:GtLStartupStatus}}) takes its state, message and stack, the step's trace goes to logs/startup.jsonl, and the status is written. At the end of the startup the status becomes ready or failed, and the rows that never ran are skipped. A fatal step that failed fails the startup; a failed step of a single-step run fails only its row, since the image runs on.

A refused startup ({{gtMethod:GtLStartupStatusWriter>>#refused:}}) gets one failed row, Plan the startup, with the reason, so the Start that waits ends with it. The rows keep the states the workbench image reads ({{gtMethod:GtLStartupStatusWriter>>#statusStateOf:}}): for example, a step skipped because its check was satisfied is done.
"
Class {
	#name : 'GtLStartupStatusWriter',
	#superclass : 'Object',
	#instVars : [
		'agentImageStartup'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Image',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Image'
}

{ #category : 'instance creation' }
GtLStartupStatusWriter class >> agentImageStartup: anAgentImageStartup [
	^ self new setAgentImageStartup: anAgentImageStartup
]

{ #category : 'accessing' }
GtLStartupStatusWriter class >> planningLabel [
	"The row of a refused startup."

	^ 'Plan the startup'
]

{ #category : 'observing' }
GtLStartupStatusWriter >> operation: anOperation appended: anEvent [
	"The status is the projection of the startup operation and of the single-step runs of this image: written after every step event and at the end."

	| isStartup |
	(#(#stepStarted #stepEnded #ended) includes: anEvent name) ifFalse: [ ^ self ].
	isStartup := anOperation id = agentImageStartup startupOperationId.
	anEvent name = #stepStarted
		ifTrue: [ self
				step: anEvent step
				of: anOperation
				is: #running
				message: nil ].
	anEvent name = #stepEnded ifTrue: [ self stepEnded: anEvent of: anOperation ].
	(anEvent name = #ended and: [ isStartup ])
		ifTrue: [ self startupEnded: anEvent of: anOperation ].
	(anEvent name = #ended and: [ isStartup not ]) ifTrue: [ ^ self ].
	agentImageStartup writeStatus
]

{ #category : 'writing' }
GtLStartupStatusWriter >> refused: anOperation [
	"A refused startup is a failed status whose first row says why, so the Start that waits ends with the reason; the rows of the plan were skipped because an earlier fatal step failed, as before."

	| aStatus |
	aStatus := agentImageStartup status.
	aStatus steps
		do: [ :each | 
			each
				at: 'state' put: #skipped;
				at: 'message' put: 'an earlier fatal step failed' ].
	aStatus steps
		addFirst: (OrderedDictionary new
				at: 'label' put: self class planningLabel;
				yourself).
	aStatus
		step: self class planningLabel
		state: #failed
		fatal: true
		message: anOperation reason.
	aStatus state: #failed.
	agentImageStartup
		log: self class planningLabel , ': refused: ' , anOperation reason asString.
	agentImageStartup writeStatus
]

{ #category : 'initialization' }
GtLStartupStatusWriter >> setAgentImageStartup: anAgentImageStartup [
	agentImageStartup := anAgentImageStartup
]

{ #category : 'observing' }
GtLStartupStatusWriter >> startupEnded: anEvent of: anOperation [
	"Ready when the operation ended done; any other end fails the image. A step that never ran was skipped because an earlier fatal step failed, as before."

	anOperation plan steps
		do: [ :each | 
			((agentImageStartup statusOf: each label at: 'state') ifNil: [ #pending ]) asSymbol
				= #pending
				ifTrue: [ agentImageStartup status
						step: each label
						state: #skipped
						fatal: each action isFatal
						message: 'an earlier fatal step failed' ] ].
	agentImageStartup status
		state: ((anEvent data at: 'state') asSymbol = #done
				ifTrue: [ #ready ]
				ifFalse: [ #failed ])
]

{ #category : 'private' }
GtLStartupStatusWriter >> statusStateOf: aStepState [
	"The states the status has always had: a step skipped because its check was satisfied is done, a cancelled or interrupted one failed, one that never ran skipped."

	aStepState = #skipped ifTrue: [ ^ #done ].
	(#(#cancelled #interrupted) includes: aStepState) ifTrue: [ ^ #failed ].
	(#(#checking #pending) includes: aStepState) ifTrue: [ ^ #pending ].
	aStepState = #notRun ifTrue: [ ^ #skipped ].
	^ aStepState
]

{ #category : 'private' }
GtLStartupStatusWriter >> step: anIndex of: anOperation is: aState message: aMessage [
	| aPlanStep |
	aPlanStep := anOperation plan steps at: anIndex.
	agentImageStartup status
		step: aPlanStep label
		state: aState
		fatal: aPlanStep action isFatal
		message: aMessage
]

{ #category : 'observing' }
GtLStartupStatusWriter >> stepEnded: anEvent of: anOperation [
	"A step's row takes its state, message and stack. A fatal step that failed fails the startup; a step of a single-step run that failed fails only its row, since the image runs on."

	| aPlanStep aState |
	aPlanStep := anOperation plan steps at: anEvent step.
	aState := self statusStateOf: (anEvent data at: 'state') asSymbol.
	self
		step: anEvent step
		of: anOperation
		is: aState
		message: (anEvent data at: 'message' ifAbsent: [ nil ]).
	(anEvent data at: 'stack' ifAbsent: [ nil ])
		ifNotNil: [ :theLines | agentImageStartup status step: aPlanStep label stack: theLines ].
	aState = #failed
		ifTrue: [ agentImageStartup
				log: aPlanStep label , ': failed: '
						, (anEvent data at: 'message' ifAbsent: [ '' ]) asString.
			(aPlanStep isBestEffort not
				and: [ anOperation id = agentImageStartup startupOperationId ])
				ifTrue: [ agentImageStartup status state: #failed ] ]
		ifFalse: [ agentImageStartup log: aPlanStep label , ': done' ].
	agentImageStartup
		appendTraceOf: aPlanStep
		trace: (anEvent data at: 'trace' ifAbsent: [ Dictionary new ])
]

{ #category : 'subscribing' }
GtLStartupStatusWriter >> value: anOperationEventAppended [
	"As a subscriber of an operation environment (GtLOperationEnvironment>>#subscribe:)."

	self
		operation: anOperationEventAppended operation
		appended: anOperationEventAppended event
]
