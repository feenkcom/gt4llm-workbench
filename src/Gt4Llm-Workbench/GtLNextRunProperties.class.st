"
I am the properties of a work session's agent that apply at its next run: what the current run started with, and what the next one gets where it differs.

An agent in a Terminal cannot be changed while it runs, so a change goes into the work session's spec ({{gtMethod:GtLWorkSession>>#changeAgentSettings:}}) and applies at the next Continue or New conversation. An ACP work session shows me too when no run is live. My note names the model the transcript reports, which says what a default model resolved to. My Runs in row changes where the next start runs the agent (Change where the agent runs, {{gtMethod:GtLNextRunProperties>>#runsInOption}}); it is read only when the run mode cannot change now.
"
Class {
	#name : 'GtLNextRunProperties',
	#superclass : 'GtLAgentSessionProperties',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'changing' }
GtLNextRunProperties >> changeRunModeTo: aChoice [
	"The choice of the Runs in row; a refused change says why in the header."

	| anOperation |
	aChoice asSymbol = workSession runMode formChoice ifTrue: [ ^ self ].
	anOperation := workSession changeRunModeTo: aChoice.
	failureText := anOperation isRefused
			ifTrue: [ anOperation summary asString ]
			ifFalse: [ nil ].
	failureText ifNotNil: [ workSession announceAspect: #agentSessionProperties ]
]

{ #category : 'accessing' }
GtLNextRunProperties >> changesOf: aKey [
	aKey = #setup
		ifTrue: [ ^ 'never: the transcripts live in ' , self agentKind transcriptsPlaceText ].
	aKey = #runsIn
		ifTrue: [ ^ 'at the next start (Start and continue, Continue, New conversation)' ].
	^ 'next run (Continue or New conversation)'
]

{ #category : 'accessing' }
GtLNextRunProperties >> configOptions [
	"The values the next run gets, then where the agent runs."

	^ (self configOptionsFrom: self specSettings)
		, (self runsInOption ifNil: [ #() ] ifNotNil: [ :anOption | {anOption} ])
]

{ #category : 'accessing' }
GtLNextRunProperties >> isLive [
	^ false
]

{ #category : 'accessing' }
GtLNextRunProperties >> note [
	"The model the transcript reports says what the default model resolved to."

	^ String
		streamContents: [ :aStream | 
			aStream
				nextPutAll: 'the settings apply to the next run (Continue or New conversation); Runs in changes at once, for the next start'.
			self reportedModel
				ifNotNil: [ :aModel | 
					aStream
						nextPutAll: '; the transcript reports the model ';
						nextPutAll: aModel ] ]
]

{ #category : 'accessing' }
GtLNextRunProperties >> readOnlyRows [
	"The Runs in row of a run that cannot change its run mode now keeps its comment short, so that its value stays whole in a narrow tool; the reason is the comment's tooltip."

	| theRows |
	theRows := OrderedCollection new.
	(self runsInOption isNil and: [ workSession runModeChoices notEmpty ])
		ifTrue: [ theRows
				add: (workSession status noAgentRunRefusal
						ifNil: [ self runsInRowChanging: 'never: the agent has no other run mode' ]
						ifNotNil: [ :aReason | 
							(self runsInRowChanging: 'after this run')
								changesReason: 'at the next start, once this run has ended (' , aReason , ')';
								yourself ]) ].
	theRows
		add: self setupRow;
		add: self mcpServersProperty.
	self runSettings
		ifNotNil: [ :theRunSettings | 
			theRows
				add: ((GtLAgentSessionProperty
						key: #runningWith
						label: 'Running with'
						value: theRunSettings summaryText
						nextValue: nil)
						changes: 'what the current run started with';
						object: theRunSettings;
						yourself) ].
	^ theRows asArray
]

{ #category : 'accessing' }
GtLNextRunProperties >> reportedModel [
	^ workSession activity ifNotNil: [ :anActivity | anActivity latestModel ]
]

{ #category : 'accessing' }
GtLNextRunProperties >> runsInOption [
	"The Runs in row as an option while the run mode may change (GtLWorkSession>>#changeRunModeTo:); nil while an agent run is alive or its liveness is unknown, or when the agent has one run mode only. A refused run mode is marked refused in its choice, and the option's description, the form's tooltip, says why."

	| theChoices theReasons anOption |
	theChoices := workSession runModeChoices.
	theChoices size < 2 ifTrue: [ ^ nil ].
	workSession status noAgentRunRefusal ifNotNil: [ ^ nil ].
	theReasons := OrderedCollection new.
	anOption := self
			select: 'runsIn'
			name: 'Runs in'
			value: workSession runMode formChoice asString
			choices: (theChoices
					collect: [ :each | 
						| aLabel |
						aLabel := (GtLAgentRunMode formChoiceClassAt: each) formLabel.
						each asString
							-> ((workSession refusalToRunIn: each)
									ifNil: [ aLabel ]
									ifNotNil: [ :aReason | 
										theReasons add: aLabel , ' is refused: ' , aReason.
										aLabel , ' (refused)' ]) ]).
	theReasons
		ifNotEmpty: [ anOption at: 'description' put: ('; ' join: theReasons) ].
	^ anOption
]

{ #category : 'changing' }
GtLNextRunProperties >> setConfigOption: anId value: aValue [
	"Runs in submits Change where the agent runs. A model is changed on its own here: Claude Code's context size is a field of its own, so it is kept. A refusal is announced so the header shows it; an applied change announces the settings."

	| theSettings |
	anId = 'runsIn' ifTrue: [ ^ self changeRunModeTo: aValue ].
	theSettings := anId = 'model'
			ifTrue: [ self specSettings copyWithModel: aValue ]
			ifFalse: [ self specSettings copyWithOption: anId value: aValue ].
	failureText := workSession changeAgentSettings: theSettings.
	failureText ifNotNil: [ workSession announceAspect: #agentSessionProperties ]
]

{ #category : 'accessing' }
GtLNextRunProperties >> summaryPairs [
	"What the current run started with, with the next run's value where it differs; the next run's values without a run."

	^ self runSettings
		ifNil: [ self summaryPairsFrom: self specSettings next: nil ]
		ifNotNil: [ :theRunSettings | self summaryPairsFrom: theRunSettings next: self specSettings ]
]
