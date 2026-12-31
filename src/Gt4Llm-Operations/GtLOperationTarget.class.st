"
I am what operations act on and are admitted per: an installation, an image, a folder, anything a client runs operations on.

I give the runner what it judges a plan by: my id ({{gtMethod:GtLOperationTarget>>#id}}); my journal ({{gtMethod:GtLOperationTarget>>#journal}}) and the parent journal ({{gtMethod:GtLOperationTarget>>#parentJournal:}}) for an operation that creates or deletes my folder; my facts ({{gtMethod:GtLOperationTarget>>#facts}}); and my epoch ({{gtMethod:GtLOperationTarget>>#epoch}}), the count of operations admitted or ended on me, by which a plan is stale.

Before the first plan or submit of a VM session, and again after the lease holder changed, I read my journals back ({{gtMethod:GtLOperationTarget>>#ensureRestored}}): the operations they started enter the runner's ledger, so none runs twice, and one without an end is running here, running in another image that still holds the lease, or interrupted ({{gtMethod:GtLOperationTarget>>#stateOfUnended:image:}}). {{gtMethod:GtLOperationTarget>>#operations}} answers what ran on me. {{gtMethod:GtLOperationTarget>>#plan:repairsTheLastOperationOfKind:}} makes a plan the Retry repair of the last operation of a kind on me, while my journals still hold it and the repair rule admits it.

A subclass makes operations of a class of its own ({{gtMethod:GtLOperationTarget>>#newOperationFor:}}), may pass them on through a submit of its own ({{gtMethod:GtLOperationTarget>>#submit:confirmed:}}), and may look at the world again when an operation ends, before its end is settled ({{gtMethod:GtLOperationTarget>>#endHook:}}). My id never changes: the journals find what ran on me by the target id of each plan ({{gtMethod:GtLOperationTarget>>#operationsFrom:}}).
"
Class {
	#name : 'GtLOperationTarget',
	#superclass : 'Object',
	#instVars : [
		'id',
		'environment',
		'journal',
		'factSource',
		'epoch',
		'epochNote',
		'lastOutcome',
		'endHook',
		'parentJournal',
		'restoredGeneration',
		'generation',
		'endHookTimeout',
		'restoredOperations',
		'factsGeneration',
		'factsChanges'
	],
	#category : 'Gt4Llm-Operations-Running',
	#package : 'Gt4Llm-Operations',
	#tag : 'Running'
}

{ #category : 'instance creation' }
GtLOperationTarget class >> id: aString environment: anEnvironment journal: aJournal factSource: aFactSource [
	^ self new
		setId: aString
		environment: anEnvironment
		journal: aJournal
		factSource: aFactSource
]

{ #category : 'epoch' }
GtLOperationTarget >> countInEpoch: anOperation [
	"In the runner's mutex, at the admission and at the end of anOperation: each counts in my epoch, unless the operation is read-only."

	anOperation isReadOnly ifTrue: [ ^ self ].
	epoch := epoch + 1.
	epochNote := anOperation label
]

{ #category : 'accessing' }
GtLOperationTarget >> endHook: aBlock [
	"aBlock gets the operation that ended and a block to value once the world was looked at again."

	endHook := aBlock
]

{ #category : 'accessing' }
GtLOperationTarget >> endHookTimeout [
	^ endHookTimeout ifNil: [ 5 seconds ]
]

{ #category : 'examples' }
GtLOperationTarget >> endHookTimeout: aDuration [
	endHookTimeout := aDuration
]

{ #category : 'restoring' }
GtLOperationTarget >> ensureRestored [
	"Before my first plan or submit in a VM session, and again after the noted lease holder changed (forgetRestore): my journals are read back into the runner (GtLOperationRunner>>#restore:generation:). Answers nil, or why they cannot be read; then plans and submits are refused with that text, and the next use tries again."

	"Invariant (one lock order): no lock is held while my journals are read, and the merge into the runner takes only the runner's mutex. Only a read of my current generation merges, and it marks me restored in the same critical section: a read made before a forget is discarded and read again."

	3
		timesRepeat: [ self isRestored ifTrue: [ ^ nil ].
			([ environment runner restore: self generation: generation ]
				on: Error
				do: [ :anError | ^ 'the journal of ' , id , ' cannot be read: ' , anError messageText ])
				ifTrue: [ ^ nil ] ].
	^ self isRestored
		ifTrue: [ nil ]
		ifFalse: [ 'the journals of ' , id , ' changed while they were read: show the plan again' ]
]

{ #category : 'accessing' }
GtLOperationTarget >> environment [
	^ environment
]

{ #category : 'accessing' }
GtLOperationTarget >> epoch [
	"Read from my journals at the first use in this VM session, so a plan made in another VM session is judged by what ran since (rule 6 across restarts)."

	self ensureRestored.
	^ epoch
]

{ #category : 'accessing' }
GtLOperationTarget >> epochNote [
	^ epochNote
]

{ #category : 'operations' }
GtLOperationTarget >> everyOperationFrom: theReadings [
	"The operations of theReadings, one reading of each of my journals, whose plan names my id, of every life of my id; one this image runs is the live one, never its read-back copy"

	^ theReadings
		inject: OrderedCollection new
		into: [ :theOperations :aReading | 
			theOperations
				addAll: ((aReading operations
						select: [ :each | each plan notNil and: [ each plan targetId = id ] ])
						collect: [ :each | 
							(environment runner liveOperationAt: each id)
								ifNil: [ each
										readBackTarget: self;
										yourself ] ]).
			theOperations ]
]

{ #category : 'accessing' }
GtLOperationTarget >> facts [
	^ factSource facts
		target: self;
		yourself
]

{ #category : 'facts' }
GtLOperationTarget >> factsChangedSince: aGeneration [
	"The facts that changed after aGeneration, by name, as a refusal says them."

	| theKeys |
	theKeys := ((factsChanges select: [ :each | each key > aGeneration ]) collect: [ :each | each value ]) asOrderedCollection.
	(theKeys isEmpty or: [ theKeys includes: nil ]) ifTrue: [ ^ 'the facts of ' , id ].
	^ (', ' join: theKeys asSet asSortedCollection asArray) , ' of ' , id
]

{ #category : 'facts' }
GtLOperationTarget >> factsGeneration [
	"Raised whenever a cached fact of mine changes (the monitor's probe): a plan judged outside the runner's mutex is admitted only if it is still the generation it was judged at (the basis rule)."

	^ factsGeneration
]

{ #category : 'restoring' }
GtLOperationTarget >> forgetRestore [
	"Told when the noted lease holder changed: what my journals say may have changed meanwhile (another image wrote them), so the next use restores again."

	generation := generation + 1
]

{ #category : 'restoring' }
GtLOperationTarget >> generation [
	^ generation
]

{ #category : 'views' }
GtLOperationTarget >> gtTargetFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Target';
		priority: 5;
		question: 'What identifies this target, how far is its epoch, which journals does it read, how did its last operation end, and does an operation read back still run elsewhere?';
		items: [ {'Id' -> id.
				'Epoch' -> epoch.
				'Epoch note' -> epochNote.
				'Journals' -> self journals.
				'Last outcome' -> lastOutcome.
				'Read back' -> self isRestored.
				'Running elsewhere' -> self runningElsewhere} ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 140;
		column: 'Value' text: [ :each | GtLViewText of: each value ];
		send: [ :each | each value ]
]

{ #category : 'accessing' }
GtLOperationTarget >> id [
	^ id
]

{ #category : 'initialization' }
GtLOperationTarget >> initializeId: aString environment: anEnvironment journal: aJournal factSource: aFactSource [
	"Without registering me in anEnvironment (setId:environment:journal:factSource: does)."

	id := aString.
	environment := anEnvironment.
	journal := aJournal.
	factSource := aFactSource.
	epoch := 0.
	generation := 1.
	restoredGeneration := 0.
	factsGeneration := 0.
	factsChanges := #().
	aJournal liveness: [ :anOperationId :anImageRecord | self stateOfUnended: anOperationId image: anImageRecord ]

]

{ #category : 'operations' }
GtLOperationTarget >> isOfItsLife: anOperation [
	"Whether anOperation, which names my id, ran in my own life (ownLifeOf:)."

	^ true
]

{ #category : 'registering' }
GtLOperationTarget >> isRegistered [
	"Whether my environment holds me, so I am restored after a restart or a new lease holder."

	^ (environment targetAt: id) == self
]

{ #category : 'restoring' }
GtLOperationTarget >> isRestored [
	^ restoredGeneration = generation
]

{ #category : 'accessing' }
GtLOperationTarget >> journal [
	^ journal
]

{ #category : 'accessing' }
GtLOperationTarget >> journalFor: aPlan [
	^ (aPlan notNil and: [ aPlan journalsInParent ])
		ifTrue: [ parentJournal ifNil: [ self journal ] ]
		ifFalse: [ self journal ]
]

{ #category : 'accessing' }
GtLOperationTarget >> journals [
	^ parentJournal ifNil: [ {self journal} ] ifNotNil: [ {parentJournal. self journal} ]
]

{ #category : 'accessing' }
GtLOperationTarget >> knownEpoch [
	"For the runner's mutex: never reads a journal. It only grows: admissions, ends and restores change it under the runner's mutex, and a restore keeps the larger value."

	^ epoch
]

{ #category : 'repairs' }
GtLOperationTarget >> lastOperationOfKind: aKindKey [
	"The last operation of that kind that is not a repair, while my journals still hold it."
	^ self operations reverse
		detect: [ :each | each plan kindKey = aKindKey and: [ each isRepair not and: [ each isRefused not ] ] ]
		ifNone: [ nil ]
]

{ #category : 'accessing' }
GtLOperationTarget >> lastOutcome [
	^ lastOutcome
]

{ #category : 'repairs' }
GtLOperationTarget >> leavesNothingToRepair: anOperation [
	"A plain operation may take the place of a repair of anOperation: it ended done, or a repair of it did."

	^ anOperation state = #done or: [ anOperation repairedBy notNil ]
]

{ #category : 'repairing' }
GtLOperationTarget >> nameOfHeldProcessStoppedBy: anAction [
	"What I call the process that anAction, a pending undo that stops a process tree, stops when I hold that process as my own, or nil. A held process is no longer owned by the operation (GtLPendingUndo>>#liveProcessesOn:); a target of the core holds none."

	^ nil
]

{ #category : 'operations' }
GtLOperationTarget >> newOperationFor: aPlan [
	"The operation that runs aPlan on me; a target whose operations are of a class of their own makes those."

	^ GtLOperation
		plan: aPlan
		target: self
		environment: environment
]

{ #category : 'running' }
GtLOperationTarget >> nextEpoch [
	"Journaled in started and ended lines, so a restore finds the epoch."

	^ epoch + 1
]

{ #category : 'running' }
GtLOperationTarget >> noteOutcomeOf: anOperation [
	"After the runner's mutex (a subclass persists lastOutcome); never for an operation that lost the lease."

	lastOutcome := anOperation summary
]

{ #category : 'restoring' }
GtLOperationTarget >> noteRestored: theOperations epoch: anInteger generation: aGeneration [
	"In the runner's mutex. The stale text names the last operation of the journals, as it names the last one of this VM session."

	restoredOperations := theOperations.
	anInteger > epoch
		ifTrue: [ epoch := anInteger.
			theOperations ifNotEmpty: [ epochNote := theOperations last label ] ].
	restoredGeneration := aGeneration
]

{ #category : 'running' }
GtLOperationTarget >> operationEnded: anOperation thenDo: aBlock [
	"The end hook looks at the world again (the monitor's next probe) and then lets the end be settled (aBlock). Protected: a hook that fails, that blocks, or that does not settle the end within endHookTimeout, settles it anyway, and the operation notes that its target's status may be stale. The timeout starts before the hook runs, so a hook that blocks its caller is cut too; the settle ends the timeout at once."

	| aSettleOnce isSettled aMutex aSettled |
	endHook ifNil: [ ^ aBlock value ].
	isSettled := false.
	aMutex := Mutex new.
	aSettled := Semaphore new.
	aSettleOnce := [ (aMutex
			critical: [ isSettled ifTrue: [ false ] ifFalse: [ isSettled := true ] ])
			ifTrue: [ aSettled signal.
				aBlock value ] ].
	[ [ ((aSettled waitTimeoutMilliseconds: self endHookTimeout asMilliSeconds)
		and: [ isSettled not ])
		ifTrue: [ anOperation
				noteProblem: 'the target did not look again within ' , self endHookTimeout printString
						, ': its status may be stale'.
			aSettleOnce value ] ] on: Error do: [ :anError | anError return: nil ] ]
		forkAt: Processor activePriority
		named: 'End hook timeout of ' , anOperation id.
	[ endHook value: anOperation value: aSettleOnce ]
		on: Error
		do: [ :anError | 
			anOperation
				noteProblem: 'the end hook failed: ' , anError messageText , ': its status may be stale'.
			anError return: aSettleOnce value ]
]

{ #category : 'accessing' }
GtLOperationTarget >> operations [
	"What ran on me, from both my journals (Create and Delete are in the parent journal). An operation that this image runs is the live one, never its read-back copy."

	^ self operationsFrom: (self journals collect: [ :each | each read ])
]

{ #category : 'operations' }
GtLOperationTarget >> operationsFrom: theReadings [
	"What ran on me, from one reading of each of my journals: the operations of my own life (ownLifeOf:) whose plan names my id."

	^ self ownLifeOf: (self everyOperationFrom: theReadings)
]

{ #category : 'operations' }
GtLOperationTarget >> operationsOfEveryLife [
	"What ran on my id, also on an earlier target of my id, which operations leaves out (ownLifeOf:): a repair of one of those is refused as of an earlier life, also after a restart, when the runner no longer has it"

	^ self everyOperationFrom: (self journals collect: [ :each | each read ])
]

{ #category : 'operations' }
GtLOperationTarget >> ownLifeOf: theOperations [
	"The operations of my own life among theOperations, which name my id: all of them, unless my id can be given to a new target after my end (GtLWorkSessionOperationTarget>>#ownLifeOf:)."

	^ theOperations
]

{ #category : 'accessing' }
GtLOperationTarget >> parentJournal [
	^ parentJournal
]

{ #category : 'accessing' }
GtLOperationTarget >> parentJournal: aJournal [
	"The journal of what holds me (the root's journal for a work session): Create journals there until my folder exists, and Delete because it removes my folder."

	parentJournal := aJournal.
	aJournal liveness: [ :anOperationId :anImageRecord | self stateOfUnended: anOperationId image: anImageRecord ]
]

{ #category : 'repairs' }
GtLOperationTarget >> plan: aPlan repairsTheLastOperationOfKind: aKindKey [
	"aPlan repairs the last operation of that kind (a Retry, the Create) while my journals hold it and the repair rule admits it; it stays a plain operation only when nothing is left to repair, else it is refused with the rule's reason. Answers aPlan."

	(self lastOperationOfKind: aKindKey)
		ifNotNil: [ :anOperation | 
			(environment runner repairRefusalOf: anOperation id on: self)
				ifNil: [ aPlan repairs: anOperation id.
					aPlan journalsInParent: anOperation plan journalsInParent ]
				ifNotNil: [ :aRefusal | (self leavesNothingToRepair: anOperation) ifFalse: [ aPlan refusal: aRefusal ] ] ].
	^ aPlan
]

{ #category : 'printing' }
GtLOperationTarget >> printOn: aStream [
	aStream nextPutAll: 'Target '; nextPutAll: id
]

{ #category : 'facts' }
GtLOperationTarget >> recordChangeOfFact: aFactKey [
	"A cached fact of mine changed (the monitor's probe): the generation rises, and the fact is kept with it, so a refusal names what changed. Copy on write: the runner reads it in its mutex without a lock of mine; the last 20 changes are kept."

	factsGeneration := factsGeneration + 1.
	factsChanges := ((factsChanges copyWith: factsGeneration -> aFactKey)
			last: (factsChanges size + 1 min: 20)) asArray
]

{ #category : 'repairing' }
GtLOperationTarget >> refusalToUndo: anOperation [
	"Why an Undo of anOperation must not run on me beyond the repair rule, or nil."

	^ nil
]

{ #category : 'restoring' }
GtLOperationTarget >> runningElsewhere [
	"An operation read back without an end whose image still holds the lease, or whose image cannot be told yet: it holds me as if it ran here."

	^ (restoredOperations ifNil: [ #() ]) detect: [ :each | #(#runningElsewhere #livenessUnknown) includes: each state ] ifNone: [ nil ]
]

{ #category : 'initialization' }
GtLOperationTarget >> setId: aString environment: anEnvironment journal: aJournal factSource: aFactSource [
	self
		initializeId: aString
		environment: anEnvironment
		journal: aJournal
		factSource: aFactSource.
	anEnvironment addTarget: self

]

{ #category : 'restoring' }
GtLOperationTarget >> stateOfUnended: anOperationId image: anImageRecord [
	"The state of an operation my journals hold without an end. Started in this VM session: #running while the runner runs it, else #interrupted. Started in another image: #runningElsewhere while that VM session holds the lease and the lease is not stale, as the monitor last read it (a cached fact: no call to the operating system, so the runner's mutex and views never block on it), #livenessUnknown when the lease is not known yet (the runner then refuses, never guesses), else #interrupted."

	| aVmSession |
	anImageRecord isDictionary ifFalse: [ ^ #interrupted ].
	aVmSession := anImageRecord at: 'vmSession' ifAbsent: [ nil ].
	aVmSession = environment ids vmSession
		ifTrue: [ ^ (environment runner liveOperationAt: anOperationId)
				ifNil: [ #interrupted ]
				ifNotNil: [ :anOperation | anOperation isEnded ifTrue: [ #interrupted ] ifFalse: [ #running ] ] ].
	environment lease isKnown ifFalse: [ ^ #livenessUnknown ].
	^ (environment lease isHeldBy: aVmSession)
		ifTrue: [ #runningElsewhere ]
		ifFalse: [ #interrupted ]
]

{ #category : 'operations' }
GtLOperationTarget >> submit: anOperation confirmed: aDigest [
	"Admits or refuses anOperation, made by newOperationFor:, through the runner or through the admission of a target that has its own (a work session's submissions)."

	^ environment runner submitOperation: anOperation confirmed: aDigest
]
