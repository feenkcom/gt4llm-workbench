"
I am the one runner of an image: I admit plans as operations and schedule them.

{{gtMethod:GtLOperationRunner>>#submit:}} (or {{gtMethod:GtLOperationRunner>>#submit:confirmed:requester:cause:parent:}}, with the digest of the plan its submitter confirmed, nil when no person did) asks the plan's target for its operation ({{gtMethod:GtLOperationTarget>>#newOperationFor:}}), and the target submits it to me ({{gtMethod:GtLOperationRunner>>#submitOperation:confirmed:}}); my admission judges it, in the order {{gtClass:GtLOperationAdmission}} gives. Only admitted operations enter my ledger: a refused plan can be submitted again once the reason for its refusal is gone, and an admitted one submitted again is answered by a refused record of its own (""already submitted: …"").

Rules a maintainer keeps:
- one lock order, my mutex then a journal's, never the reverse; nothing under my mutex waits for another process, and my readers ({{gtMethod:GtLOperationRunner>>#holderOf:}}, {{gtMethod:GtLOperationRunner>>#operationAt:}}) take no lock, since my ledger, holders and repairs index are replaced, never changed in place;
- once bytes of a started line may have reached the file, the operation is never rolled back: it runs, or it ends abandoned ({{gtMethod:GtLOperationRunner>>#curtailedSubmitOf:}});
- one repair rule for every repair: {{gtMethod:GtLOperationRunner>>#repairRefusalOf:on:}}, which finds an operation I no longer have, such as one of an earlier life of the target's id after a restart, in the target's journals ({{gtMethod:GtLOperationTarget>>#operationsOfEveryLife}});
- when this image loses the lease, every operation that runs here stops without undo ({{gtMethod:GtLOperationRunner>>#stopInFlightBecause:}}).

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
		'resourceMutexes',
		'admission'
	],
	#category : 'Gt4Llm-Operations-Running',
	#package : 'Gt4Llm-Operations',
	#tag : 'Running'
}

{ #category : 'instance creation' }
GtLOperationRunner class >> environment: anEnvironment [
	^ self new setEnvironment: anEnvironment
]

{ #category : 'accessing' }
GtLOperationRunner >> admission [
	"The rules every operation passes before it runs, in their order (GtLOperationAdmission)."

	^ admission
]

{ #category : 'admitting' }
GtLOperationRunner >> admit: anOperation [
	"In my mutex. Answers #admitted, #refused (nothing stays held), #leaseLost (refused because this image lost the lease: the submitter stops what runs here after my mutex), or #ended (its started line failed after bytes may have reached the file: it is never rolled back, and the submitter ends it after my mutex). A terminated submitter is handled by submit's one curtail guard (curtailedSubmitOf:)."

	self atLedger: anOperation id put: anOperation.
	self index: anOperation.
	anOperation isReadOnly
		ifFalse: [ self atHolders: anOperation target id put: anOperation ].
	(self runningLimitOf: anOperation plan)
		ifNotNil: [ :aRunningLimit | aRunningLimit reserve: anOperation ].
	[ anOperation writeStarted ]
		on: Error
		do: [ :anError | 
			((anError isKindOf: GtLJournalUnavailable) and: [ anError hasWritten ])
				ifTrue: [ anOperation
						noteProblem: 'its started line may be torn: ' , anError messageText.
					anOperation target countInEpoch: anOperation.
					^ #ended ].
			anOperation forgetStartedEvent.
			self rollBack: anOperation.
			anOperation
				refuse: 'the journal cannot be written: ' , anError messageText
				by: nil
				asked: #locked.
			^ ((anError isKindOf: GtLJournalUnavailable) and: [ anError isLeaseRefusal ])
				ifTrue: [ #leaseLost ]
				ifFalse: [ #refused ] ].
	anOperation target countInEpoch: anOperation.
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
	"The submitter was terminated between the admission and the schedule. Invariant: once the journal set the begun mark, an operation is never rolled back: it runs, or it ends here; before that nothing of it is kept."

	anOperation hasBegunStartedLine
		ifTrue: [ (anOperation isEnded or: [ anOperation process notNil ])
				ifFalse: [ anOperation finish ] ]
		ifFalse: [ mutex critical: [ self rollBack: anOperation ] ]
]

{ #category : 'accessing' }
GtLOperationRunner >> environment [
	^ environment
]

{ #category : 'restoring' }
GtLOperationRunner >> forgetEndedOperations [
	"At an image start (GtLOperationEnvironment>>#startNewVmSession:) the ended operations leave my ledger and my repairs index, so a snapshot does not grow with each VM session; their journals keep them for the next restore."

	mutex
		critical: [ ledger := ledger reject: [ :each | each isEnded ].
			repairs := (repairs
					collect: [ :theRepairs | (theRepairs reject: [ :each | each isEnded ]) asArray ])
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
		column: 'Id'
			text: [ :each | each id ]
			width: 160;
		column: 'Operation' text: [ :each | each label ];
		column: 'State'
			text: [ :each | each state ]
			width: 110;
		column: 'Holds'
			text: [ :each | 
				', '
					join: (self holders associations
							select: [ :aHolder | aHolder value == each ]
							thenCollect: [ :aHolder | aHolder key asString ]) ];
		column: 'Counts in'
			text: [ :each | 
				each plan
					ifNil: [ '' ]
					ifNotNil: [ :aPlan | aPlan runningLimitName ifNil: [ '' ] ] ]
			width: 110
]

{ #category : 'accessing' }
GtLOperationRunner >> holderOf: aTargetId [
	"The operation that holds the target of id aTargetId, or nil. No lock: the monitor and views read me while an admission writes."

	^ holders at: aTargetId ifAbsent: [ nil ]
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

{ #category : 'submitting' }
GtLOperationRunner >> isResubmissionOf: anOperation in: anAttempt [
	"In my mutex: anAttempt was refused because anOperation itself was admitted or judged before, so the answer is a record of its own; a new operation of a plan admitted already is refused itself."

	^ (admission isAlreadySubmitted: anAttempt)
		and: [ (ledger at: anOperation plan id ifAbsent: [ nil ]) == anOperation
				or: [ anOperation isPending not ] ]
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

{ #category : 'accessing' }
GtLOperationRunner >> operationAt: aPlanId [
	^ ledger at: aPlanId ifAbsent: [ nil ]
]

{ #category : 'private' }
GtLOperationRunner >> ownedProcessRefusalOf: anOperationId on: aTarget [
	"Beyond the repair rule, for a repair that does not run the operation's pending undo (Plan again, Accept as is, a Retry that repairs): the operation still owns a process that runs (GtLPendingUndo>>#liveProcessesOn:), so only its Undo may repair it. A repair that ended done would leave that process with no row to reach it from."

	| anOperation |
	anOperation := (self operationAt: anOperationId)
			ifNil: [ aTarget operations
					detect: [ :each | each id = anOperationId ]
					ifNone: [ ^ nil ] ].
	^ (anOperation pendingUndo liveProcessesOn: environment host)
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

{ #category : 'running' }
GtLOperationRunner >> release: anOperation [
	"The epoch counts the end under my mutex; the last outcome is noted after it, and not at all for an operation that lost the lease (nothing is persisted)."

	mutex
		critical: [ | theKept |
			theKept := holders copy.
			(theKept keys select: [ :each | (theKept at: each) == anOperation ])
				do: [ :each | theKept removeKey: each ].
			holders := theKept.
			(self runningLimitOf: anOperation plan)
				ifNotNil: [ :aRunningLimit | aRunningLimit release: anOperation ].
			anOperation target countInEpoch: anOperation ].
	anOperation leaseLost ifNil: [ anOperation target noteOutcomeOf: anOperation ]
]

{ #category : 'private' }
GtLOperationRunner >> repairRefusalOf: anOperationId on: aTarget [
	"The one repair rule, for Undo, Plan again, Retry and Accept as is: a repair names an operation of this target that is not a repair itself, does not run or may run, did not end done and was not repaired (a repair of it ended done)."

	| anOperation aState |
	anOperation := (self operationAt: anOperationId)
			ifNil: [ aTarget operationsOfEveryLife
					detect: [ :each | each id = anOperationId ]
					ifNone: [ ^ 'no operation ' , anOperationId , ' ran on ' , aTarget id ] ].
	anOperation plan targetId = aTarget id
		ifFalse: [ ^ anOperation label , ' ran on ' , anOperation plan targetId , ', not on '
				, aTarget id , ': repair it there' ].
	(aTarget isOfItsLife: anOperation)
		ifFalse: [ ^ anOperation label , ' ran on an earlier ' , aTarget id
				, ', which ended before this one began: it cannot be repaired here' ].
	anOperation isRepair
		ifTrue: [ ^ anOperation label , ' is a repair: repair '
				, ((self operationAt: anOperation plan repairs)
						ifNil: [ anOperation plan repairs ]
						ifNotNil: [ :aRoot | aRoot label ]) , ' instead' ].
	aState := anOperation state.
	(#(#pending #running) includes: aState)
		ifTrue: [ ^ anOperation label , ' still runs' ].
	aState = #runningElsewhere
		ifTrue: [ ^ anOperation label , ' still runs in another image (' , anOperation id , ')' ].
	aState = #livenessUnknown
		ifTrue: [ ^ 'cannot tell whether ' , anOperation label
				, ' still runs in another image (' , anOperation id
				, '): the lease holder is not known yet' ].
	aState = #done
		ifTrue: [ ^ 'nothing of ' , anOperation label , ' is left to repair: it ended done' ].
	aState = #refused
		ifTrue: [ ^ anOperation label , ' was refused: nothing of it ran' ].
	anOperation repairedBy
		ifNotNil: [ :aRepair | 
			^ anOperation label , ' was repaired by ' , aRepair label , ' (' , aRepair id
				, ')' ].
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
	"Asked by the target (GtLOperationTarget>>#ensureRestored): the operations its journals started replace in my ledger and my repairs index what an earlier restore read back, a live one only once it lost the lease, and the target's epoch is the highest of the counted and the journaled epochs. Answers whether it merged."

	"The journals are read with no lock held; the merge takes only my mutex, and only a read of the target's current generation merges, which marks the target restored in the same critical section: a read made before a forget is discarded."

	| theReadings theOperations aCount aJournaled |
	theReadings := aTarget journals collect: [ :each | each read ].
	theReadings
		do: [ :each | 
			each unreadableFiles
				ifNotEmpty: [ :theProblems | ^ self error: ('; ' join: theProblems) ] ].
	theOperations := aTarget operationsFrom: theReadings.
	aCount := 0.
	aJournaled := 0.
	theOperations
		do: [ :each | 
			each isReadOnly
				ifFalse: [ (each events anySatisfy: [ :e | e name = #started ])
						ifTrue: [ aCount := aCount + 1 ].
					(each events anySatisfy: [ :e | e name = #ended ])
						ifTrue: [ aCount := aCount + 1 ] ].
			each events
				do: [ :e | 
					((#(#started #ended) includes: e name)
						and: [ (e data at: 'epoch' ifAbsent: [ nil ]) isInteger ])
						ifTrue: [ aJournaled := aJournaled max: (e data at: 'epoch') ] ] ].
	^ mutex
		critical: [ anInteger = aTarget generation
				ifTrue: [ theOperations
						do: [ :each | 
							(each events anySatisfy: [ :e | e name = #started ])
								ifTrue: [ self putReadBack: each ] ].
					aTarget
						noteRestored: theOperations
						epoch: (aCount max: aJournaled)
						generation: anInteger.
					true ]
				ifFalse: [ false ] ]
]

{ #category : 'private' }
GtLOperationRunner >> rollBack: anOperation [
	"In my mutex: nothing of anOperation stays held, also not in its parent. Each dictionary is changed in a copy, which then replaces it, as release: does: a reader outside the mutex never sees one half changed."

	| theKept |
	(ledger at: anOperation id ifAbsent: [ nil ]) == anOperation
		ifTrue: [ theKept := ledger copy.
			theKept removeKey: anOperation id.
			ledger := theKept ].
	anOperation plan repairs
		ifNotNil: [ :aRootId | 
			repairs := repairs copy
					at: aRootId
						put: ((repairs at: aRootId ifAbsent: [ #() ]) reject: [ :each | each == anOperation ])
								asArray;
					yourself ].
	(holders at: anOperation target id ifAbsent: [ nil ]) == anOperation
		ifTrue: [ theKept := holders copy.
			theKept removeKey: anOperation target id.
			holders := theKept ].
	(self runningLimitOf: anOperation plan)
		ifNotNil: [ :aRunningLimit | aRunningLimit release: anOperation ].
	anOperation parentId
		ifNotNil: [ :anId | 
			(ledger at: anId ifAbsent: [ nil ])
				ifNotNil: [ :aParent | aParent removeChildOperation: anOperation ] ]
]

{ #category : 'private' }
GtLOperationRunner >> runningLimitOf: aPlan [
	^ aPlan runningLimitName
		ifNotNil: [ :aName | environment runningLimitAt: aName ]
]

{ #category : 'initialization' }
GtLOperationRunner >> setEnvironment: anEnvironment [
	environment := anEnvironment.
	mutex := Mutex new.
	ledger := Dictionary new.
	holders := Dictionary new.
	repairs := Dictionary new.
	admission := GtLOperationAdmission runner: self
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
	"This image lost the lease: every operation that runs here stops without undo and ends abandoned here only; the new holder owns their undo. Takes no lock, since the monitor and an operation whose line the lease refused call it."

	(ledger values reject: [ :each | each isReadBack ])
		do: [ :each | each loseLeaseBecause: aReason ]
]

{ #category : 'submitting' }
GtLOperationRunner >> submit: aPlan [
	"Asked by whoever this process says asks (GtLOperationRequester: a toolbar, a menu, an MCP tool); nil is the API."

	^ self submit: aPlan confirmed: nil requester: GtLOperationRequester value cause: nil parent: nil
]

{ #category : 'submitting' }
GtLOperationRunner >> submit: aPlan confirmed: aDigest requester: aRequester cause: aCauseId parent: aParentId [
	"The operation of aPlan, made and admitted by its target (GtLOperationTarget>>#newOperationFor:, #submit:confirmed:); a plan whose target this image does not have is refused before the admission, and nothing is journaled."

	| aTarget anOperation |
	aTarget := environment targetAt: aPlan targetId.
	aTarget
		ifNotNil: [ ^ aTarget
				submit: ((aTarget newOperationFor: aPlan)
						requester: aRequester
							cause: aCauseId
							parent: aParentId;
						yourself)
				confirmed: aDigest ].
	anOperation := (GtLOperation
			plan: aPlan
			target: nil
			environment: environment)
			requester: aRequester
				cause: aCauseId
				parent: aParentId;
			yourself.
	anOperation
		endRefused: (admission
				targetRefusalOf: (GtLAdmissionAttempt operation: anOperation confirmed: nil))
		by: (admission ruleNamed: GtLOperationAdmission targetRuleName)
		journaled: false.
	^ anOperation
]

{ #category : 'submitting' }
GtLOperationRunner >> submitOperation: anOperation confirmed: aDigestOrNil [
	"Admits anOperation, made for its plan and target and never submitted, or refuses it; the path, from prepareToSubmit to the schedule, and its rule order are in the class comment of GtLOperationAdmission. A refusal of an operation whose steps could not be planned is not journaled: its plan has no steps. Answers anOperation, or a refused record of its own when anOperation was submitted before (GtLOperation>>#resubmissionRefusedBy:asked:)."

	| aPlan anAttempt anAnswer anAdmission aProblem |
	aPlan := anOperation plan.
	anAnswer := anOperation.
	anAdmission := #refused.
	[ anOperation isPending ifTrue: [ aProblem := anOperation prepareToSubmit ].	"A plan planned at its submit and never shown is judged from the moment its submit began."
	aPlan epoch ifNil: [ aPlan epoch: anOperation target knownEpoch ].
	anAttempt := GtLAdmissionAttempt operation: anOperation confirmed: aDigestOrNil.
	admission askUnlockedRulesOf: anAttempt.
	(aProblem notNil and: [ anAttempt isRefused not ])
		ifTrue: [ anOperation endFailedUnadmitted: aProblem ]
		ifFalse: [ mutex
				critical: [ anAttempt isRefused ifFalse: [ admission askLockedRulesOf: anAttempt ].
					anAttempt isRefused
						ifFalse: [ anOperation parentId
								ifNotNil: [ :aParentId | 
									(ledger at: aParentId ifAbsent: [ nil ])
										ifNotNil: [ :aParent | aParent addChildOperation: anOperation ] ].
							anAdmission := self admit: anOperation ]
						ifTrue: [ (self isResubmissionOf: anOperation in: anAttempt)
								ifTrue: [ anAnswer := anOperation
											resubmissionRefusedBy: anAttempt refusal
											asked: anAttempt refusingPhase ]
								ifFalse: [ anOperation refuseIn: anAttempt ] ] ].	"After my mutex: what may wait or tell others."
			anAdmission = #leaseLost
				ifTrue: [ self stopInFlightBecause: 'this image lost the lease: ' , anOperation reason ].
			anAdmission = #ended ifTrue: [ anOperation finish ].
			anAnswer isRefused
				ifTrue: [ anAnswer
						endRefusalJournaled: ((admission isAlreadySubmitted: anAttempt) not and: [ aProblem isNil ]) ].
			anAdmission = #admitted
				ifTrue: [ anOperation announceStarted.
					environment schedule: anOperation ] ] ]
		ifCurtailed: [ self curtailedSubmitOf: anOperation ].
	^ anAnswer
]
