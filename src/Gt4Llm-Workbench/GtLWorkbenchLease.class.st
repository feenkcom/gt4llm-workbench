"
I am the lease of a root (`lease.lock`): the one workbench image that holds me may write under the root and run operations.

The holder is a random id plus the VM session id, so a copy of the workbench image is not the holder. I am created exclusively and never overwritten while I name another holder ({{gtMethod:GtLWorkbenchLease>>#acquire}}); I am renewed once per monitor period in a process of my own, and a stale lease, one not renewed for six monitor periods, is taken over by a rename after a check. {{gtMethod:GtLWorkbenchLease>>#allowsWriting}} is the write policy of the root: a workbench that never asked for me (an example, a script) writes only while no live workbench image holds me. Another holder makes the workbench read-only, and {{gtMethod:GtLWorkbenchLease>>#readOnlyReason}} says where that workbench image runs and when it was last seen.

When the workbench is disabled I am withdrawn ({{gtMethod:GtLWorkbenchLease>>#withdrawBecause:}}): released, and not acquired again until the next activation. While the disabling runs I stay held, so that its quit policy can still stop work sessions, and the workbench admits only those shutdowns.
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
		'isBeingWithdrawn'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'texts' }
GtLWorkbenchLease class >> anotherWorkbenchImageText [
	"What a workbench image that may not write says first: the one owner of these words (readOnlyReason, GtLWorkbench>>#notActivatedReason)."

	^ 'another GT image manages these sessions'
]

{ #category : 'instance creation' }
GtLWorkbenchLease class >> workbench: aWorkbench holderId: aString [
	^ self new setWorkbench: aWorkbench holderId: aString
]

{ #category : 'running' }
GtLWorkbenchLease >> acquire [
	"Also the renewal. lease.lock is created exclusively; a lease that names another holder is never overwritten, it is taken over only when it is stale, by a rename to a unique name. The holder's own renewal is renamed over the lock, so the file is never missing (renewMine:)."

	| aHolder |
	(self isWithdrawn or: [ self isBeingWithdrawn ]) ifTrue: [ ^ false ].
	(self lock createWith: self holderContents) ifTrue: [ ^ self beHeld ].
	aHolder := self currentHolder.
	(aHolder notNil and: [ (self isMine: aHolder) or: [ self isStale: aHolder ] ])
		ifFalse: [ ^ self beHeldByAnother ].
	(self isMine: aHolder) ifTrue: [ ^ self renewMine: aHolder ].
	^ (self lock replace: aHolder with: self holderContents)
		ifTrue: [ self beHeldAfter: aHolder ]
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
	^ self beHeldAfter: nil
]

{ #category : 'private' }
GtLWorkbenchLease >> beHeldAfter: aPreviousHolderOrNil [
	"A reader that takes the lease over rescans before its first write: its rows were read while another workbench image wrote. Once held, the workbench notes it and journals one leaseTaken line, with the stale holder it took the lease from."

	| wasReader wasHeld |
	wasReader := state = #heldByAnother.
	wasHeld := state = #held.
	state := #held.
	wasReader ifTrue: [ workbench catalog scan ].
	wasHeld ifFalse: [ self signalLease: #taken previous: aPreviousHolderOrNil ].
	wasHeld ifFalse: [ workbench noteLeaseTakenFrom: aPreviousHolderOrNil ].
	^ true
]

{ #category : 'private' }
GtLWorkbenchLease >> beHeldByAnother [
	state = #heldByAnother
		ifFalse: [ self signalLease: #heldByAnother previous: nil ].
	state := #heldByAnother.
	^ false
]

{ #category : 'running' }
GtLWorkbenchLease >> beginWithdrawal [
	"The workbench is being deactivated: until the withdrawal I am kept, so that its quit policy still writes and stops work sessions, but I am not acquired again."

	isBeingWithdrawn := true
]

{ #category : 'accessing' }
GtLWorkbenchLease >> currentHolder [
	^ self lock contents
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
		question: 'Which workbench image holds this workbench root, and is this one read-only?';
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
		at: 'heartbeat' put: workbench environment now printString;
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
	"An unreadable lease names no live holder."

	^ (DateAndTime fromString: (aHolder at: 'heartbeat' ifAbsent: [ ^ true ]))
		< (workbench environment now - self staleAfter)
]

{ #category : 'testing' }
GtLWorkbenchLease >> isWithdrawn [
	^ state = #withdrawn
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
	^ GtLOwnedLock on: self file
]

{ #category : 'printing' }
GtLWorkbenchLease >> printOn: aStream [
	aStream
		nextPutAll: 'Lease ';
		nextPutAll: state;
		nextPutAll: ' by ';
		nextPutAll: holderId
]

{ #category : 'accessing' }
GtLWorkbenchLease >> readOnlyReason [
	"In plain words, for GtLWorkbench>>#readOnlyReason, which says that the workbench image is read-only: another GT image manages the sessions, where it runs, when it was last seen, and what lets this workbench image write."

	self isWithdrawn ifTrue: [ ^ withdrawalReason ].
	self allowsWriting ifTrue: [ ^ nil ].
	^ self class anotherWorkbenchImageText
		, (self currentHolder
				ifNil: [ '' ]
				ifNotNil: [ :aHolder | 
					' (' , (aHolder at: 'imageDirectory' ifAbsent: [ '?' ]) , ', last seen '
						, (self timeTextOf: (aHolder at: 'heartbeat' ifAbsent: [ nil ])) , ')' ])
		, '; quit it to manage them here'
]

{ #category : 'accessing' }
GtLWorkbenchLease >> refusalReasonAtAdmission [
	"The file is read again: a workbench image that lost the lease while its heartbeat was stale (a sleeping laptop) stops admitting, and stops its Beacon file, before its next probe."

	(state = #held
		and: [ self currentHolder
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
	"A renewal the system refused to write keeps the lease while the file still names this image: the failure is noted and the next period renews again, until the heartbeat goes stale and another image may take the lease over. Only a lock that names another holder makes the lease held by another."

	(self lock renew: aHolder with: self holderContents) ifTrue: [ ^ self beHeld ].
	(self currentHolder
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
				put: ((GtLJson isJson: aHolderOrNil)
						ifTrue: [ aHolderOrNil ]
						ifFalse: [ aHolderOrNil printString ]) ].
	anEventName = #taken ifTrue: [ workbench applyBeaconLogSetting ].
	anEventName = #heldByAnother ifTrue: [ workbench stopBeaconLog ].
	workbench
		emitBeaconSignal: (GtLLeaseSignal
				key: 'lease'
				event: anEventName asString
				data: aData).
	anEventName = #taken ifFalse: [ workbench stopBeaconLog ]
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
	renewal ifNotNil: [ :aProcess | GtLOperation terminateProcess: aProcess ].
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
	^ workbench environment vmSessionId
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
