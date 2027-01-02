"
I am a condition an operation kind needs besides the states that allow it, such as ""the image is alive"" or ""the work session has an agent"".

A kind lists its conditions ({{gtMethod:GtLOperationKind>>#needs:}}), so its gate is its states plus its conditions, and every refusal can say what is missing. {{gtMethod:GtLOperationCondition>>#refusalReasonIn:}} answers the reason I refuse for a work session's status, or nil when I hold; {{gtMethod:GtLOperationCondition>>#shortRefusalIn:}} says it in a few words for a disabled menu item. A condition that holds or not whatever the state ({{gtMethod:GtLOperationCondition>>#beforeTheState}}, as having an agent) is asked before the states, so its reason is the one shown in every state.

The built-in conditions are class-side methods, as {{gtMethod:GtLOperationCondition class>>#needsLiveImage}}.
"
Class {
	#name : 'GtLOperationCondition',
	#superclass : 'Object',
	#instVars : [
		'label',
		'refusal',
		'shortRefusal',
		'precedesTheState'
	],
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'instance creation' }
GtLOperationCondition class >> label: aString refusal: aBlock [
	"aBlock answers the refusal reason for a work session status, or nil when the condition holds."

	^ self new setLabel: aString refusal: aBlock
]

{ #category : 'conditions' }
GtLOperationCondition class >> needsAgent [
	^ (self
		label: 'the work session has an agent'
		refusal: [ :aStatus | 
			(aStatus capability: #hasAgent)
				ifTrue: [ nil ]
				ifFalse: [ 'this work session has no agent' ] ])
		shortRefusal: 'no agent';
		beforeTheState;
		yourself
]

{ #category : 'conditions' }
GtLOperationCondition class >> needsContinuableConversation [
	"A prompt given to a live run never interrupts a working turn: it is taken only when the agent waits for you."

	^ (self
		label: 'a conversation the run mode can continue now'
		refusal: [ :aStatus | aStatus refusalToContinueTheConversation ])
		shortRefusal: [ :aStatus | aStatus shortRefusalToContinueTheConversation ];
		yourself
]

{ #category : 'conditions' }
GtLOperationCondition class >> needsFreeInstallation [
	^ (self
		label: 'no other work session runs its installation'
		refusal: [ :aStatus | 
			aStatus probe installationUser
				ifNil: [ nil ]
				ifNotNil: [ :aName | 'the installation is in use by ' , aName , ': stop its image first' ] ])
		shortRefusal: 'installation in use';
		yourself
]

{ #category : 'conditions' }
GtLOperationCondition class >> needsHeadlessVm [
	^ (self
		label: 'an image that starts headless'
		refusal: [ :aStatus | 
			(aStatus capability: #hasWindowedVm)
				ifTrue: [ 'the image starts with a GT VM already: use Start image, then Open a GT window' ]
				ifFalse: [ nil ] ])
		shortRefusal: 'not headless';
		yourself
]

{ #category : 'conditions' }
GtLOperationCondition class >> needsLiveAgentRun [
	^ (self
		label: 'an agent run is alive'
		refusal: [ :aStatus | aStatus isAgentRunAlive ifTrue: [ nil ] ifFalse: [ 'no agent run is alive' ] ])
		shortRefusal: 'no agent run';
		yourself
]

{ #category : 'conditions' }
GtLOperationCondition class >> needsLiveImage [
	^ (self
		label: 'its image process alive'
		refusal: [ :aStatus | 
			aStatus isImageAlive
				ifTrue: [ nil ]
				ifFalse: [ 'its image process is not alive' ] ])
		shortRefusal: 'image not alive';
		yourself
]

{ #category : 'conditions' }
GtLOperationCondition class >> needsNoAgentRun [
	"A change of where the agent runs: the live run must be judged by the run mode it started in, so neither a live run nor one whose liveness is unknown allows it (also an agent alive without its image)."

	^ (self
		label: 'no agent run is alive or of unknown liveness'
		refusal: [ :aStatus | aStatus noAgentRunRefusal ])
		shortRefusal: 'stop the agent first';
		yourself
]

{ #category : 'conditions' }
GtLOperationCondition class >> needsNoLiveAgentRun [
	^ (self
		label: 'no agent run is alive'
		refusal: [ :aStatus | aStatus isAgentRunAlive ifTrue: [ 'an agent run is alive' ] ifFalse: [ nil ] ])
		shortRefusal: 'stop the agent first';
		yourself
]

{ #category : 'conditions' }
GtLOperationCondition class >> needsOwnedImage [
	^ (self
		label: 'the work session owns its image'
		refusal: [ :aStatus | 
			(aStatus capability: #ownsReplaceableImage)
				ifTrue: [ nil ]
				ifFalse: [ 'the work session only uses its installation: Refresh and Update replace only an image the session owns' ] ])
		shortRefusal: 'image not owned';
		yourself
]

{ #category : 'conditions' }
GtLOperationCondition class >> needsPendingRequest [
	^ (self
		label: 'a request of the agent the workbench can answer'
		refusal: [ :aStatus | 
			(aStatus capability: #canAnswerRequests)
				ifFalse: [ 'the run mode cannot answer permission requests from the workbench' ]
				ifTrue: [ aStatus agentState = #needsPermission
						ifTrue: [ nil ]
						ifFalse: [ 'the agent waits for no permission' ] ] ])
		shortRefusal: 'no permission request';
		yourself
]

{ #category : 'instance creation' }
GtLOperationCondition class >> needsRunningRestoredProcess [
	^ (self
		label: 'a process its snapshot brought back, still running'
		refusal: [ :aStatus | 
			((aStatus probe startupStatus
				ifNil: [ #() ]
				ifNotNil: [ :aStartupStatus | aStartupStatus restoredProcesses ])
				anySatisfy: [ :each | (each at: 'state' ifAbsent: [ 'running' ]) = 'running' ])
				ifTrue: [ nil ]
				ifFalse: [ 'its snapshot brought back no process that is still running' ] ])
		shortRefusal: 'nothing restored';
		yourself
]

{ #category : 'conditions' }
GtLOperationCondition class >> needsWindowedVm [
	^ self needsWindowedVmHinting: nil
]

{ #category : 'conditions' }
GtLOperationCondition class >> needsWindowedVmHinting: aHintOrNil [
	"The refusal of a headless image, with what to do instead when there is something."

	^ (self
		label: 'an image started with a GT window (not headless)'
		refusal: [ :aStatus | 
			(aStatus capability: #hasWindowedVm)
				ifTrue: [ nil ]
				ifFalse: [ 'the image was started headless: it cannot show a world'
						, (aHintOrNil ifNil: [ '' ] ifNotNil: [ '; ' , aHintOrNil ]) ] ])
		shortRefusal: 'headless';
		yourself
]

{ #category : 'conditions' }
GtLOperationCondition class >> needsWritableDescriptor [
	"A session.json of a newer format, or one that does not read, is never written over: an operation whose effect is written there (Rename) would always fail."

	^ (self
		label: 'its session.json may be written'
		refusal: [ :aStatus | 
			(aStatus capability: #hasWritableDescriptor)
				ifTrue: [ nil ]
				ifFalse: [ 'its session.json is read-only: see the descriptor problem' ] ])
		shortRefusal: 'read-only';
		yourself
]

{ #category : 'initialization' }
GtLOperationCondition >> beforeTheState [
	"I hold or not whatever the work session's state, so a kind asks me before its states: having an agent, for instance."

	precedesTheState := true
]

{ #category : 'accessing' }
GtLOperationCondition >> label [
	^ label
]

{ #category : 'testing' }
GtLOperationCondition >> precedesTheState [
	^ precedesTheState == true
]

{ #category : 'printing' }
GtLOperationCondition >> printOn: aStream [
	aStream nextPutAll: label
]

{ #category : 'testing' }
GtLOperationCondition >> refusalReasonIn: aStatus [
	^ refusal value: aStatus
]

{ #category : 'initialization' }
GtLOperationCondition >> setLabel: aString refusal: aBlock [
	label := aString.
	refusal := aBlock
]

{ #category : 'initialization' }
GtLOperationCondition >> shortRefusal: aString [
	shortRefusal := aString
]

{ #category : 'accessing' }
GtLOperationCondition >> shortRefusalIn: aStatus [
	"A few words for a disabled menu item, naming what is missing: a text, or a block of the status when the reason varies."

	shortRefusal ifNil: [ ^ label ].
	^ shortRefusal isBlock ifTrue: [ shortRefusal value: aStatus ] ifFalse: [ shortRefusal ]

]
