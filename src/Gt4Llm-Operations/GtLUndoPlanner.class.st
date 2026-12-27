"
I plan the Undo of an operation that did not end done and was not repaired, also one read back after a restart.

My plan runs the operation's pending undo ({{gtMethod:GtLOperation>>#pendingCompensations}}, with that of its repairs that did not end done), newest first; each step names the recorded undo it runs ({{gtMethod:GtLPlanStep>>#undoes}}) and is checked when it runs, so an undo never touches what it did not make. Every step runs whatever an earlier one did (best effort): the Undo fails when one failed, and what did not run done stays pending for another Undo or for Accept as is. An Undo records no undo of its own and journals where the operation journaled.

My gate is the runner's repair rule ({{gtMethod:GtLOperationRunner>>#repairRefusalOf:on:}}), the target's own reasons ({{gtMethod:GtLTarget>>#refusalToUndo:}}), and that something is left to undo: I refuse when nothing is pending, when the processes its undo would stop have ended ({{gtMethod:GtLUndoPlanner>>#stopsOnlyEndedProcesses:on:}}; like the step labels that name a held process, this only reads the host), or when no pending undo can ever run ({{gtMethod:GtLUndoPlanner>>#impossibleUndoOf:}}). An undo that may have run and cannot tell is planned as impossible ({{gtClass:GtLMayHaveRunAction}}), never run again. Ask for me with {{gtMethod:GtLOperation>>#undoPlanOn:}}.
"
Class {
	#name : 'GtLUndoPlanner',
	#superclass : 'GtLPlanner',
	#category : 'Gt4Llm-Operations-Plans',
	#package : 'Gt4Llm-Operations',
	#tag : 'Plans'
}

{ #category : 'planning' }
GtLUndoPlanner >> addStepsTo: aPlan for: aRequest from: aFacts [
	| anOperation |
	anOperation := self operationFor: aRequest from: aFacts.
	aPlan repairs: anOperation id.
	aPlan label: (self labelOf: anOperation).
	aPlan journalsInParent: anOperation plan journalsInParent.
	aPlan runsEveryStep: true.
	anOperation pendingCompensations
		reverseDo: [ :each | 
			| aStep |
			aStep := (aPlan
					add: ((anOperation undoMayHaveRun: each)
							ifTrue: [ GtLMayHaveRunAction of: each value ]
							ifFalse: [ each value ]))
					label: 'Undo: ' , each value label;
					undoes: (anOperation undoKeyOf: each key);
					beBestEffort;
					yourself.
			self
				describe: aStep
				stoppingAHeldProcess: each value
				from: aFacts ]
]

{ #category : 'planning' }
GtLUndoPlanner >> describe: aStep stoppingAHeldProcess: anAction from: aFacts [
	"An undo that stops a living process its target holds as its own (a work session's agent image, GtLTarget>>#nameOfHeldProcessStoppedBy:) says what it stops, and loses what that process holds: the Undo needs a confirmation."

	| aTarget aName |
	aTarget := aFacts target.
	aName := (aTarget nameOfHeldProcessStoppedBy: anAction) ifNil: [ ^ self ].
	(aTarget environment host
		processWithPid: anAction pid
		startTime: anAction startTime) ifNil: [ ^ self ].
	aStep
		intent: 'stops ' , aName , ' (pid ' , anAction pid printString
				, ') without saving: TERM to its process tree, KILL after the timeout; what changed in it since its latest save is lost';
		beLosingWork: 'loses the unsaved work of ' , aName
]

{ #category : 'planning' }
GtLUndoPlanner >> impossibleUndoOf: anOperation [
	"When every pending undo can never run again (GtLAction>>#neverPossibleReasonIn:, as the move back of a folder whose delete from the trash started), the Undo is refused with the first one's reason rather than planned to fail. The actions only read (a step of the operation on a read-only host); one that fails lets the Undo be planned. Only an action with a check of its own answers a reason, and such an action is repeatable, so an undo that may have run (planned as impossible on purpose, GtLMayHaveRunAction) never has one."

	| theReasons |
	theReasons := anOperation pendingCompensations
			collect: [ :each | 
				([ each value
					neverPossibleReasonIn: (GtLOperationStep
							operation: anOperation
							planStep: (GtLPlanStep index: each key step action: each value)) readOnly ]
					on: Error
					do: [ :anError | ^ nil ]) ifNil: [ ^ nil ] ].
	^ 'nothing of ' , anOperation label , ' can be undone: ' , theReasons first
]

{ #category : 'accessing' }
GtLUndoPlanner >> kindKey [
	^ 'undo'
]

{ #category : 'accessing' }
GtLUndoPlanner >> labelFor: aRequest [
	^ 'Undo ' , (aRequest at: self requestKey)
]

{ #category : 'accessing' }
GtLUndoPlanner >> labelOf: anOperation [
	^ 'Undo ' , anOperation label
]

{ #category : 'planning' }
GtLUndoPlanner >> operationFor: aRequest from: aFacts [
	| anId aTarget |
	anId := aRequest at: self requestKey.
	aTarget := aFacts target.
	^ (aTarget environment runner operationAt: anId)
		ifNil: [ aTarget operations detect: [ :each | each id = anId ] ifNone: [ nil ] ]
]

{ #category : 'planning' }
GtLUndoPlanner >> planFor: aRequest on: aTarget [
	"A refused repair is labelled with the operation it names too, when this image knows that operation (its runner's ledger; no journal is read again)."

	| aPlan |
	aPlan := super planFor: aRequest on: aTarget.
	aPlan refusal
		ifNotNil: [ (aTarget environment runner operationAt: (aRequest at: self requestKey))
				ifNotNil: [ :anOperation | aPlan label: (self labelOf: anOperation) ] ].
	^ aPlan
]

{ #category : 'planning' }
GtLUndoPlanner >> refusalOf: aRequest from: aFacts [
	| anOperation |
	anOperation := self operationFor: aRequest from: aFacts.
	anOperation
		ifNil: [ ^ 'no operation ' , (aRequest at: self requestKey) , ' ran on '
				, aFacts target id ].
	(aFacts target environment runner
		repairRefusalOf: anOperation id
		on: aFacts target) ifNotNil: [ :aRefusal | ^ aRefusal ].
	(aFacts target refusalToUndo: anOperation) ifNotNil: [ :aRefusal | ^ aRefusal ].
	anOperation pendingCompensations
		ifEmpty: [ ^ 'nothing of ' , anOperation label , ' is left to undo' ].
	(anOperation pendingCompensations
		allSatisfy: [ :each | self stopsOnlyEndedProcesses: each value on: aFacts target ])
		ifTrue: [ ^ 'nothing of ' , anOperation label
				, ' is left to undo: the processes its undo would stop have ended' ].
	^ self impossibleUndoOf: anOperation
]

{ #category : 'accessing' }
GtLUndoPlanner >> requestKey [
	^ 'undoOf'
]

{ #category : 'planning' }
GtLUndoPlanner >> stopsOnlyEndedProcesses: anAction on: aTarget [
	"An undo that stops a process tree none of whose members lives, and that left no file to delete: its step would only be skipped. So is the stop of a long command an operation was cut during, which ended by itself afterwards (no line of this image said it ended). The liveness is read from the host, as the runner's repair rule reads it (GtLPlanner)."

	^ anAction stopsProcessTree
		and: [ (anAction
				liveTreeOn: aTarget environment host
				environment: aTarget environment) isEmpty
				and: [ (anAction leftoversIn: aTarget environment) isEmpty ] ]
]
