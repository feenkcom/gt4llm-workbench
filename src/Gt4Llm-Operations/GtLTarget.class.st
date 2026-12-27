"
I am what operations act on and are admitted per: an installation, an image, a folder, anything a consumer runs operations on.

I give the runner what it judges a plan by: my id ({{gtMethod:GtLTarget>>#id}}); the resource keys an operation on me holds ({{gtMethod:GtLTarget>>#resources}}), canonical, so two spellings of one folder conflict; my journal ({{gtMethod:GtLTarget>>#journal}}) and the parent journal ({{gtMethod:GtLTarget>>#parentJournal:}}) for an operation that creates or deletes my folder; my facts ({{gtMethod:GtLTarget>>#facts}}); and my epoch ({{gtMethod:GtLTarget>>#epoch}}), the count of operations admitted or ended on me, by which a plan is stale.

Before the first plan or submit of a VM session, and again after the lease holder changed, I read my journals back ({{gtMethod:GtLTarget>>#ensureRestored}}): the operations they started enter the runner's ledger, so none runs twice, and one without an end is running here, running in another image that still holds the lease, or interrupted ({{gtMethod:GtLTarget>>#stateOfUnended:image:}}). {{gtMethod:GtLTarget>>#operations}} answers what ran on me. {{gtMethod:GtLTarget>>#retryPlanOf:kind:}} is the Retry repair: it plans a request with the planner of a kind and makes the plan repair the last operation of that kind on me, while my journals still hold it and the repair rule admits it ({{gtMethod:GtLTarget>>#plan:repairsTheLastOperationOfKind:}}).

A subclass makes operations of a class of its own ({{gtMethod:GtLTarget>>#newOperationFor:}}), may admit them through a gate of its own ({{gtMethod:GtLTarget>>#submit:confirmed:}}), and may look at the world again when an operation ends, before its end is told ({{gtMethod:GtLTarget>>#endHook:}}). A target that learns its id late takes it with {{gtMethod:GtLTarget>>#renameTo:}}; the journals keep the ids it had ({{gtMethod:GtLTarget>>#ids}}).
"
Class {
	#name : 'GtLTarget',
	#superclass : 'Object',
	#instVars : [
		'id',
		'environment',
		'journal',
		'factSource',
		'resources',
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
		'factsChanges',
		'formerIds'
	],
	#category : 'Gt4Llm-Operations-Running',
	#package : 'Gt4Llm-Operations',
	#tag : 'Running'
}

{ #category : 'instance creation' }
GtLTarget class >> id: aString environment: anEnvironment journal: aJournal factSource: aFactSource [
	^ self new
		setId: aString
		environment: anEnvironment
		journal: aJournal
		factSource: aFactSource
]

{ #category : 'private' }
GtLTarget >> basicRenameTo: aString [
	"Asked by my environment (renameTarget:to:), under the runner's mutex, while nothing holds me."

	formerIds := (formerIds ifNil: [ #() ]) , {id}.
	id := aString

]

{ #category : 'accessing' }
GtLTarget >> endHook: aBlock [
	"aBlock gets the operation that ended and a block to value once the world was looked at again."

	endHook := aBlock
]

{ #category : 'accessing' }
GtLTarget >> endHookTimeout [
	^ endHookTimeout ifNil: [ 5 seconds ]
]

{ #category : 'accessing' }
GtLTarget >> endHookTimeout: aDuration [
	endHookTimeout := aDuration
]

{ #category : 'restoring' }
GtLTarget >> ensureRestored [
	"Once per VM session and again after the noted lease holder changed (forgetRestore), before the first plan or submit: my journals put the operations they started in the runner's ledger, and my epoch is the highest of the count of the operations admitted and ended in them and the epoch their lines carry. Answers nil, or why my journals cannot be read: then nothing counts as restored, plans and submits are refused with that text, and the next use tries again."

	"Invariant (one lock order): no lock is held while my journals are read, and the merge into the runner takes only the runner's mutex. Only a read of my current generation merges, and it marks me restored in the same critical section: a read made before a forget is discarded and read again."

	3
		timesRepeat: [ self isRestored ifTrue: [ ^ nil ].
			([ environment runner restore: self generation: generation ]
				on: Error
				do: [ :anError | ^ 'the journal of ' , id , ' cannot be read: ' , anError messageText ]) ifTrue: [ ^ nil ] ].
	^ self isRestored
		ifTrue: [ nil ]
		ifFalse: [ 'the journals of ' , id , ' changed while they were read: show the plan again' ]
]

{ #category : 'accessing' }
GtLTarget >> environment [
	^ environment
]

{ #category : 'accessing' }
GtLTarget >> epoch [
	"Read from my journals at the first use in this VM session, so a plan made in another VM session is judged by what ran since (rule 6 across restarts)."

	self ensureRestored.
	^ epoch
]

{ #category : 'accessing' }
GtLTarget >> epochNote [
	^ epochNote
]

{ #category : 'accessing' }
GtLTarget >> facts [
	^ factSource facts
		target: self;
		yourself
]

{ #category : 'facts' }
GtLTarget >> factsChangedSince: aGeneration [
	"The facts that changed after aGeneration, by name, as a refusal says them."

	| theKeys |
	theKeys := ((factsChanges select: [ :each | each key > aGeneration ]) collect: [ :each | each value ]) asOrderedCollection.
	(theKeys isEmpty or: [ theKeys includes: nil ]) ifTrue: [ ^ 'the facts of ' , id ].
	^ (', ' join: theKeys asSet asSortedCollection asArray) , ' of ' , id
]

{ #category : 'facts' }
GtLTarget >> factsGeneration [
	"Raised whenever a cached fact of mine changes (the monitor's probe): a plan judged outside the runner's mutex is admitted only if it is still the generation it was judged at (the basis rule)."

	^ factsGeneration
]

{ #category : 'restoring' }
GtLTarget >> forgetRestore [
	"Told when the noted lease holder changed: what my journals say may have changed meanwhile (another image wrote them), so the next use restores again."

	generation := generation + 1
]

{ #category : 'restoring' }
GtLTarget >> generation [
	^ generation
]

{ #category : 'accessing' }
GtLTarget >> id [
	^ id
]

{ #category : 'accessing' }
GtLTarget >> ids [
	"My id, after the ids I had before (renameTo:): the journals key what ran on me by the id I had then."

	^ (formerIds ifNil: [ #() ]) , {id}

]

{ #category : 'initialization' }
GtLTarget >> initializeId: aString environment: anEnvironment journal: aJournal factSource: aFactSource [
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

{ #category : 'restoring' }
GtLTarget >> isRestored [
	^ restoredGeneration = generation
]

{ #category : 'accessing' }
GtLTarget >> journal [
	^ journal
]

{ #category : 'accessing' }
GtLTarget >> journalFor: aPlan [
	^ (aPlan notNil and: [ aPlan journalsInParent ])
		ifTrue: [ parentJournal ifNil: [ self journal ] ]
		ifFalse: [ self journal ]
]

{ #category : 'accessing' }
GtLTarget >> journals [
	^ parentJournal ifNil: [ {self journal} ] ifNotNil: [ {parentJournal. self journal} ]
]

{ #category : 'accessing' }
GtLTarget >> knownEpoch [
	"For the runner's mutex: never reads a journal. It only grows: admissions, ends and restores change it under the runner's mutex, and a restore keeps the larger value."

	^ epoch
]

{ #category : 'accessing' }
GtLTarget >> knownId [
	"The id a reader finds my operations under: my id. A target that learns its id while an operation holds it answers that one (a work session's)."

	^ id
]

{ #category : 'repairs' }
GtLTarget >> lastOperationOfKind: aKindKey [
	"The last operation of that kind that is not a repair, while my journals still hold it."
	^ self operations reverse
		detect: [ :each | each plan kindKey = aKindKey and: [ each isRepair not and: [ each isRefused not ] ] ]
		ifNone: [ nil ]
]

{ #category : 'accessing' }
GtLTarget >> lastOutcome [
	^ lastOutcome
]

{ #category : 'repairs' }
GtLTarget >> leavesNothingToRepair: anOperation [
	"A plain operation may take the place of a repair of anOperation: it ended done, or a repair of it did."

	^ anOperation state = #done or: [ anOperation repairedBy notNil ]
]

{ #category : 'repairing' }
GtLTarget >> nameOfHeldProcessStoppedBy: anAction [
	"What I call the process that anAction, a pending undo that stops a process tree, stops when I hold that process as my own, or nil. A process I hold is handed over: the operation whose undo stops it no longer owns it (GtLOperation>>#ownedLiveProcessesOn:), and an Undo that stops it loses what it holds (GtLUndoPlanner>>#describe:stoppingAHeldProcess:from:). A target of the core holds none."

	^ nil
]

{ #category : 'operations' }
GtLTarget >> newOperationFor: aPlan [
	"The operation that runs aPlan on me, as the runner makes it for a plan submitted to it (GtLOperationRunner>>#submit:confirmed:requester:cause:parent:). A target whose operations are of a class of their own makes those."

	^ GtLOperation
		plan: aPlan
		target: self
		environment: environment
]

{ #category : 'running' }
GtLTarget >> nextEpoch [
	"Journaled in started and ended lines, so a restore finds the epoch; a rotation that drops the lines with the highest epoch of a target keeps it in an epochsCarried line (GtLJournal>>#rotateHolding:as:, from GtLJournal>>#epochsIn:and:)."

	^ epoch + 1
]

{ #category : 'running' }
GtLTarget >> noteAdmitted: anOperation [
	"A read-only operation counts in no epoch."

	anOperation isReadOnly ifTrue: [ ^ self ].
	epoch := epoch + 1.
	epochNote := anOperation label
]

{ #category : 'running' }
GtLTarget >> noteEnded: anOperation [
	"In the runner's mutex: the end counts in my epoch, unless the operation is read-only."

	anOperation isReadOnly ifTrue: [ ^ self ].

	epoch := epoch + 1.
	epochNote := anOperation label
]

{ #category : 'facts' }
GtLTarget >> noteFactsChanged [
	self noteFactsChanged: nil
]

{ #category : 'facts' }
GtLTarget >> noteFactsChanged: aFactKey [
	"A cached fact of mine changed (the monitor's probe): the generation rises, and the fact is kept with it, so a refusal names what changed. Copy on write: the runner reads it in its mutex without a lock of mine; the last 20 changes are kept."

	factsGeneration := factsGeneration + 1.
	factsChanges := ((factsChanges copyWith: factsGeneration -> aFactKey) last: (factsChanges size + 1 min: 20)) asArray
]

{ #category : 'running' }
GtLTarget >> noteOutcomeOf: anOperation [
	"After the runner's mutex (a subclass persists lastOutcome); never for an operation that lost the lease."

	lastOutcome := anOperation summary
]

{ #category : 'restoring' }
GtLTarget >> noteRestored: theOperations epoch: anInteger generation: aGeneration [
	"In the runner's mutex. The stale text names the last operation of the journals, as it names the last one of this VM session."

	restoredOperations := theOperations.
	anInteger > epoch
		ifTrue: [ epoch := anInteger.
			theOperations ifNotEmpty: [ epochNote := theOperations last label ] ].
	restoredGeneration := aGeneration
]

{ #category : 'running' }
GtLTarget >> operationEnded: anOperation thenDo: aBlock [
	"The end hook looks at the world again (the monitor's next probe) and then tells. Protected: a hook that fails, that blocks, or that does not tell within endHookTimeout, tells anyway, and the operation notes that its target's status may be stale. The timeout starts before the hook runs, so a hook that blocks its caller is cut too; the tell ends the timeout at once."

	| aTellOnce isTold aMutex aTold |
	endHook ifNil: [ ^ aBlock value ].
	isTold := false.
	aMutex := Mutex new.
	aTold := Semaphore new.
	aTellOnce := [ (aMutex
			critical: [ isTold ifTrue: [ false ] ifFalse: [ isTold := true ] ])
			ifTrue: [ aTold signal.
				aBlock value ] ].
	[ [ ((aTold waitTimeoutMilliseconds: self endHookTimeout asMilliSeconds)
		and: [ isTold not ])
		ifTrue: [ anOperation
				noteProblem: 'the target did not look again within ' , self endHookTimeout printString
						, ': its status may be stale'.
			aTellOnce value ] ] on: Error do: [ :anError | anError return: nil ] ]
		forkAt: Processor activePriority
		named: 'End hook timeout of ' , anOperation id.
	[ endHook value: anOperation value: aTellOnce ]
		on: Error
		do: [ :anError | 
			anOperation
				noteProblem: 'the end hook failed: ' , anError messageText , ': its status may be stale'.
			anError return: aTellOnce value ]
]

{ #category : 'accessing' }
GtLTarget >> operations [
	"What ran on me, from both my journals (Create and Delete are in the parent journal). An operation that this image runs is the live one, never its read-back copy."

	^ self operationsFrom: (self journals collect: [ :each | each read ])
]

{ #category : 'operations' }
GtLTarget >> operationsFrom: theReadings [
	"What ran on me, from one reading of each of my journals."

	^ theReadings
		inject: OrderedCollection new
		into: [ :theOperations :aReading | 
			theOperations
				addAll: ((aReading operations
						select: [ :each | each plan notNil and: [ each journaledTargetIds anySatisfy: [ :anId | self ids includes: anId ] ] ])
						collect: [ :each | 
							(environment runner liveOperationAt: each id)
								ifNil: [ each
										readBackTarget: self;
										yourself ] ]).
			theOperations ]
]

{ #category : 'accessing' }
GtLTarget >> parentJournal [
	^ parentJournal
]

{ #category : 'accessing' }
GtLTarget >> parentJournal: aJournal [
	"The journal of what holds me (the root's journal for a work session): Create journals there until my folder exists, and Delete because it removes my folder."

	parentJournal := aJournal.
	aJournal liveness: [ :anOperationId :anImageRecord | self stateOfUnended: anOperationId image: anImageRecord ]
]

{ #category : 'repairs' }
GtLTarget >> plan: aPlan repairsTheLastOperationOfKind: aKindKey [
	"aPlan repairs the last operation of that kind (a Retry, the Create) when my journals still hold it and the repair rule admits a repair of it, and journals where it journaled. It stays a plain operation, judged by its gate, only when there is nothing left to repair: my journals no longer hold that operation, it ended done or it was repaired. Otherwise aPlan is refused with the rule's reason, such as an operation that still runs, here or in another image. Answers aPlan."

	(self lastOperationOfKind: aKindKey)
		ifNotNil: [ :anOperation | 
			(environment runner repairRefusalOf: anOperation id on: self)
				ifNil: [ aPlan repairs: anOperation id.
					aPlan journalsInParent: anOperation plan journalsInParent ]
				ifNotNil: [ :aRefusal | (self leavesNothingToRepair: anOperation) ifFalse: [ aPlan refusal: aRefusal ] ] ].
	^ aPlan
]

{ #category : 'printing' }
GtLTarget >> printOn: aStream [
	aStream nextPutAll: 'Target '; nextPutAll: id
]

{ #category : 'repairing' }
GtLTarget >> refusalToUndo: anOperation [
	"Why an Undo of anOperation must not run on me, beyond the repair rule (GtLOperationRunner>>#repairRefusalOf:on:), or nil: what my kinds of operations know, such as a later operation that replaced what anOperation's undo would restore."

	^ nil
]

{ #category : 'renaming' }
GtLTarget >> renameTo: aString [
	"I take the id aString unless an operation holds me (GtLOperationRunner>>#renameTarget:to:). Answers whether I did."

	aString = id ifTrue: [ ^ true ].
	^ environment runner renameTarget: self to: aString

]

{ #category : 'accessing' }
GtLTarget >> resources [
	^ resources ifNil: [ {id} ]
]

{ #category : 'accessing' }
GtLTarget >> resources: aCollection [
	resources := aCollection
]

{ #category : 'repairs' }
GtLTarget >> retryPlanOf: aRequest kind: aKindKey [
	"Retry plans aRequest with the planner of the kind it retries (plan:repairsTheLastOperationOfKind:)."

	^ self
		plan: ((environment plannerAt: aKindKey) planFor: aRequest on: self)
		repairsTheLastOperationOfKind: aKindKey
]

{ #category : 'restoring' }
GtLTarget >> runningElsewhere [
	"An operation read back without an end whose image still holds the lease, or whose image cannot be told yet: it holds me as if it ran here."

	^ (restoredOperations ifNil: [ #() ]) detect: [ :each | #(#runningElsewhere #livenessUnknown) includes: each state ] ifNone: [ nil ]
]

{ #category : 'initialization' }
GtLTarget >> setId: aString environment: anEnvironment journal: aJournal factSource: aFactSource [
	self
		initializeId: aString
		environment: anEnvironment
		journal: aJournal
		factSource: aFactSource.
	anEnvironment addTarget: self

]

{ #category : 'restoring' }
GtLTarget >> stateOfUnended: anOperationId image: anImageRecord [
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
GtLTarget >> submit: anOperation confirmed: aDigest [
	"Admits anOperation, made by newOperationFor:, or refuses it: through the runner, or through the admission of a target that has one of its own (a work session's queue), so that every operation on me passes the same gate."

	^ environment runner submitOperation: anOperation confirmed: aDigest
]
