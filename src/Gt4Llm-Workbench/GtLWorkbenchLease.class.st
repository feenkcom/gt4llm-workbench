"
I am the lease of one workbench on its root (manager.lock), so that only one manager writes a root: the holder is a random id plus the VM session id, so a copy of the manager image is not the holder. I am created exclusively, never overwritten while I name another holder, renewed once per monitor period in a process of my own and taken over by a rename after a check when stale; only the holder writes under the root (allowsWriting), and a workbench that never asked for me writes only while no live manager holds me. When the workbench is disabled I am withdrawn: released and not acquired again until the next activation. While the disabling runs I stay held, so that its quit policy can stop work sessions, and the workbench admits only shutdowns.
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
GtLWorkbenchLease class >> anotherManagerText [
	"What a manager that may not write says first: the one owner of these words (readOnlyReason, GtLWorkbench>>#notActivatedReason)."

	^ 'another GT image manages these sessions'
]

{ #category : 'instance creation' }
GtLWorkbenchLease class >> workbench: aWorkbench holderId: aString [
	^ self new setWorkbench: aWorkbench holderId: aString
]

{ #category : 'running' }
GtLWorkbenchLease >> acquire [
	"Also the renewal. manager.lock is created exclusively; a lease that names another holder is never overwritten, it is taken over only when it is stale, by a rename to a unique name. The holder's own renewal is renamed over the lock, so the file is never missing."

	| aHolder |
	(self isWithdrawn or: [ self isBeingWithdrawn ]) ifTrue: [ ^ false ].
	(self lock createWith: self holderContents) ifTrue: [ ^ self beHeld ].
	aHolder := self currentHolder.
	(aHolder notNil and: [ (self isMine: aHolder) or: [ self isStale: aHolder ] ])
		ifFalse: [ ^ self beHeldByAnother ].
	^ ((self isMine: aHolder)
		ifTrue: [ self lock renew: aHolder with: self holderContents ]
		ifFalse: [ self lock replace: aHolder with: self holderContents ])
		ifTrue: [ self beHeld ]
		ifFalse: [ self beHeldByAnother ]
]

{ #category : 'testing' }
GtLWorkbenchLease >> allowsWriting [
	"Only the holder writes under the root. A workbench that never asked for the lease (an example, a script) writes while no live manager holds it."

	| aHolder |
	self isWithdrawn ifTrue: [ ^ false ].
	state = #heldByAnother ifTrue: [ ^ false ].
	aHolder := self currentHolder ifNil: [ ^ true ].
	(self isMine: aHolder) ifTrue: [ ^ true ].
	^ state = #notAcquired and: [ self isStale: aHolder ]
]

{ #category : 'private' }
GtLWorkbenchLease >> beHeld [
	"A reader that takes the lease over rescans before its first write: its rows were read while another manager wrote."

	| wasReader |
	wasReader := state = #heldByAnother.
	state := #held.
	wasReader ifTrue: [ workbench catalog scan ].
	^ true
]

{ #category : 'private' }
GtLWorkbenchLease >> beHeldByAnother [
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
		question: 'Which manager holds this workbench root, and is this one read-only?';
		items: [ {'this manager' -> (holderId , ' · ' , state)}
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
	"In plain words, for GtLWorkbench>>#readOnlyReason, which says that the manager is read-only: another GT image manages the sessions, where it runs, when it was last seen, and what lets this manager write."

	self isWithdrawn ifTrue: [ ^ withdrawalReason ].
	self allowsWriting ifTrue: [ ^ nil ].
	^ self class anotherManagerText
		, (self currentHolder
				ifNil: [ '' ]
				ifNotNil: [ :aHolder | 
					' (' , (aHolder at: 'imageDirectory' ifAbsent: [ '?' ]) , ', last seen '
						, (self timeTextOf: (aHolder at: 'heartbeat' ifAbsent: [ nil ])) , ')' ])
		, '; quit it to manage them here'
]

{ #category : 'accessing' }
GtLWorkbenchLease >> refusalReasonAtAdmission [
	"The file is read again: a manager that lost the lease while its heartbeat was stale (a sleeping laptop) stops admitting before its next probe."

	(state = #held
		and: [ self currentHolder
				ifNil: [ false ]
				ifNotNil: [ :aHolder | (self isMine: aHolder) not ] ])
		ifTrue: [ state := #heldByAnother ].
	^ self readOnlyReason
]

{ #category : 'running' }
GtLWorkbenchLease >> release [
	state = #held ifFalse: [ ^ self ].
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
	renewal ifNotNil: [ :aProcess | aProcess terminate ].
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

	[ self release ]
		ensure: [ isBeingWithdrawn := false.
			state := #withdrawn.
			withdrawalReason := aReason ]
]

{ #category : 'accessing' }
GtLWorkbenchLease >> withdrawalReason [
	^ withdrawalReason
]
