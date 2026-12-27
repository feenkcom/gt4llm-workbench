"
I am the properties of a work session's agent that apply at its next run: what the current run started with, and what the next one gets where it differs.

An agent in a Terminal cannot be changed while it runs, so a change goes into the work session's spec ({{gtMethod:GtLWorkSession>>#changeAgentSettings:}}) and applies at the next Continue or New conversation. An ACP work session shows me too when no run is live, or when its agent image cannot report the live session's options. My note names the model the transcript reports, which says what a default model resolved to.
"
Class {
	#name : 'GtLNextRunProperties',
	#superclass : 'GtLAgentSessionProperties',
	#instVars : [
		'extraNote'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'accessing' }
GtLNextRunProperties >> changesOf: aKey [
	aKey = #setup
		ifTrue: [ ^ 'never: the transcripts live in ' , self agentKind transcriptsPlaceText ].
	^ 'next run (Continue or New conversation)'
]

{ #category : 'accessing' }
GtLNextRunProperties >> configOptions [
	"The values the next run gets."

	^ self configOptionsFrom: self specSettings
]

{ #category : 'accessing' }
GtLNextRunProperties >> extraNote: aString [
	extraNote := aString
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
			extraNote
				ifNotNil: [ aStream
						nextPutAll: extraNote;
						nextPutAll: '; ' ].
			aStream
				nextPutAll: 'changes apply to the next run (Continue or New conversation)'.
			self reportedModel
				ifNotNil: [ :aModel | 
					aStream
						nextPutAll: '; the transcript reports the model ';
						nextPutAll: aModel ] ]
]

{ #category : 'accessing' }
GtLNextRunProperties >> readOnlyRows [
	| theRows |
	theRows := OrderedCollection new.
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

{ #category : 'changing' }
GtLNextRunProperties >> setConfigOption: anId value: aValue [
	"A model is changed on its own here: Claude Code's context size is a field of its own, so it is kept. A refusal is announced so the header shows it; an applied change announces the settings."

	| theSettings |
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
