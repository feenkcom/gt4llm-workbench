"
I am what is left to undo of one operation: the undo actions it journaled before each change, less those that ran or were skipped since, computed from its events, live or read back.

{{gtMethod:GtLPendingUndo>>#record:step:addedWhileRunning:}} journals an undo before its change. {{gtMethod:GtLPendingUndo>>#ownActions}} is the operation's own undo after its last commit point, for the steps that started. {{gtMethod:GtLPendingUndo>>#actionsWithRepairs:}} is the one pending rule: the own undo plus that of the repairs, less what an Undo of it ran, and nothing for an operation that ended done, is a repair or was repaired. An Undo runs it ({{gtClass:GtLUndoPlanner}}), and a rotation keeps its lines ({{gtMethod:GtLJournalRotation>>#linesToCarryFrom:recent:}}).

On a failure or a cancel I run the operation's own undo, newest first, each checked first and its start journaled first ({{gtMethod:GtLPendingUndo>>#run}}); while I run, a cancel no longer cuts a wait. The undo that stops a process the operation no longer owns is journaled as skipped ({{gtMethod:GtLPendingUndo>>#skipTheStopOf:}}).
"
Class {
	#name : 'GtLPendingUndo',
	#superclass : 'Object',
	#instVars : [
		'operation',
		'actionsBySequence',
		'isRunning'
	],
	#category : 'Gt4Llm-Operations-Running',
	#package : 'Gt4Llm-Operations',
	#tag : 'Running'
}

{ #category : 'accessing' }
GtLPendingUndo class >> keyOf: anUndoLine [
	"How a step of an Undo names the undo it runs (GtLPlanStep>>#undoes): the operation and the sequence of its undo line."

	^ anUndoLine operationId , '#' , anUndoLine sequence printString
]

{ #category : 'instance creation' }
GtLPendingUndo class >> operation: anOperation [
	^ self new setOperation: anOperation
]

{ #category : 'accessing' }
GtLPendingUndo >> actions [
	"What an Undo of my operation runs, newest last, each as its undo line -> its action: of an operation that is not a repair and is not repaired, its own pending undo and that of its repairs (a Plan again or Retry that was interrupted, or whose own undo failed; an Undo records none), less every undo that ran done or skipped in a step of an Undo of it (each step names the undo it runs)."

	^ self actionsWithRepairs: operation repairs
]

{ #category : 'accessing' }
GtLPendingUndo >> actionsWithRepairs: theRepairs [
	"The one pending rule, also of the rotation, which gives the repairs it read."

	| thePending theUndone |
	(operation plan isNil
		or: [ operation isRepair
				or: [ operation state = #done or: [ theRepairs anySatisfy: [ :each | each isDone ] ] ] ])
		ifTrue: [ ^ #() ].
	theUndone := Set new.
	theRepairs
		do: [ :aRepair | 
			aRepair stepRuns
				do: [ :aRun | 
					(aRun planStep undoes notNil
						and: [ #(#done #skipped) includes: aRun eventState ])
						ifTrue: [ theUndone add: aRun planStep undoes ] ] ].
	thePending := self ownActions asOrderedCollection.
	theRepairs do: [ :aRepair | thePending addAll: aRepair pendingUndo ownActions ].
	^ thePending
		reject: [ :each | theUndone includes: (self class keyOf: each key) ]
]

{ #category : 'views' }
GtLPendingUndo >> gtActionsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Pending undo';
		question: 'What would an Undo of this operation run, and in which order?';
		priority: 20;
		items: [ self actions reversed ];
		column: 'Of step'
			text: [ :each | each key step ]
			width: 60;
		column: 'Undo' text: [ :each | each value label ];
		column: 'Recorded'
			text: [ :each | 
				(each key data at: 'addedWhileRunning')
					ifTrue: [ 'while it ran' ]
					ifFalse: [ 'before it ran' ] ];
		send: [ :each | each value ];
		updateWhen: GtLOperationChanged in: [ operation announcer ]
]

{ #category : 'testing' }
GtLPendingUndo >> isEmpty [
	^ self actions isEmpty
]

{ #category : 'testing' }
GtLPendingUndo >> isRunning [
	"While my operation runs its own undo: a cancel no longer stops a wait (GtLStepContext>>#isCancelPending)."

	^ isRunning
]

{ #category : 'testing' }
GtLPendingUndo >> isUndone: anUndoLine [
	^ operation events
		anySatisfy: [ :each | 
			each name = #undoEnded
				and: [ (each data at: 'of' ifAbsent: [ nil ]) = anUndoLine sequence ] ]
]

{ #category : 'accessing' }
GtLPendingUndo >> liveProcessesOn: aHost [
	"My pending undos that stop a process which runs on aHost: only an Undo of my operation stops those. A process my operation's target holds as its own (GtLOperationTarget>>#nameOfHeldProcessStoppedBy:) is not my operation's."

	^ (self actions collect: [ :each | each value ])
		select: [ :each | 
			each stopsProcessTree
				and: [ (operation target isNil
						or: [ (operation target nameOfHeldProcessStoppedBy: each) isNil ])
						and: [ (aHost processWithPid: each pid startTime: each startTime) notNil ] ] ]
]

{ #category : 'accessing' }
GtLPendingUndo >> operation [
	^ operation
]

{ #category : 'accessing' }
GtLPendingUndo >> ownActions [
	"My operation's recorded undo after its last commit that it did not run done or skip itself, each as its undo line -> its action (read back from its record after a restart). Only the undo of a step whose stepStarted line is in the journal: a step that never started never needs its undo."

	| thePending theStarted |
	thePending := OrderedCollection new.
	theStarted := Set new.
	operation events
		do: [ :each | 
			each name = #committed ifTrue: [ thePending removeAll: thePending copy ].
			each name = #undoRecorded ifTrue: [ thePending add: each ].
			each name = #stepStarted ifTrue: [ theStarted add: each step ].
			(each name = #undoEnded
				and: [ #('done' 'skipped') includes: (each data at: 'state') asString ])
				ifTrue: [ thePending
						removeAllSuchThat: [ :aRecorded | aRecorded sequence = (each data at: 'of') ] ] ].
	^ (thePending select: [ :each | theStarted includes: each step ])
		collect: [ :each | 
			each
				-> (actionsBySequence
						at: each sequence
						ifAbsent: [ GtLAction fromRecord: (each data at: 'action') ]) ]
]

{ #category : 'printing' }
GtLPendingUndo >> printOn: aStream [
	aStream
		nextPutAll: 'Pending undo of ';
		nextPutAll: operation label;
		nextPutAll: ': ';
		print: self actions size
]

{ #category : 'recording' }
GtLPendingUndo >> record: anAction step: anIndex addedWhileRunning: aBoolean [
	"Write-ahead: the undo is in the journal before the change it undoes is made. Answers why it is not (nil when it is): a step whose undo line is not in the journal does not perform. An undo added while the step runs is kept in memory when its line fails, since the change may be made already."

	| aRecord |
	aRecord := operation
			record: #undoRecorded
			step: anIndex
			data: (OrderedDictionary new
					at: 'action' put: anAction asRecord;
					at: 'label' put: anAction label;
					at: 'addedWhileRunning' put: aBoolean;
					yourself)
			keepUnwritten: aBoolean.
	aRecord key
		ifNotNil: [ :anEvent | actionsBySequence at: anEvent sequence put: anAction ].
	^ aRecord value
]

{ #category : 'running' }
GtLPendingUndo >> run [
	"My operation's own uncommitted steps are undone, last first, until it is inert. Never once its image lost the lease: the lease is asked before each undo, and the new holder finds them pending in the journal."

	operation isInert ifTrue: [ ^ self ].
	isRunning := true.
	[ self runOwnActions ] ensure: [ isRunning := false ]
]

{ #category : 'running' }
GtLPendingUndo >> run: anAction of: anUndoLine [
	"An undo is checked before it runs (satisfied when the world already is as it leaves it), its start is journaled before its perform (undoStarted), and the lease is asked before its check and before its perform. An undo whose start line cannot be written does not run."

	| aStep aCheck aState aMessage |
	operation isInert ifTrue: [ ^ self ].
	aStep := GtLStepContext
			operation: operation
			planStep: ((GtLPlanStep index: anUndoLine step action: anAction)
					label: 'Undo: ' , anAction label).
	aCheck := [ anAction checkIn: aStep readOnly ]
			on: Error
			do: [ :anError | 
				anError
					return: (GtLCheckResult impossible: 'its check failed: ' , anError messageText) ].
	aCheck isSatisfied
		ifTrue: [ aState := #skipped.
			aMessage := aCheck reason ].
	aCheck isImpossible
		ifTrue: [ aState := #impossible.
			aMessage := aCheck reason.
			operation
				noteProblem: 'the undo ' , anAction label , ' was not run: ' , aCheck reason ].
	aCheck isNeeded
		ifTrue: [ (operation
				record: #undoStarted
				step: anUndoLine step
				data: (OrderedDictionary new
						at: 'of' put: anUndoLine sequence;
						at: 'label' put: anAction label;
						yourself)
				keepUnwritten: false) value
				ifNotNil: [ :aFailure | 
					operation isInert ifTrue: [ ^ self ].
					aState := #failed.
					aMessage := 'its start could not be journaled: ' , aFailure.
					operation
						noteProblem: 'the undo ' , anAction label , ' was not run: ' , aMessage ]
				ifNil: [ operation isInert ifTrue: [ ^ self ].
					aStep stepTrace start.
					[ aStep stepTrace during: [ anAction performIn: aStep ].
					aState := #done.
					aMessage := aStep message ]
						on: Error
						do: [ :anError | 
							aState := #failed.
							aMessage := anError messageText.
							operation
								noteProblem: 'the undo ' , anAction label , ' failed: ' , anError messageText.
							anError return: nil ].
					aStep stepTrace end ] ].
	operation
		append: #undoEnded
		step: anUndoLine step
		data: (OrderedDictionary new
				at: 'of' put: anUndoLine sequence;
				at: 'label' put: anAction label;
				at: 'state' put: aState;
				at: 'message' put: aMessage;
				yourself)
]

{ #category : 'running' }
GtLPendingUndo >> runOwnActions [
	"A method of its own, so that its return is not inside run's ensure: block."

	self ownActions
		reverseDo: [ :each | 
			operation isInert ifTrue: [ ^ self ].
			self run: each value of: each key ]
]

{ #category : 'initialization' }
GtLPendingUndo >> setOperation: anOperation [
	operation := anOperation.
	actionsBySequence := Dictionary new.
	isRunning := false
]

{ #category : 'running' }
GtLPendingUndo >> skipTheStopOf: aProcess [
	"aProcess is no longer my operation's: it ended by itself (its long command wrote its exit code), or its step handed it over. The undo that would stop it is journaled as skipped, so neither my operation's own undo nor an Undo of it read back after a cut offers to stop it."

	| anIdentity |
	anIdentity := aProcess asProcessIdentity.
	(operation events
		select: [ :each | 
			each name = #undoRecorded
				and: [ (self isUndone: each) not
						and: [ (actionsBySequence at: each sequence ifAbsent: [ nil ])
								ifNil: [ false ]
								ifNotNil: [ :anAction | 
									anAction stopsProcessTree
										and: [ anAction pid = anIdentity pid
												and: [ anAction startTime = anIdentity startTime ] ] ] ] ] ])
		do: [ :each | 
			operation
				append: #undoEnded
				step: each step
				data: (OrderedDictionary new
						at: 'of' put: each sequence;
						at: 'label' put: (each data at: 'label' ifAbsent: [ nil ]);
						at: 'state' put: #skipped;
						at: 'message'
							put: 'pid ' , anIdentity pid printString
									, ' is no longer owned: it ended by itself, or its step handed it over';
						yourself) ]
]
