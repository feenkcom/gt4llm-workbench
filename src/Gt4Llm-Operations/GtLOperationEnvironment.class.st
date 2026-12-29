"
I am what the operations of one image share: the host, the runner, the ids, the planners, the targets, the scheduler, the lease and the subscribers of the events.

{{gtMethod:GtLOperationEnvironment class>>#role:vmSession:host:imageIdentity:}} makes me. Every step works through my host ({{gtClass:GtLHost}}), and every location becomes a file through me ({{gtMethod:GtLOperationEnvironment>>#fileAt:}}), under the folder I name for its root; a production host resolves no root of its own. Every wait goes through my poller ({{gtClass:GtLConditionPoller}}). Admitted operations and background work run where my scheduler says: {{gtClass:GtLInlineScheduler}} unless set, {{gtClass:GtLForkingScheduler}} in the workbench. Planners are registered by kind ({{gtMethod:GtLOperationEnvironment>>#register:}}), and subscribers ({{gtMethod:GtLOperationEnvironment>>#subscribe:}}) get events as {{gtClass:GtLOperationEventAppended}} says.

Only the image that holds the lease runs operations and writes journals ({{gtMethod:GtLOperationEnvironment>>#holdsLease}}, as last noted with {{gtMethod:GtLOperationEnvironment>>#noteLease:}}; until a lease is first noted, this image is taken to hold it). Once another image holds it, what runs here stops at once without undo, and every target reads its journals again at its next use. Each time this image comes to hold it again ({{gtMethod:GtLOperationEnvironment>>#noteLeaseTaken:}}), a new tenure of my ids begins, so a plan made before is stale. At an image start, {{gtMethod:GtLOperationEnvironment>>#startNewVmSession:}} takes ids of the new VM session, forgets the lease and makes the operations of the saved image inert.
"
Class {
	#name : 'GtLOperationEnvironment',
	#superclass : 'Object',
	#instVars : [
		'host',
		'ids',
		'clock',
		'poller',
		'runner',
		'planners',
		'targets',
		'runningLimits',
		'imageIdentity',
		'lease',
		'imageRecord',
		'processTrees',
		'waitRefusal',
		'terminateTimeout',
		'scheduler',
		'announcer',
		'subscriberProblems'
	],
	#category : 'Gt4Llm-Operations-Running',
	#package : 'Gt4Llm-Operations',
	#tag : 'Running'
}

{ #category : 'examples' }
GtLOperationEnvironment class >> role: aRole vmSession: aString host: aHost [
	^ self new setIds: (GtLOperationIds role: aRole vmSession: aString) host: aHost
]

{ #category : 'instance creation' }
GtLOperationEnvironment class >> role: aRole vmSession: aString host: aHost imageIdentity: aDictionary [
	"An environment whose image process is known already (pid and start time): it never asks the host for it."

	^ self new
		setIds: (GtLOperationIds role: aRole vmSession: aString)
		host: aHost
		imageIdentity: aDictionary
]

{ #category : 'runningLimits' }
GtLOperationEnvironment >> addRunningLimit: aRunningLimit [
	runningLimits at: aRunningLimit name put: aRunningLimit
]

{ #category : 'targets' }
GtLOperationEnvironment >> addTarget: aTarget [
	targets at: aTarget id put: aTarget
]

{ #category : 'announcing' }
GtLOperationEnvironment >> announceAppended: anEvent of: anOperation [
	"In the process that appended anEvent, outside the operation's and the runner's locks; subscribe: guards each subscriber, so one that fails never changes the run."

	announcer
		announce: (GtLOperationEventAppended new
				operation: anOperation;
				event: anEvent;
				yourself)
]

{ #category : 'accessing' }
GtLOperationEnvironment >> clock: aBlock [
	clock := aBlock
]

{ #category : 'locations' }
GtLOperationEnvironment >> fileAt: aFileOrLocation [
	"The one resolution of a location: a file reference as it is, or a location through the folder I name for its root; another root is my host's to resolve (GtLHost>>#fileAt:)."

	(aFileOrLocation respondsTo: #root) ifFalse: [ ^ aFileOrLocation ].
	^ (self folderOfRoot: aFileOrLocation root)
		ifNil: [ self host fileAt: aFileOrLocation ]
		ifNotNil: [ :aFolder | self host resolve: aFileOrLocation in: aFolder ]
]

{ #category : 'locations' }
GtLOperationEnvironment >> folderOfRoot: aName [
	"The folder a root of my own names, or nil for the roots of my host: a client whose records name its own folders answers them (the workbench names its root)."

	^ nil
]

{ #category : 'processes' }
GtLOperationEnvironment >> forgetProcessTreeOf: aProcess [
	processTrees ifNil: [ ^ self ].
	processTrees removeKey: (self processTreeKeyOf: aProcess) ifAbsent: [ nil ]
]

{ #category : 'views' }
GtLOperationEnvironment >> gtOperationsFor: aView [
	<gtView>
	^ aView forward
		title: 'Operations';
		priority: 20;
		object: [ runner ];
		view: #gtOperationsFor:
]

{ #category : 'views' }
GtLOperationEnvironment >> gtPlannersFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Planners';
		question: 'Which kinds of operation can this environment plan, and which planner plans each kind?';
		priority: 15;
		items: [ planners associations asSortedCollection: [ :a :b | a key < b key ] ];
		column: 'Kind'
			text: [ :each | each key ]
			width: 160;
		column: 'Planner' text: [ :each | each value class name ];
		send: [ :each | each value ]
]

{ #category : 'views' }
GtLOperationEnvironment >> gtRunningLimitsFor: aView [
	<gtView>
	runningLimits isEmpty ifTrue: [ ^ aView empty ].
	^ aView columnedList
		title: 'Running limits';
		question: 'Which counted runningLimits limit the operations of this environment, and how many places of each are in use?';
		priority: 25;
		items: [ runningLimits values asSortedCollection: [ :a :b | a name < b name ] ];
		column: 'Running limit' text: [ :each | each name ];
		column: 'Used'
			text: [ :each | each usedCount ]
			width: 60;
		column: 'Limit'
			text: [ :each | each limit ]
			width: 60;
		column: 'Admitted'
			text: [ :each | each admitted size ]
			width: 70
]

{ #category : 'views' }
GtLOperationEnvironment >> gtSummaryFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Summary';
		question: 'Which image, VM session and lease tenure is this environment for, may it run operations, how does it run them, and does anything need attention?';
		priority: 5;
		items: [ {'Role' -> ids role.
				'VM session' -> ids vmSession.
				'Lease tenure' -> ids tenure.
				'Host' -> host.
				'Lease' -> lease.
				'Holds the lease' -> self holdsLease.
				'Runs operations' -> self scheduler.
				'Planners' -> planners size.
				'Targets' -> targets size.
				'Running limits' -> runningLimits size.
				'Subscribers' -> self subscribers size.
				'Subscriber problems' -> subscriberProblems asArray} ];
		column: 'Property'
			text: [ :each | each key ]
			width: 140;
		column: 'Value' text: [ :each | GtLViewText of: each value ];
		send: [ :each | each value ]
]

{ #category : 'views' }
GtLOperationEnvironment >> gtTargetsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Targets';
		question: 'Which targets do the operations of this environment change, and how did the last operation on each end?';
		priority: 10;
		items: [ targets values asSortedCollection: [ :a :b | a id < b id ] ];
		column: 'Target' text: [ :each | each id ];
		column: 'Last outcome' text: [ :each | each lastOutcome ifNil: [ '' ] ];
		column: 'Epoch'
			text: [ :each | each epoch ]
			width: 60
]

{ #category : 'lease' }
GtLOperationEnvironment >> holdsLease [
	"Invariant: operations run only in the lease holder. Any other noted holder, also one of this VM session with another holder id, means this image does not hold it; before the first read the image is taken to hold it, since it takes the lease at activation."

	lease isKnown ifFalse: [ ^ true ].
	lease holderVmSession = ids vmSession ifFalse: [ ^ false ].
	^ lease holderId isNil or: [ lease holderId = self leaseHolderId ]
]

{ #category : 'accessing' }
GtLOperationEnvironment >> host [
	^ host
]

{ #category : 'accessing' }
GtLOperationEnvironment >> ids [
	^ ids
]

{ #category : 'accessing' }
GtLOperationEnvironment >> imageRecord [
	"Who writes a started line: the role, the VM session, and the process (pid and start time), so another image can tell an operation that still runs here from one that was interrupted. Computed when I am made, and again when my identity or VM session changes, so the runner's mutex never asks the host."

	| anIdentity |
	imageRecord ifNotNil: [ ^ imageRecord ].
	anIdentity := imageIdentity ifNil: [ host processes ownIdentity asDictionary ].
	^ imageRecord := OrderedDictionary new
			at: 'role' put: ids role;
			at: 'vmSession' put: ids vmSession;
			at: 'pid' put: (anIdentity at: 'pid' ifAbsent: [ nil ]);
			at: 'startTime' put: (anIdentity at: 'startTime' ifAbsent: [ nil ]);
			yourself
]

{ #category : 'lease' }
GtLOperationEnvironment >> lease [
	^ lease
]

{ #category : 'lease' }
GtLOperationEnvironment >> leaseHolderId [
	"The holder id of my lease, compared with the noted one (holdsLease); the core's environments have none."

	^ nil
]

{ #category : 'problems' }
GtLOperationEnvironment >> noteError: aText of: anOperation [
	"An error of anOperation that is not its outcome, already one of its problems: a client shows it where it shows its errors; the core has no such place."

	
]

{ #category : 'lease' }
GtLOperationEnvironment >> noteLease: aLeaseReading [
	"The lease as the monitor last read it (a cached fact). Another holder, stale or not, means this image lost the lease: what runs here stops at once without undo. A changed holder makes every target restore again at its next use, and the lease that comes back after another holder begins a new tenure (GtLOperationIds>>#beginNextTenure)."

	| aPrevious wasHeld |
	aPrevious := lease.
	wasHeld := aPrevious isNil or: [ self holdsLease ].
	lease := aLeaseReading.
	(aPrevious isNil
		or: [ aPrevious isKnown not
				or: [ aPrevious holderVmSession ~= aLeaseReading holderVmSession
						or: [ aPrevious holderId ~= aLeaseReading holderId ] ] ])
		ifTrue: [ targets do: [ :each | each forgetRestore ] ].
	self holdsLease
		ifTrue: [ wasHeld ifFalse: [ ids beginNextTenure ] ]
		ifFalse: [ self runner
				stopInFlightBecause: 'this image lost the lease to ' , aLeaseReading holderText ]
]

{ #category : 'lease' }
GtLOperationEnvironment >> noteLeaseHolder: aVmSession [
	self noteLease: (GtLLeaseReading holder: aVmSession stale: false)
]

{ #category : 'lease' }
GtLOperationEnvironment >> noteLeaseTaken: aLeaseReading [
	"Each time this image comes to hold the lease other than by renewing its own lock: another image may have held it in between unnoted, so a new tenure begins (GtLOperationIds>>#beginNextTenure) and every target reads its journals again at its next use."

	| aPrevious |
	aPrevious := lease.
	lease := aLeaseReading.
	self holdsLease
		ifFalse: [ lease := aPrevious.
			^ self noteLease: aLeaseReading ].
	targets do: [ :each | each forgetRestore ].
	ids beginNextTenure
]

{ #category : 'processes' }
GtLOperationEnvironment >> noteProcessTree: theProcesses of: aProcess [
	"The members of an owned process's tree when it was signalled: once its root is gone, its children are no longer found below it, and the undo that stops the tree still waits for them and KILLs them."

	| theNoted |
	processTrees ifNil: [ processTrees := Dictionary new ].
	theNoted := processTrees at: (self processTreeKeyOf: aProcess) ifAbsentPut: [ OrderedCollection new ].
	theProcesses
		do: [ :each | 
			(theNoted anySatisfy: [ :aNoted | (self processTreeKeyOf: aNoted) = (self processTreeKeyOf: each) ])
				ifFalse: [ theNoted add: each ] ]
]

{ #category : 'processes' }
GtLOperationEnvironment >> notedProcessTreeOf: aProcess [
	^ processTrees
		ifNil: [ #() ]
		ifNotNil: [ processTrees at: (self processTreeKeyOf: aProcess) ifAbsent: [ #() ] ]
]

{ #category : 'accessing' }
GtLOperationEnvironment >> now [
	^ clock ifNil: [ DateAndTime now ] ifNotNil: [ clock value ]
]

{ #category : 'planners' }
GtLOperationEnvironment >> plannerAt: aKindKey [
	^ planners at: aKindKey ifAbsent: [ nil ]
]

{ #category : 'accessing' }
GtLOperationEnvironment >> poller [
	^ poller
]

{ #category : 'examples' }
GtLOperationEnvironment >> poller: aPoller [
	poller := aPoller
]

{ #category : 'printing' }
GtLOperationEnvironment >> printOn: aStream [
	ids ifNil: [ ^ super printOn: aStream ].
	aStream
		nextPutAll: 'Operations of ';
		nextPutAll: ids role;
		nextPutAll: ' in ';
		nextPutAll: ids vmSession
]

{ #category : 'processes' }
GtLOperationEnvironment >> processTreeKeyOf: aProcess [
	^ aProcess pid printString , '@' , aProcess startTime printString
]

{ #category : 'planners' }
GtLOperationEnvironment >> register: aPlanner [
	planners at: aPlanner kindKey put: aPlanner
]

{ #category : 'targets' }
GtLOperationEnvironment >> removeTarget: aTarget [
	"A target nothing will run on again (a deleted work session): it no longer restores at a restart or a new lease holder."

	(targets at: aTarget id ifAbsent: [ nil ]) == aTarget ifTrue: [ targets removeKey: aTarget id ]

]

{ #category : 'accessing' }
GtLOperationEnvironment >> runner [
	^ runner ifNil: [ runner := GtLOperationRunner environment: self ]
]

{ #category : 'runningLimits' }
GtLOperationEnvironment >> runningLimitAt: aName [
	^ runningLimits at: aName ifAbsent: [ nil ]
]

{ #category : 'scheduling' }
GtLOperationEnvironment >> schedule: anOperation [
	self scheduler schedule: anOperation
]

{ #category : 'scheduling' }
GtLOperationEnvironment >> scheduler [
	"Where my admitted operations and background work run (GtLOperationScheduler): in the caller (GtLInlineScheduler, the default) or each in a process of its own (GtLForkingScheduler, the workbench's)."

	^ scheduler
]

{ #category : 'scheduling' }
GtLOperationEnvironment >> scheduler: aScheduler [
	scheduler := aScheduler
]

{ #category : 'initialization' }
GtLOperationEnvironment >> setIds: anIds host: aHost [
	ids := anIds.
	host := aHost.
	poller := GtLConditionPoller new.
	planners := Dictionary new.
	targets := Dictionary new.
	announcer := Announcer new.
	subscriberProblems := OrderedCollection new.
	scheduler := GtLInlineScheduler new.
	runningLimits := Dictionary new.
	lease := GtLLeaseReading unknown.
	self register: GtLUndoPlanner new.
	self register: GtLAcceptAsIsPlanner new.
	self imageRecord
]

{ #category : 'initialization' }
GtLOperationEnvironment >> setIds: anIds host: aHost imageIdentity: aDictionary [
	imageIdentity := aDictionary.
	self setIds: anIds host: aHost
]

{ #category : 'lease' }
GtLOperationEnvironment >> startNewVmSession: aVmSession [
	"At an image start: new ids, the lease unknown, every restore forgotten; the operations of the previous VM session become inert, their processes are terminated once, and the ended ones leave the runner's ledger. The next restore reads the others back interrupted."

	self runner stopFromSnapshotBecause: 'the image was restarted from a snapshot'.
	self runner forgetEndedOperations.
	ids := ids forVmSession: aVmSession.
	imageRecord := nil.
	self imageRecord.
	lease := GtLLeaseReading unknown.
	targets do: [ :each | each forgetRestore ]
]

{ #category : 'announcing' }
GtLOperationEnvironment >> subscribe: aSubscriber [
	"aSubscriber, a block or an object that answers value:, gets every GtLOperationEventAppended of every operation of mine, in the process that appended its event; one that fails is one of my subscriber problems, and the others still get the event."

	announcer
		when: GtLOperationEventAppended
		do: [ :anAnnouncement | 
			[ aSubscriber value: anAnnouncement ]
				on: Error
				do: [ :anError | 
					subscriberProblems
						add: aSubscriber class name , ': '
								, (anError messageText asString ifEmpty: [ anError description ]).
					anError return: nil ] ]
		for: aSubscriber
]

{ #category : 'announcements' }
GtLOperationEnvironment >> subscriberProblems [
	^ subscriberProblems
]

{ #category : 'announcements' }
GtLOperationEnvironment >> subscribers [
	^ (announcer subscriptions subscriptions collect: [ :each | each subscriber ])
		asSet asArray
]

{ #category : 'targets' }
GtLOperationEnvironment >> targetAt: anId [
	^ targets at: anId ifAbsent: [ nil ]
]

{ #category : 'targets' }
GtLOperationEnvironment >> targets [
	"The targets that restore again after a restart or a new lease holder."

	^ targets values

]

{ #category : 'processes' }
GtLOperationEnvironment >> terminateTimeout [
	"How long an undo that stops a process tree waits after TERM before it KILLs what is left (rule 17): 2 seconds, unless a client or an example sets it."

	^ terminateTimeout ifNil: [ 2 seconds ]
]

{ #category : 'examples' }
GtLOperationEnvironment >> terminateTimeout: aDuration [
	terminateTimeout := aDuration
]

{ #category : 'waiting' }
GtLOperationEnvironment >> waitForTheEndsOf: theOperations within: aDuration [
	"Whether the end of each of theOperations was settled within aDuration, polled by my poller so that examples keep their fake clock. It refuses no process: GtLOperation>>#waitWithin: does that for a caller."

	^ self poller
		waitUntil: [ theOperations allSatisfy: [ :each | each isEndSettled ] ]
		timeout: aDuration
]

{ #category : 'accessing' }
GtLOperationEnvironment >> waitRefusal: aBlockOrNil [
	"aBlock answers why the active process must not block in a wait for an operation, or nil; a client with a UI gives [ GtLWaitFailed refusalInTheActiveProcess ]."
	waitRefusal := aBlockOrNil
]

{ #category : 'waiting' }
GtLOperationEnvironment >> waitRefusalOfTheActiveProcess [
	^ waitRefusal ifNotNil: [ :aBlock | aBlock value ]
]
