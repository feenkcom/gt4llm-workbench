"
I am the one runner of an image: I admit plans as operations and schedule them.

{{gtMethod:GtLOperationRunner>>#submit:}} (or {{gtMethod:GtLOperationRunner>>#submit:confirmed:requester:cause:parent:}}, with the confirmed digest) asks the plan's target for its operation ({{gtMethod:GtLTarget>>#newOperationFor:}}) and judges it in two parts:
- outside my mutex, where slow facts may be read ({{gtMethod:GtLOperationRunner>>#refusalOf:from:confirmed:}}): the plan's own refusal, the gate of its planner, the repair rule for a repair, a fact of the basis that changed, and the confirmation;
- inside my mutex, cheap and atomic ({{gtMethod:GtLOperationRunner>>#lockedRefusalOf:on:factsGeneration:}}): a plan admitted already (a plan runs at most once, also after a restart, since its target read its journals back first), the lease, an operation of the target that runs in another image, the busy resources, the epoch rule, a fact that changed while the plan was judged, and the capacity; then the started line is journaled.

Every refusal has a reason, and a refusal does not stick: only admitted operations enter my ledger, so the same plan can be submitted again once its reason is gone. An admitted operation runs through its environment's schedule ({{gtMethod:GtLOperationEnvironment>>#schedule:}}).

Rules a maintainer keeps:
- one lock order, my mutex then a journal's, never the reverse; nothing under my mutex waits for another process, and my readers ({{gtMethod:GtLOperationRunner>>#holderOf:}}, {{gtMethod:GtLOperationRunner>>#operationAt:}}) take no lock, since my ledger, holders and repairs index are replaced, never changed in place;
- once bytes of a started line may have reached the file, the operation is never rolled back: it runs, or it ends abandoned;
- one repair rule for every repair: {{gtMethod:GtLOperationRunner>>#repairRefusalOf:on:}};
- when this image loses the lease, every operation that runs here stops without undo ({{gtMethod:GtLOperationRunner>>#stopInFlightBecause:}}); the new holder owns their undo.

Steps that claim the same resource key run one at a time with {{gtMethod:GtLOperationRunner>>#critical:during:}}.
"
Class {
	#name : 'GtLOperationRunner',
	#superclass : 'Object',
	#instVars : [
		'environment',
		'mutex',
		'ledger',
		'holders',
		'repairs',
		'resourceMutexes'
	],
	#category : 'Gt4Llm-Operations-Running',
	#package : 'Gt4Llm-Operations',
	#tag : 'Running'
}

{ #category : 'instance creation' }
GtLOperationRunner class >> environment: anEnvironment [
	^ self new setEnvironment: anEnvironment
]

{ #category : 'private' }
GtLOperationRunner >> admit: anOperation [
	"In my mutex. Answers #admitted, #refused (nothing stays held), or #ended (its started line failed after bytes may have reached the file: it is never rolled back, and the submitter ends it after my mutex). A terminated submitter is handled by submit's one curtail guard (curtailedSubmitOf:)."

	self atLedger: anOperation id put: anOperation.
	self index: anOperation.
	anOperation isReadOnly
		ifFalse: [ anOperation target resources
				do: [ :each | self atHolders: each put: anOperation ] ].
	(self capacityOf: anOperation plan)
		ifNotNil: [ :aCapacity | aCapacity reserve: anOperation ].
	[ anOperation writeStarted ]
		on: Error
		do: [ :anError | 
			((anError isKindOf: GtLJournalUnavailable) and: [ anError hasWritten ])
				ifTrue: [ anOperation
						noteProblem: 'its started line may be torn: ' , anError messageText.
					anOperation target noteAdmitted: anOperation.
					^ #ended ].
			anOperation forgetStartedEvent.
			self rollBack: anOperation.
			anOperation refuse: 'the journal cannot be written: ' , anError messageText.
			((anError isKindOf: GtLJournalUnavailable) and: [ anError isLeaseRefusal ])
				ifTrue: [ anOperation leaseRefusal: anError messageText ].
			^ #refused ].
	anOperation target noteAdmitted: anOperation.
	^ #admitted
]

{ #category : 'private' }
GtLOperationRunner >> atHolders: aKey put: anOperation [
	holders := holders copy
			at: aKey put: anOperation;
			yourself
]

{ #category : 'private' }
GtLOperationRunner >> atLedger: anId put: anOperation [
	"In my mutex: copy on write, so readers need no lock."

	ledger := ledger copy
			at: anId put: anOperation;
			yourself
]

{ #category : 'private' }
GtLOperationRunner >> capacityOf: aPlan [
	^ aPlan counts ifNotNil: [ :aName | environment capacityAt: aName ]
]

{ #category : 'running' }
GtLOperationRunner >> critical: aResourceKey during: aBlock [
	"One block at a time per resource key, such as the canonical key of an installation folder: two steps that claim the same key (two image starts on one installation) never interleave, while steps on other keys run. The key's mutex is taken outside mine, so the block may read or submit through me. A key's mutex is kept only while a block claims it or waits for it, so my mutexes are as many as the claims at the time."

	| anEntry aResult |
	anEntry := mutex
			critical: [ | anAssociation |
				anAssociation := self resourceMutexes
						at: aResourceKey
						ifAbsentPut: [ Mutex new -> 0 ].
				anAssociation value: anAssociation value + 1.
				anAssociation ].
	[ aResult := anEntry key critical: aBlock ]
		ensure: [ mutex
				critical: [ anEntry value: anEntry value - 1.
					anEntry value = 0
						ifTrue: [ self resourceMutexes removeKey: aResourceKey ifAbsent: [ nil ] ] ] ].
	^ aResult
]

{ #category : 'private' }
GtLOperationRunner >> curtailedSubmitOf: anOperation [
	"The submitting process was terminated somewhere between the admission and the schedule. Invariant: once the journal set the begun mark (right before the bytes of the started line), an operation is never rolled back (the journal may hold the line, and a plan runs at most once): it runs, or it ends here (finish, abandoned, its end numbered after its started event). Before that, nothing of it is kept."

	anOperation hasBegunStartedLine
		ifTrue: [ (anOperation isEnded or: [ anOperation process notNil ]) ifFalse: [ anOperation finish ] ]
		ifFalse: [ mutex critical: [ self rollBack: anOperation ] ]
]

{ #category : 'restoring' }
GtLOperationRunner >> forgetEndedOperations [
	"At an image start (GtLOperationEnvironment>>#startNewVmSession:): the operations that ended leave my ledger and my repairs index, so what a snapshot keeps does not grow with each VM session. Their journals keep them, and every target reads them back at its next restore, before its next plan or submit, so a plan still runs at most once."

	mutex
		critical: [ ledger := ledger reject: [ :each | each isEnded ].
			repairs := (repairs collect: [ :theRepairs | (theRepairs reject: [ :each | each isEnded ]) asArray ])
					reject: [ :each | each isEmpty ] ]

]

{ #category : 'views' }
GtLOperationRunner >> gtOperationsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Operations';
		question: 'Which operations does this image know, in which state, and what do they hold?';
		priority: 10;
		items: [ ledger values asArray ];
		column: 'Id' text: [ :each | each id ] width: 160;
		column: 'Operation' text: [ :each | each label ];
		column: 'State' text: [ :each | each state ] width: 110;
		column: 'Holds'
			text: [ :each | ', ' join: (self holders associations select: [ :aHolder | aHolder value == each ] thenCollect: [ :aHolder | aHolder key asString ]) ];
		column: 'Counts in' text: [ :each | each plan ifNil: [ '' ] ifNotNil: [ :aPlan | aPlan counts ifNil: [ '' ] ] ] width: 110
]

{ #category : 'accessing' }
GtLOperationRunner >> holderOf: aResourceKey [
	"No lock: the monitor and views read me while an admission writes."

	^ holders at: aResourceKey ifAbsent: [ nil ]
]

{ #category : 'accessing' }
GtLOperationRunner >> holders [
	^ holders copy
]

{ #category : 'private' }
GtLOperationRunner >> index: anOperation [
	"In my mutex: one repair relation, from the plan's repairs to its repairs, so finding the repairs of an operation reads no journal. Copy on write."

	| theRepairs |
	anOperation plan repairs ifNil: [ ^ self ].
	theRepairs := (repairs at: anOperation plan repairs ifAbsent: [ #() ]) asOrderedCollection.
	theRepairs removeAllSuchThat: [ :each | each id = anOperation id and: [ each isLive not ] ].
	(theRepairs anySatisfy: [ :each | each id = anOperation id ]) ifFalse: [ theRepairs add: anOperation ].
	repairs := repairs copy
			at: anOperation plan repairs put: theRepairs asArray;
			yourself
]

{ #category : 'testing' }
GtLOperationRunner >> isRunning: anOperationId [
	"Whether an operation of that id runs now, here or (read back) in another image."

	^ (self operationAt: anOperationId)
		ifNil: [ false ]
		ifNotNil: [ :anOperation | #(#pending #running #runningElsewhere #livenessUnknown) includes: anOperation state ]
]

{ #category : 'accessing' }
GtLOperationRunner >> liveOperationAt: anOperationId [
	"An operation this image admitted and that still counts as live: never a read-back copy, and never one that lost the lease (a restore replaces it)."

	^ (self operationAt: anOperationId) ifNotNil: [ :anOperation | anOperation isLive ifTrue: [ anOperation ] ifFalse: [ nil ] ]
]

{ #category : 'private' }
GtLOperationRunner >> lockedRefusalOf: aPlan on: aTarget factsGeneration: anInteger [
	"In my mutex: reads only slots and cached facts, takes no other lock, reads no file and waits for no other process. A target held by another operation refuses as busy before the plan is judged stale: that operation may be the one that made it stale, while it was submitted and not shown."

	environment holdsLease
		ifFalse: [ ^ 'only the lease holder runs operations, and '
				, environment lease holderVmSession , ' holds the lease' ].
	aTarget isRestored
		ifFalse: [ ^ 'the journals of ' , aTarget id
				, ' are read again, since the lease holder changed: show the plan again' ].
	aTarget runningElsewhere
		ifNotNil: [ :anOther | 
			^ 'cannot tell whether ' , anOther label , ' still runs in another image ('
				, anOther id , '): the lease holder is not known yet' ].
	aPlan isReadOnly ifTrue: [ ^ nil ].
	aTarget resources
		do: [ :each | 
			(holders at: each ifAbsent: [ nil ])
				ifNotNil: [ :aHolder | 
					^ 'busy with ' , aHolder label
						, (aHolder target == aTarget
								ifTrue: [ '' ]
								ifFalse: [ ' on ' , aHolder target id ]) ] ].
	aPlan epoch < aTarget knownEpoch
		ifTrue: [ ^ 'the plan is stale: ' , aTarget epochNote
				, ' ran after it was shown; show the plan again' ].
	(anInteger notNil and: [ anInteger ~= aTarget factsGeneration ])
		ifTrue: [ ^ 'the plan is stale: ' , (aTarget factsChangedSince: anInteger)
				, ' changed while it was judged; show the plan again' ].
	aPlan counts
		ifNotNil: [ :aName | 
			^ (self capacityOf: aPlan)
				ifNil: [ 'no capacity ' , aName printString , ' in this image' ]
				ifNotNil: [ :aCapacity | aCapacity refusalFor: aPlan ] ].
	^ nil
]

{ #category : 'accessing' }
GtLOperationRunner >> operationAt: aPlanId [
	^ ledger at: aPlanId ifAbsent: [ nil ]
]

{ #category : 'private' }
GtLOperationRunner >> ownedProcessRefusalOf: anOperationId on: aTarget [
	"Beyond the repair rule, for a repair that does not run the operation's pending undo (Plan again, Accept as is, a Retry that repairs): the operation still owns a process that runs (GtLOperation>>#ownedLiveProcessesOn:), so only its Undo may repair it. A repair that ended done would leave that process with no row to reach it from."

	| anOperation |
	anOperation := (self operationAt: anOperationId)
			ifNil: [ aTarget operations
					detect: [ :each | each id = anOperationId ]
					ifNone: [ ^ nil ] ].
	^ (anOperation ownedLiveProcessesOn: environment host)
		ifEmpty: [ nil ]
		ifNotEmpty: [ :theOwned | GtLOperation refusalOfOwnedProcess: theOwned first pid of: anOperation label ]
]

{ #category : 'private' }
GtLOperationRunner >> putReadBack: anOperation [
	"In my mutex. A read-back operation replaces an earlier read-back copy, or a live one that lost the lease, never one that is live."

	(ledger at: anOperation id ifAbsent: [ nil ])
		ifNotNil: [ :aKnown | aKnown isLive ifTrue: [ ^ self ] ].
	self atLedger: anOperation id put: anOperation.
	self index: anOperation
]

{ #category : 'private' }
GtLOperationRunner >> refusalOf: aPlan from: aFacts confirmed: aDigest [
	"Outside my mutex: may read slow facts."

	| aPlanner |
	aPlan refusal ifNotNil: [ :aRefusal | ^ aRefusal ].
	aPlanner := aPlan planner ifNil: [ environment plannerAt: aPlan kindKey ].
	aPlanner
		ifNil: [ ^ 'no planner reads the kind ' , aPlan kindKey printString , ' in this image' ].
	(aPlanner refusalOf: aPlan request from: aFacts)
		ifNotNil: [ :aRefusal | ^ aRefusal ].
	aPlan repairs
		ifNotNil: [ :anId | 
			(self repairRefusalOf: anId on: aFacts target)
				ifNotNil: [ :aRefusal | ^ aRefusal ].
			aPlan runsUndo
				ifFalse: [ (self ownedProcessRefusalOf: anId on: aFacts target)
						ifNotNil: [ :aRefusal | ^ aRefusal ] ] ].
	(aFacts differencesFrom: aPlan basis)
		ifNotEmpty: [ :theDifferences | ^ 'the plan is stale: ' , ('; ' join: theDifferences) , '; show the plan again' ].
	(aPlan needsConfirmation and: [ aDigest ~= aPlan digest ])
		ifTrue: [ ^ aPlan refusalWithoutConfirmation ].
	^ nil
]

{ #category : 'running' }
GtLOperationRunner >> release: anOperation [
	"The epoch counts the end under my mutex; the last outcome is noted after it, and not at all for an operation that lost the lease (nothing is persisted)."

	mutex
		critical: [ | theKept |
			theKept := holders copy.
			(theKept keys select: [ :each | (theKept at: each) == anOperation ]) do: [ :each | theKept removeKey: each ].
			holders := theKept.
			(self capacityOf: anOperation plan) ifNotNil: [ :aCapacity | aCapacity release: anOperation ].
			anOperation target noteEnded: anOperation ].
	anOperation leaseLost ifNil: [ anOperation target noteOutcomeOf: anOperation ]
]

{ #category : 'targets' }
GtLOperationRunner >> renameTarget: aTarget to: aString [
	"aTarget takes the id aString unless an operation holds one of its resources: in my mutex, so no admission comes in between and every holder is released under the resources it was admitted with. The journals keep the ids it had (GtLTarget>>#ids). Answers whether it did."

	^ mutex
		critical: [ (aTarget resources anySatisfy: [ :each | holders includesKey: each ])
				ifTrue: [ false ]
				ifFalse: [ environment renameTarget: aTarget to: aString.
					true ] ]

]

{ #category : 'private' }
GtLOperationRunner >> repairRefusalOf: anOperationId on: aTarget [
	"The one repair rule, for Undo, Plan again, Retry and Accept as is: a repair names an operation of this target (by any id the target had, as a Create names its work session while it runs) that is not a repair itself, does not run or may run, did not end done and was not repaired (a repair of it ended done)."

	| anOperation aState |
	anOperation := (self operationAt: anOperationId)
			ifNil: [ aTarget operations detect: [ :each | each id = anOperationId ] ifNone: [ ^ 'no operation ' , anOperationId , ' ran on ' , aTarget id ] ].
	(anOperation journaledTargetIds anySatisfy: [ :each | aTarget ids includes: each ])
		ifFalse: [ ^ anOperation label , ' ran on ' , anOperation plan targetId , ', not on ' , aTarget id , ': repair it there' ].
	anOperation isRepair
		ifTrue: [ ^ anOperation label , ' is a repair: repair '
				, ((self operationAt: anOperation plan repairs) ifNil: [ anOperation plan repairs ] ifNotNil: [ :aRoot | aRoot label ]) , ' instead' ].
	aState := anOperation state.
	(#(#pending #running) includes: aState) ifTrue: [ ^ anOperation label , ' still runs' ].
	aState = #runningElsewhere ifTrue: [ ^ anOperation label , ' still runs in another image (' , anOperation id , ')' ].
	aState = #livenessUnknown
		ifTrue: [ ^ 'cannot tell whether ' , anOperation label , ' still runs in another image (' , anOperation id , '): the lease holder is not known yet' ].
	aState = #done ifTrue: [ ^ 'nothing of ' , anOperation label , ' is left to repair: it ended done' ].
	aState = #refused ifTrue: [ ^ anOperation label , ' was refused: nothing of it ran' ].
	anOperation repairedBy
		ifNotNil: [ :aRepair | ^ anOperation label , ' was repaired by ' , aRepair label , ' (' , aRepair id , ')' ].
	^ nil
]

{ #category : 'accessing' }
GtLOperationRunner >> repairsOf: anOperationId [
	^ (repairs at: anOperationId ifAbsent: [ #() ]) asArray
]

{ #category : 'private' }
GtLOperationRunner >> resourceMutexes [
	"The mutex of each resource key that a block claims or waits for (critical:during:), with the count of those blocks."

	^ resourceMutexes ifNil: [ resourceMutexes := Dictionary new ]
]

{ #category : 'restoring' }
GtLOperationRunner >> restore: aTarget generation: anInteger [
	"Asked by the target (ensureRestored) once per VM session and again after the noted lease holder changed: the operations its journals started enter my ledger and my repairs index, replacing what an earlier restore read back, and a live operation only once it lost the lease, and its epoch is the highest of the count of operations admitted and ended there and the epoch their lines carry. Answers whether it merged."

	"The journals are read with no lock held; the merge takes only my mutex, and only a read of the target's current generation merges, which marks the target restored in the same critical section: a read made before a forget is discarded."

	| theReadings theOperations aCount aJournaled |
	theReadings := aTarget journals collect: [ :each | each read ].
	theReadings
		do: [ :each | each unreadableFiles ifNotEmpty: [ :theProblems | ^ self error: ('; ' join: theProblems) ] ].
	theOperations := aTarget operationsFrom: theReadings.
	aCount := 0.
	aJournaled := 0.
	theOperations
		do: [ :each | 
			each isReadOnly
				ifFalse: [ (each events anySatisfy: [ :e | e name = #started ]) ifTrue: [ aCount := aCount + 1 ].
					(each events anySatisfy: [ :e | e name = #ended ]) ifTrue: [ aCount := aCount + 1 ] ].
			each events
				do: [ :e | ((#(#started #ended) includes: e name) and: [ (e data at: 'epoch' ifAbsent: [ nil ]) isInteger ]) ifTrue: [ aJournaled := aJournaled max: (e data at: 'epoch') ] ] ].
	aTarget journals
		do: [ :each | aTarget ids do: [ :anId | aJournaled := aJournaled max: (each carriedEpochOf: anId) ] ].
	^ mutex
		critical: [ anInteger = aTarget generation
				ifTrue: [ theOperations do: [ :each | (each events anySatisfy: [ :e | e name = #started ]) ifTrue: [ self putReadBack: each ] ].
					aTarget noteRestored: theOperations epoch: (aCount max: aJournaled) generation: anInteger.
					true ]
				ifFalse: [ false ] ]
]

{ #category : 'restoring' }
GtLOperationRunner >> restoreFrom: aJournal [
	"After a restart: the operations its journal started are in my ledger again, so their plans are not run a second time."

	aJournal operations
		do: [ :each | (each events anySatisfy: [ :e | e name = #started ]) ifTrue: [ mutex critical: [ self putReadBack: each ] ] ]
]

{ #category : 'private' }
GtLOperationRunner >> rollBack: anOperation [
	"In my mutex: nothing of anOperation stays held, also not in its parent."

	(ledger at: anOperation id ifAbsent: [ nil ]) == anOperation
		ifTrue: [ ledger := ledger copy.
			ledger removeKey: anOperation id ].
	anOperation plan repairs
		ifNotNil: [ :aRootId | 
			repairs := repairs copy
					at: aRootId put: ((repairs at: aRootId ifAbsent: [ #() ]) reject: [ :each | each == anOperation ]) asArray;
					yourself ].
	holders := holders copy.
	anOperation target resources
		do: [ :each | (holders at: each ifAbsent: [ nil ]) == anOperation ifTrue: [ holders removeKey: each ] ].
	(self capacityOf: anOperation plan) ifNotNil: [ :aCapacity | aCapacity release: anOperation ].
	anOperation parentId ifNotNil: [ :anId | (ledger at: anId ifAbsent: [ nil ]) ifNotNil: [ :aParent | aParent removeChildOperation: anOperation ] ]
]

{ #category : 'initialization' }
GtLOperationRunner >> setEnvironment: anEnvironment [
	environment := anEnvironment.
	mutex := Mutex new.
	ledger := Dictionary new.
	holders := Dictionary new.
	repairs := Dictionary new
]

{ #category : 'lease' }
GtLOperationRunner >> stopFromSnapshotBecause: aReason [
	"Every operation of the previous VM session is inert, and its process is terminated through the guard; its end writes nothing, and the processes it and its child operations own are left running, marked on all of them before any stops (GtLOperation>>#stopAfterRestartBecause:)."

	| theStopped |
	theStopped := ledger values reject: [ :each | each isReadBack ].
	theStopped do: [ :each | each keepOwnedProcesses ].
	theStopped do: [ :each | each stopAfterRestartBecause: aReason ].
	theStopped do: [ :anOperation | anOperation terminate ]
]

{ #category : 'lease' }
GtLOperationRunner >> stopInFlightBecause: aReason [
	"This image lost the lease: every operation that runs here stops without undo (loseLeaseBecause:), does nothing more and ends abandoned here only; the new holder owns their undo. One that ended and did not finish yet runs no end action, end hook or outcome. Operations read back from journals are not mine to stop. No lock: told by the monitor and by an operation whose line the lease refused, outside every mutex."

	(ledger values reject: [ :each | each isReadBack ]) do: [ :each | each loseLeaseBecause: aReason ]
]

{ #category : 'submitting' }
GtLOperationRunner >> submit: aPlan [
	"Asked by whoever this process says asks (GtLOperationRequester: a toolbar, a menu, an MCP tool); nil is the API."

	^ self submit: aPlan confirmed: nil requester: GtLOperationRequester value cause: nil parent: nil
]

{ #category : 'submitting' }
GtLOperationRunner >> submit: aPlan confirmed: aDigest requester: aRequester cause: aCauseId parent: aParentId [
	"The operation of aPlan is made and admitted by its target (GtLTarget>>#newOperationFor:, #submit:confirmed:), so a plan made outside, such as a repair, runs as every operation on that target does. A plan whose target this image does not have (removed, as a deleted work session's) is refused with that reason, and nothing is journaled."

	| aTarget |
	aTarget := environment targetAt: aPlan targetId.
	aTarget
		ifNil: [ ^ (GtLOperation
				plan: aPlan
				target: nil
				environment: environment)
				requester: aRequester
					cause: aCauseId
					parent: aParentId;
				refuse: 'there is no target ' , aPlan targetId printString
						, ' in this image: it was removed (as a deleted work session is), or never made here';
				announceRefused;
				tellEndObservers;
				yourself ].
	^ aTarget
		submit: ((aTarget newOperationFor: aPlan)
				requester: aRequester
					cause: aCauseId
					parent: aParentId;
				yourself)
		confirmed: aDigest
]

{ #category : 'submitting' }
GtLOperationRunner >> submitOperation: anOperation confirmed: aDigest [
	"Admits anOperation, made for its plan and target and never submitted before (the workbench makes its operations before it submits them, so a script can react to their end), or refuses it. Answers anOperation, or, when anOperation itself was admitted already, a refused record of its own, made by its target as every operation on it (GtLTarget>>#newOperationFor:)."

	| aPlan aTarget aRefusal anAnswer anAdmission aFactsGeneration aResubmitted |
	aPlan := anOperation plan.
	aTarget := anOperation target.
	aFactsGeneration := aTarget factsGeneration.
	aRefusal := aTarget ensureRestored
			ifNil: [ (self operationAt: aPlan id)
					ifNil: [ [ self refusalOf: aPlan from: aTarget facts confirmed: aDigest ]
							on: Error
							do: [ :anError | anError return: 'its facts could not be read: ' , anError messageText ] ]
					ifNotNil: [ :anAdmitted | 'already submitted: ' , anAdmitted summary ] ].
	anAdmission := #refused.
	anAnswer := anOperation.
	[ mutex
		critical: [ (ledger at: aPlan id ifAbsent: [ nil ])
				ifNotNil: [ :anAdmitted | 
					anAdmitted == anOperation
						ifTrue: [ aResubmitted := anAdmitted ]
						ifFalse: [ anOperation
								refuse: 'already submitted: ' , anAdmitted summary;
								beAlreadySubmitted ] ]
				ifNil: [ (aRefusal
						ifNil: [ self
								lockedRefusalOf: aPlan
								on: aTarget
								factsGeneration: aFactsGeneration ])
						ifNil: [ anOperation parentId
								ifNotNil: [ :aParentId | (ledger at: aParentId ifAbsent: [ nil ]) ifNotNil: [ :aParent | aParent addChildOperation: anOperation ] ].
							anAdmission := self admit: anOperation ]
						ifNotNil: [ :aReason | anOperation refuse: aReason ] ] ].
	"After my mutex: what may wait or tell others."
	aResubmitted
		ifNotNil: [ anAnswer := (aTarget newOperationFor: aPlan)
					requester: anOperation requester
						cause: anOperation causeId
						parent: anOperation parentId;
					refuse: 'already submitted: ' , aResubmitted summary;
					beAlreadySubmitted;
					yourself ].
	anOperation leaseRefusal
		ifNotNil: [ :aReason | self stopInFlightBecause: 'this image lost the lease: ' , aReason ].
	anAdmission = #ended ifTrue: [ anOperation finish ].
	anAnswer isRefused
		ifTrue: [ anAnswer isAlreadySubmitted ifFalse: [ anAnswer journalRefusal ].
			anAnswer announceRefused.
			anAnswer tellEndObservers ].
	anAdmission = #admitted
		ifTrue: [ anOperation announceStarted.
			environment schedule: anOperation ] ]
		ifCurtailed: [ self curtailedSubmitOf: anOperation ].
	^ anAnswer
]
