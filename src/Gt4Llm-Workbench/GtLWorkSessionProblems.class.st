"
I am the problems of one work session, of two kinds:
- blocking problems hold its row in the state Descriptor problem ({{gtMethod:GtLWorkSessionStatus>>#deriveState}}): those of its session.json, of its identity and of its spec ({{gtMethod:GtLWorkSession>>#applyDescriptor:}}), and a record its writers append to that does not read back;
- notes change no state and are shown on the row ({{gtMethod:GtLWorkSessionStatus>>#label}}): a known row's session.json that turned unreadable (no descriptor is written until it reads again), a last outcome that was not persisted (until the next write), a marking of the image's worlds with a new title or colour that failed ({{gtMethod:GtLWorkSessionImageController>>#remarkWorldsIfChanged}}), the agent configuration that failed, the lifecycle and pre-copy hooks that add nothing ({{gtClass:GtLLifecycleHookProblem}}, never a refusal, DEC-72), the hook actions that failed at #beforeStop in the latest operation that ran them, the problems of the latest operation that ended ({{gtMethod:GtLWorkSessionProblems>>#noteEndOf:}}), and each owned process that survived an end, until it is gone ({{gtMethod:GtLWorkSessionProblems>>#forgetGoneSurvivors}}).

A work session has one of me ({{gtMethod:GtLWorkSession>>#problems}}), and every problem of it goes here, never into a list of its own. A probe keeps a copy that does not change ({{gtMethod:GtLWorkSessionProblems>>#snapshot}}) in its facts, so the next probe can tell what changed. The hooks are asked once per set of hook records ({{gtMethod:GtLWorkSessionProblems>>#hookProblems}}), so a probe or a render of the row does not ask them again.
"
Class {
	#name : 'GtLWorkSessionProblems',
	#superclass : 'Object',
	#instVars : [
		'workSession',
		'blocking',
		'notes',
		'descriptorReadProblem',
		'descriptorWriteProblem',
		'hookProblems',
		'failedHookActions',
		'operationProblems',
		'survivors',
		'latestEnded'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLWorkSessionProblems class >> blocking: theBlocking notes: theNotes [
	"A copy that no longer changes, as a probe keeps in its facts."

	^ self new setBlocking: theBlocking notes: theNotes
]

{ #category : 'instance creation' }
GtLWorkSessionProblems class >> none [
	^ self blocking: #() notes: #()
]

{ #category : 'instance creation' }
GtLWorkSessionProblems class >> workSession: aWorkSession [
	^ self new setWorkSession: aWorkSession
]

{ #category : 'blocking' }
GtLWorkSessionProblems >> add: aString [
	blocking add: aString
]

{ #category : 'accessing' }
GtLWorkSessionProblems >> blocking [
	"The problems that hold the row in the state Descriptor problem."

	workSession ifNil: [ ^ blocking ].
	^ blocking asArray , self recordProblems
]

{ #category : 'blocking' }
GtLWorkSessionProblems >> descriptorProblems: aCollection [
	"The problems of a session.json just applied: its own, those of its identity and those of its spec."

	blocking := aCollection asOrderedCollection
]

{ #category : 'notes' }
GtLWorkSessionProblems >> descriptorReadProblem: aString [
	"A known row whose session.json turned unreadable keeps its last spec, facts and state; no descriptor is written until it reads again."

	descriptorReadProblem := aString
]

{ #category : 'notes' }
GtLWorkSessionProblems >> descriptorWriteProblem: aStringOrNil [
	"A write that fails is a note until the next write succeeds, never a problem of the descriptor: the descriptor on disk is still the last one written."

	descriptorWriteProblem := aStringOrNil
]

{ #category : 'notes' }
GtLWorkSessionProblems >> failedHookActions [
	"The texts of the lifecycle hooks' actions that failed at #beforeStop in the latest operation that ran them: Stop went on without them (GtLWorkSessionPlanner class>>#bestEffortPoints)."

	^ failedHookActions
]

{ #category : 'notes' }
GtLWorkSessionProblems >> forgetDescriptorReadProblem [
	"Whether there was one to forget."

	descriptorReadProblem ifNil: [ ^ false ].
	descriptorReadProblem := nil.
	^ true
]

{ #category : 'operations' }
GtLWorkSessionProblems >> forgetGoneSurvivors [
	"At an end and after each probe: a survivor that is gone is no longer a note; one whose liveness cannot be read stays."

	survivors := self survivors
			select: [ :each | 
				[ each key environment host isAlive: each value ]
					on: Error
					do: [ :anError | anError return: true ] ]
]

{ #category : 'views' }
GtLWorkSessionProblems >> gtProblemsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Problems';
		priority: 10;
		question: 'Which problems block this work session, and which are only notes?';
		items: [ self rows ];
		column: 'Kind'
			text: [ :each | each key ]
			width: 80;
		column: 'Problem' text: [ :each | each value ];
		send: [ :each | each value ]
]

{ #category : 'notes' }
GtLWorkSessionProblems >> hasUnreadableDescriptor [
	^ descriptorReadProblem notNil
]

{ #category : 'notes' }
GtLWorkSessionProblems >> hookProblems [
	"Where the lifecycle hooks and the pre-copy hooks of the spec add nothing (GtLLifecycleHookProblem): a record that does not read back (a client class that is not loaded), or a hook that signals when it is asked for its actions at a point (a pre-copy hook only at #beforeCopy), for its words on the image's command line or for the first prompt. They never refuse an operation (DEC-72): the plans and the command line leave them out, and they are notes of the row and of the plans' basis."

	| aKey |
	workSession spec ifNil: [ ^ #() ].
	aKey := workSession lifecycleHookRecordsKey.
	(hookProblems notNil and: [ hookProblems key = aKey ])
		ifFalse: [ hookProblems := aKey -> workSession askLifecycleHooks ].
	^ hookProblems value
]

{ #category : 'operations' }
GtLWorkSessionProblems >> noteEndOf: anOperation [
	"The problems of anOperation replace those of the operation before, but an owned process that survived an earlier end stays a note until it is gone (forgetGoneSurvivors). The lifecycle hooks' actions that failed at #beforeStop (its best-effort steps that undo nothing and that ran) replace the earlier ones only when anOperation ran some: a Stop cancelled before them or an Undo leaves the list as it was. All are held in memory only."

	| theRuns |
	self forgetGoneSurvivors.
	survivors := self survivors
			, (anOperation ownedProcesses survivors collect: [ :each | anOperation -> each ]).
	latestEnded := anOperation.
	operationProblems := (anOperation problems
			collect: [ :each | anOperation label , ': ' , each ]) asArray.
	theRuns := anOperation stepRuns
			select: [ :each | 
				each planStep isBestEffort
					and: [ each planStep undoes isNil and: [ #(#done #failed) includes: each state ] ] ].
	theRuns ifEmpty: [ ^ self ].
	failedHookActions := ((theRuns select: [ :each | each state = #failed ])
			collect: [ :each | 
				anOperation label , ': the lifecycle hook''s step '
					, each planStep label printString , ' failed, and ' , anOperation label
					, ' went on: ' , (each message ifNil: [ '' ]) asString ]) asArray
]

{ #category : 'notes' }
GtLWorkSessionProblems >> noteHook: aHook answeredAt: anEntry [
	"A hook that answers again at anEntry is no problem there any more: a problem noted at a use lasts until that use answers again, or until the hook records change."

	| aProblem theProblems theKept |
	hookProblems ifNil: [ ^ self ].
	theProblems := hookProblems value.
	theProblems ifEmpty: [ ^ self ].
	aProblem := GtLLifecycleHookProblem
			hook: aHook
			entry: anEntry
			message: ''.
	theKept := theProblems reject: [ :each | each isSameAs: aProblem ].
	theKept size = theProblems size ifTrue: [ ^ self ].
	hookProblems := hookProblems key -> theKept asArray
]

{ #category : 'notes' }
GtLWorkSessionProblems >> noteHookProblem: aProblem [
	"A hook signalled where the hooks were asked before without a problem (its answer depends on more than its record): it is a problem from now on."

	| theProblems |
	theProblems := self hookProblems.
	(theProblems anySatisfy: [ :each | each isSameAs: aProblem ])
		ifTrue: [ ^ self ].
	hookProblems := hookProblems key -> (theProblems copyWith: aProblem)
]

{ #category : 'accessing' }
GtLWorkSessionProblems >> notes [
	"The problems shown on the row that change no state."

	workSession ifNil: [ ^ notes ].
	^ ({descriptorReadProblem.
		descriptorWriteProblem.
		workSession imageController worldMarkingProblem.
		workSession agentConfigurationProblem} reject: [ :each | each isNil ])
		, (self hookProblems collect: [ :each | each text ]) , failedHookActions
		, ((self survivors reject: [ :each | each key == latestEnded ])
				collect: [ :each | each key label , ': owned process still alive: ' , each value printString ])
		, operationProblems
]

{ #category : 'printing' }
GtLWorkSessionProblems >> printOn: aStream [
	aStream
		print: self blocking size;
		nextPutAll: ' blocking, ';
		print: self notes size;
		nextPutAll: ' notes'
]

{ #category : 'blocking' }
GtLWorkSessionProblems >> recordProblems [
	"An unreadable record the session's writers append to is shown, never written over."

	workSession directory ifNil: [ ^ #() ].
	^ (GtLSentChanges in: workSession directory) readProblem
		ifNil: [ #() ]
		ifNotNil: [ :aProblem | {aProblem} ]
]

{ #category : 'accessing' }
GtLWorkSessionProblems >> rows [
	"Each problem after its kind, the blocking ones first."

	^ (self blocking collect: [ :each | #blocking -> each ]) asArray
		, (self notes collect: [ :each | #note -> each ]) asArray
]

{ #category : 'initialization' }
GtLWorkSessionProblems >> setBlocking: theBlocking notes: theNotes [
	blocking := theBlocking asArray.
	notes := theNotes asArray
]

{ #category : 'initialization' }
GtLWorkSessionProblems >> setWorkSession: aWorkSession [
	workSession := aWorkSession.
	blocking := OrderedCollection new.
	failedHookActions := #().
	operationProblems := #()
]

{ #category : 'accessing' }
GtLWorkSessionProblems >> snapshot [
	^ self class blocking: self blocking notes: self notes
]

{ #category : 'operations' }
GtLWorkSessionProblems >> survivors [
	"Each operation that ended with an owned process still alive, with that process, until it is gone."

	^ survivors ifNil: [ #() ]
]
