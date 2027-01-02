"
I write the run mode of the work session's agent into session.json ({{gtMethod:GtLWorkSession>>#useRunMode:}}): the record I go to replaces the current one, which the spec keeps ({{gtMethod:GtLAgentSpec>>#useRunMode:}}). My parameters are the records I go from and to, so my undo is the same action with them swapped, and I am satisfied when the descriptor holds the record I go to.
"
Class {
	#name : 'GtLChangeRunModeAction',
	#superclass : 'GtLWorkSessionAction',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'instance creation' }
GtLChangeRunModeAction class >> from: anOldRecord to: aNewRecord [
	^ self
		with: (Dictionary new
				at: 'from' put: anOldRecord;
				at: 'to' put: aNewRecord;
				yourself)
]

{ #category : 'declaring' }
GtLChangeRunModeAction class >> jsonType [
	^ 'session.changeRunMode'
]

{ #category : 'declaring' }
GtLChangeRunModeAction class >> parameters [
	^ {GtLActionParameter named: #from kind: #json.
		GtLActionParameter named: #to kind: #json}
]

{ #category : 'running' }
GtLChangeRunModeAction >> checkIn: aContext [
	"The type of the run mode decides: a record of the same type with other parameters, such as the ACP adapter pinned at its first launch, is the same run mode."

	(self workSessionIn: aContext) spec runMode jsonType
		= ((self at: #to) at: 'type')
		ifTrue: [ ^ GtLCheckResult satisfied: 'the descriptor holds this run mode already' ].
	^ GtLCheckResult needed: 'the descriptor holds another run mode'
]

{ #category : 'accessing' }
GtLChangeRunModeAction >> intent [
	^ 'writes the run mode into the descriptor and keeps the one it replaces with its parameters; the next starts run in it'
]

{ #category : 'accessing' }
GtLChangeRunModeAction >> label [
	^ 'Write where the agent runs into session.json'
]

{ #category : 'running' }
GtLChangeRunModeAction >> performIn: aContext [
	| aRunMode |
	aRunMode := GtLRecordTypes new recordFrom: (self at: #to) role: #runMode.
	aRunMode isResolved ifFalse: [ ^ self error: aRunMode problem ].
	(self workSessionIn: aContext) useRunMode: aRunMode.
	aContext message: 'the agent runs ' , aRunMode runsInPhrase , ' from now on'
]

{ #category : 'running' }
GtLChangeRunModeAction >> undoActionIn: aContext [
	^ self class from: (self at: #to) to: (self at: #from)
]
