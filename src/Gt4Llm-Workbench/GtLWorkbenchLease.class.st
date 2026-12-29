"
I am the lease of a root (`lease.lock`): the one workbench image that holds me may write under the root and run operations.

The holder is a random id plus the VM session id, so a copy of the workbench image is not the holder. I am created exclusively and never written over while I name another holder ({{gtMethod:GtLWorkbenchLease>>#acquire}}). I am renewed once per monitor period in a process of my own; a lease not renewed for six monitor periods, or whose heartbeat does not read as a time, is stale and is taken over by a rename after a check. Every way of coming to hold me other than renewing my own lock takes me ({{gtMethod:GtLWorkbenchLease>>#beTakenFrom:}}): another image may have held me meanwhile, so the workbench begins a new lease tenure, its targets read their journals again ({{gtMethod:GtLWorkbench>>#noteLeaseTakenFrom:}}) and a plan shown before is stale.

{{gtMethod:GtLWorkbenchLease>>#allowsWriting}} is the write policy of the root: a workbench that never asked for me (an example, a script) writes only while no live workbench image holds me; another holder makes the workbench read-only, and {{gtMethod:GtLWorkbenchLease>>#readOnlyReason}} says where that image runs and when it was last seen. The UI process ({{gtClass:GtLUiProcess}}) never reads my file: there, {{gtMethod:GtLWorkbenchLease>>#currentHolder}} answers the holder as it was last read. Only the admission of a person's submit reads the file, so that its refusal shows at once. A read that finds another holder, or one that went stale or live, announces {{gtClass:GtLWorkbenchLeaseChanged}} ({{gtMethod:GtLWorkbenchLease>>#noteHolder:}}).

When the workbench is disabled I am withdrawn ({{gtMethod:GtLWorkbenchLease>>#withdrawBecause:}}): released, and not acquired again until the next activation; while the disabling runs I stay held, so its quit policy can still stop work sessions, and only those shutdowns are admitted.
"
Class {
	#name : 'GtLWorkbenchLease',
	#superclass : 'Object',
	#instVars : [
		'workbench',
		'holderId',
		'state',
		'renewal',
		'withdrawalReason',
		'isBeingWithdrawn',
		'notedHolder',
		'notedHolderKey'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'texts' }
GtLWorkbenchLease class >> anotherWorkbenchImageText [
	"What a workbench image that may not write says first: the one owner of these words (readOnlyReason, GtLWorkbench>>#notActivatedReason)."

	^ 'another GT image manages these work sessions'
]

{ #category : 'texts' }
GtLWorkbenchLease class >> vanishedLockText [
	"The monitor's error when lease.lock was missing at a renewal while this image held the lease (a person or a tool removed it): this image created it again, and so took the lease in a new tenure, which makes the plans shown before stale."

	^ 'lease.lock vanished while this image held the lease; taken again'
]

{ #category : 'instance creation' }
GtLWorkbenchLease class >> workbench: aWorkbench holderId: aString [
	^ self new setWorkbench: aWorkbench holderId: aString
]

{ #category : 'running' }
GtLWorkbenchLease >> acquire [
	"Also the renewal. lease.lock is created exclusively; a lease that names another holder is never overwritten, it is taken over only when it is stale, by a rename to a unique name. The holder's own renewal is renamed over the lock, so the file is never missing (renewMine:). Every other way to hold the lease takes it (beTakenFrom:): the create, also of a lock that vanished while I was held, which the monitor's errors note (vanishedLockText), and the take-over."

	| aHolder |
	(self isWithdrawn or: [ self isBeingWithdrawn ]) ifTrue: [ ^ false ].
	(self lock createWith: self holderContents)
		ifTrue: [ state = #held
				ifTrue: [ workbench monitor noteError: self class vanishedLockText ].
			self readHolder.
			^ self beTakenFrom: nil ].
	aHolder := self readHolder.
	(aHolder notNil and: [ (self isMine: aHolder) or: [ self isStale: aHolder ] ])
		ifFalse: [ ^ self beHeldByAnother ].
	(self isMine: aHolder) ifTrue: [ ^ self renewMine: aHolder ].
	^ (self lock replace: aHolder with: self holderContents)
		ifTrue: [ self readHolder.
			self beTakenFrom: aHolder ]
		ifFalse: [ self beHeldByAnother ]
]

{ #category : 'testing' }
GtLWorkbenchLease >> allowsWriting [
	"Only the holder writes under the root. A workbench that never asked for the lease (an example, a script) writes while no live workbench image holds it."

	| aHolder |
	self isWithdrawn ifTrue: [ ^ false ].
	state = #heldByAnother ifTrue: [ ^ false ].
	aHolder := self currentHolder ifNil: [ ^ true ].
	(self isMine: aHolder) ifTrue: [ ^ true ].
	^ state = #notAcquired and: [ self isStale: aHolder ]
]

{ #category : 'private' }
GtLWorkbenchLease >> beHeld [
	"My own lock renewed: while I am held, the lease tenure goes on. My own lock found while I was not held (a release that failed before a reactivation) takes the lease."

	state = #held ifTrue: [ ^ true ].
	^ self beTakenFrom: nil
]

{ #category : 'private' }
GtLWorkbenchLease >> beHeldByAnother [
	state = #heldByAnother
		ifFalse: [ self signalLease: #heldByAnother previous: nil ].
	state := #heldByAnother.
	^ false
]

{ #category : 'private' }
GtLWorkbenchLease >> beTakenFrom: aPreviousHolderOrNil [
	"Every way this image comes to hold the lease other than renewing its own lock while it holds it: the exclusive create of lease.lock (the first activation, a lock another image released, a reactivation), the take-over of a stale lock, and my own lock found while I was not held. Another image may have held the lease since this image last held it, also unnoticed by the monitor, so the workbench begins a new lease tenure (GtLWorkbench>>#noteLeaseTakenFrom:): a plan shown before is stale. Rows read while I was held by another or held (another image may have written meanwhile) are read again before the first write; the leaseTaken line names the stale holder the lease was taken from."

	| wasAcquired |
	wasAcquired := state ~= #notAcquired.
	state := #held.
	wasAcquired ifTrue: [ workbench catalog scan ].
	self signalLease: #taken previous: aPreviousHolderOrNil.
	workbench noteLeaseTakenFrom: aPreviousHolderOrNil.
	^ true
]

{ #category : 'running' }
GtLWorkbenchLease >> beginWithdrawal [
	"The workbench is being deactivated: until the withdrawal I am kept, so that its quit policy still writes and stops work sessions, but I am not acquired again."

	isBeingWithdrawn := true
]

{ #category : 'accessing' }
GtLWorkbenchLease >> currentHolder [
	"The holder lease.lock names. Outside the UI process the file is read and the holder noted; the UI process gets the holder as last read, so an element or a view never reads the file: the monitor reads it at its next tick (GtLWorkbench>>#mayWrite), and a change is announced (noteHolder:)."

	GtLUiProcess isTheActiveProcess ifTrue: [ ^ notedHolder ].
	^ self readHolder
]

{ #category : 'accessing' }
GtLWorkbenchLease >> file [
	^ workbench layout leaseFile
]

{ #category : 'gt-extensions' }
GtLWorkbenchLease >> gtHolderFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Holder';
		priority: 10;
		question: 'Which workbench image holds this workbench root, as last read, and is this one read-only?';
		items: [ {'this workbench image' -> (holderId , ' · ' , state)}
				, (self currentHolder ifNil: [ #() ] ifNotNil: [ :aHolder | aHolder associations ]) ];
		column: 'Key' text: [ :each | each key ];
		column: 'Value' text: [ :each | each value asString ]
]

{ #category : 'accessing' }
GtLWorkbenchLease >> holderContents [
	^ OrderedDictionary new
		at: 'holderId' put: holderId;
		at: 'vmSessionId' put: self vmSessionId;
		at: 'imageDirectory' put: Smalltalk imageDirectory fullName;
		at: 'heartbeat' put: workbench system now printString;
		yourself
]

{ #category : 'accessing' }
GtLWorkbenchLease >> holderId [
	^ holderId
]

{ #category : 'testing' }
GtLWorkbenchLease >> isBeingWithdrawn [
	^ isBeingWithdrawn == true
]

{ #category : 'testing' }
GtLWorkbenchLease >> isMine: aHolder [
	"The holder is the random id and the VM session: a copy of this image holds the same id in another VM session, and it is not the holder."

	^ (aHolder at: 'holderId' ifAbsent: [ nil ]) = holderId
		and: [ (aHolder at: 'vmSessionId' ifAbsent: [ nil ]) = self vmSessionId ]
]

{ #category : 'renewal' }
GtLWorkbenchLease >> isRenewing [
	^ renewal notNil and: [ renewal isTerminated not ]
]

{ #category : 'testing' }
GtLWorkbenchLease >> isStale: aHolder [
	"A holder whose heartbeat does not read as a time (none, a file written in part or by another format) names no live holder."

	| aHeartbeat |
	aHeartbeat := [ DateAndTime
			fromString: (aHolder at: 'heartbeat' ifAbsent: [ ^ true ]) ]
			on: Error
			do: [ :anError | ^ true ].
	^ aHeartbeat < (workbench system now - self staleAfter)
]

{ #category : 'testing' }
GtLWorkbenchLease >> isWithdrawn [
	^ state = #withdrawn
]

{ #category : 'private' }
GtLWorkbenchLease >> keyOfHolder: aHolderOrNil [
	^ aHolderOrNil
		ifNotNil: [ {aHolderOrNil at: 'holderId' ifAbsent: [ nil ].
				aHolderOrNil at: 'vmSessionId' ifAbsent: [ nil ].
				self isStale: aHolderOrNil} ]
]

{ #category : 'running' }
GtLWorkbenchLease >> liftWithdrawal [
	isBeingWithdrawn := false.
	self isWithdrawn ifFalse: [ ^ self ].
	state := #notAcquired.
	withdrawalReason := nil
]

{ #category : 'accessing' }
GtLWorkbenchLease >> lock [
	^ GtLLockFile on: self file
]

{ #category : 'private' }
GtLWorkbenchLease >> noteHolder: aHolderOrNil [
	"Announces GtLWorkbenchLeaseChanged when what the holder lets this workbench image do may differ: another holder, none, or a holder that went stale or live again; a renewal of the same holder announces nothing. The key noted is compared, not the one of the holder noted, since staleness is judged at the time of the read: a holder that stopped renewing is the same in the file and in the note, and only the key noted when it was live tells that it went stale."

	| aKey aChanged |
	aKey := self keyOfHolder: aHolderOrNil.
	aChanged := aKey ~= notedHolderKey.
	notedHolder := aHolderOrNil.
	notedHolderKey := aKey.
	aChanged ifTrue: [ workbench announcer announce: GtLWorkbenchLeaseChanged new ].
	^ aHolderOrNil
]

{ #category : 'printing' }
GtLWorkbenchLease >> printOn: aStream [
	aStream
		nextPutAll: 'Lease ';
		nextPutAll: state;
		nextPutAll: ' by ';
		nextPutAll: holderId
]

{ #category : 'private' }
GtLWorkbenchLease >> readHolder [
	"The holder lease.lock names, read from the file and noted, in any process: what acquires, renews or admits decides on the file."

	^ self noteHolder: self lock contents
]

{ #category : 'accessing' }
GtLWorkbenchLease >> readOnlyReason [
	"In plain words, for GtLWorkbench>>#readOnlyReason, which says that the workbench image is read-only: another GT image manages the work sessions, then where that image runs and when it was last seen, and what lets this workbench image write."

	self isWithdrawn ifTrue: [ ^ withdrawalReason ].
	self allowsWriting ifTrue: [ ^ nil ].
	^ self class anotherWorkbenchImageText
		, (self currentHolder
				ifNil: [ '' ]
				ifNotNil: [ :aHolder | 
					': it runs in ' , (aHolder at: 'imageDirectory' ifAbsent: [ '?' ])
						, ', last seen '
						, (self timeTextOf: (aHolder at: 'heartbeat' ifAbsent: [ nil ])) ])
		, '; quit it to manage them here'
]

{ #category : 'accessing' }
GtLWorkbenchLease >> refusalReasonAtAdmission [
	"The file is read again: a workbench image that lost the lease while its heartbeat was stale (a sleeping laptop) stops admitting, and stops its Beacon file, before its next probe."

	(state = #held
		and: [ self readHolder
				ifNil: [ false ]
				ifNotNil: [ :aHolder | (self isMine: aHolder) not ] ])
		ifTrue: [ self beHeldByAnother ].
	^ self readOnlyReason
]

{ #category : 'running' }
GtLWorkbenchLease >> release [
	"The release is signalled while the lock is still mine, so its line is the last one this workbench writes under the root; the file stops after it."

	state = #held ifFalse: [ ^ self ].
	self signalLease: #released previous: nil.
	self lock deleteIf: [ :aHolder | self isMine: aHolder ].
	self readHolder.
	state := #notAcquired
]

{ #category : 'running' }
GtLWorkbenchLease >> renew [
	state = #notAcquired ifFalse: [ self acquire ]
]

{ #category : 'renewal' }
GtLWorkbenchLease >> renewAfterAPeriod [
	(Delay forMilliseconds: workbench settings monitorPeriod asMilliSeconds) wait.
	[ self renew ]
		on: Error
		do: [ :anError | workbench monitor noteError: 'lease renewal: ' , anError messageText ]
]

{ #category : 'private' }
GtLWorkbenchLease >> renewMine: aHolder [
	"A renewal the system refused to write keeps the lease while the file still names this image: the failure is noted and the next period renews again, until the heartbeat goes stale and another image may take the lease over. Only a lock that names another holder makes the lease held by another. The renewal reads, then writes (GtLLockFile>>#renew:with:): a rival that takes the lease over in between, which needs a lease gone stale (no renewal for the stale age, as after a sleep), is written over and believes it holds the lease. That is bounded: the rival writes no journal line, since every line asks allowsWriting, which reads the file outside the UI process and finds this image named there, and its next renewal finds this image's lock (beHeldByAnother)."

	(self lock renew: aHolder with: self holderContents) ifTrue: [ ^ self beHeld ].
	(self readHolder
		ifNil: [ false ]
		ifNotNil: [ :aCurrent | self isMine: aCurrent ])
		ifFalse: [ ^ self beHeldByAnother ].
	workbench monitor
		noteError: 'lease renewal: lease.lock could not be written: this image keeps the lease while its heartbeat is not stale'.
	^ self beHeld
]

{ #category : 'renewal' }
GtLWorkbenchLease >> renewal [
	^ renewal
]

{ #category : 'initialization' }
GtLWorkbenchLease >> setWorkbench: aWorkbench holderId: aString [
	workbench := aWorkbench.
	holderId := aString.
	state := #notAcquired
]

{ #category : 'signals' }
GtLWorkbenchLease >> signalLease: anEventName previous: aHolderOrNil [
	"A taken lease starts the workbench's Beacon log before its signal; a released or withdrawn one stops the file after its signal; a lease found held by another stops it before, so that a copy of this image writes nothing under the root."

	| aData |
	aData := Dictionary new
			at: 'holderId' put: holderId;
			at: 'vmSessionId' put: self vmSessionId;
			yourself.
	aHolderOrNil
		ifNotNil: [ aData
				at: 'previous'
				put: ((GtLCanonicalJson isJson: aHolderOrNil)
						ifTrue: [ aHolderOrNil ]
						ifFalse: [ aHolderOrNil printString ]) ].
	anEventName = #taken ifTrue: [ workbench beaconLog applySetting ].
	anEventName = #heldByAnother ifTrue: [ workbench beaconLog stopWriting ].
	workbench beaconLog
		emit: (GtLLeaseSignal
				key: 'lease'
				event: anEventName asString
				data: aData).
	anEventName = #taken ifFalse: [ workbench beaconLog stopWriting ]
]

{ #category : 'accessing' }
GtLWorkbenchLease >> staleAfter [
	^ workbench settings monitorPeriod * 6
]

{ #category : 'renewal' }
GtLWorkbenchLease >> startRenewing [
	"Renewed in its own process, one above the monitor's priority: a long tick (a first read of a big transcript, a slow sweep) never lets the lease go stale."

	self isRenewing ifTrue: [ ^ self ].
	renewal := [ [ [ self renewAfterAPeriod ] repeat ]
			on: Error
			do: [ :anError | workbench monitor noteError: 'lease renewal stopped: ' , anError messageText ] ]
			forkAt: workbench settings backgroundPriority + 1
			named: 'GtL workbench lease renewal'
]

{ #category : 'accessing' }
GtLWorkbenchLease >> state [
	^ state
]

{ #category : 'renewal' }
GtLWorkbenchLease >> stopRenewing [
	renewal ifNotNil: [ :aProcess | GtLProcessTerminator terminate: aProcess ].
	renewal := nil
]

{ #category : 'private' }
GtLWorkbenchLease >> timeTextOf: aTimestampOrNil [
	aTimestampOrNil ifNil: [ ^ '?' ].
	^ [ (DateAndTime fromString: aTimestampOrNil) asLocal asTime print24 ]
		on: Error
		do: [ :anError | aTimestampOrNil asString ]
]

{ #category : 'accessing' }
GtLWorkbenchLease >> vmSessionId [
	^ workbench system vmSessionId
]

{ #category : 'running' }
GtLWorkbenchLease >> withdrawBecause: aReason [
	"The workbench was deactivated: I am released and not acquired again until the withdrawal is lifted, and meanwhile nothing is written under the root. A release that fails still withdraws me."

	self signalLease: #withdrawn previous: nil.
	[ self release ]
		ensure: [ isBeingWithdrawn := false.
			state := #withdrawn.
			withdrawalReason := aReason ]
]

{ #category : 'accessing' }
GtLWorkbenchLease >> withdrawalReason [
	^ withdrawalReason
]
