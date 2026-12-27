"
I am what the operations of one image share: the host, the runner, the ids, the planners, the targets and the observers.

{{gtMethod:GtLOperationEnvironment class>>#role:vmSession:host:}} makes me for a role of image and its VM session. I hold:
- the host ({{gtClass:GtLHost}}) every step works through, and the one resolution of a location to a file ({{gtMethod:GtLOperationEnvironment>>#fileAt:}}): the folder a root of mine names ({{gtMethod:GtLOperationEnvironment>>#folderOfRoot:}}, which a consumer answers), else the host's named roots;
- the one {{gtClass:GtLOperationRunner}}, the {{gtClass:GtLOperationIds}}, the clock and the {{gtClass:GtLWaiter}};
- the planners by kind ({{gtMethod:GtLOperationEnvironment>>#register:}}; the Undo and Accept as is planners are there from the start), the targets by id, the capacities ({{gtClass:GtLCapacity}}) and the observers ({{gtClass:GtLOperationObserver}});
- the lease last noted ({{gtMethod:GtLOperationEnvironment>>#noteLease:}}, a {{gtClass:GtLLeaseFact}}): only the image that holds it runs operations and writes journals ({{gtMethod:GtLOperationEnvironment>>#holdsLease}}); once another holds it, what runs here stops at once without undo, and every target reads its journals again at its next use.

By default an operation runs in the process that submits it, as examples want; after {{gtMethod:GtLOperationEnvironment>>#beForking}} each runs in a process of its own at my priority, 20 unless set ({{gtMethod:GtLOperationEnvironment>>#priority:}}), below the servers that answer clients and the UI. At an image start {{gtMethod:GtLOperationEnvironment>>#startNewVmSession:}} takes ids of the new VM session, forgets the lease and makes the operations of the saved image inert. A checker can give the processes I fork an error handler ({{gtMethod:GtLOperationEnvironment>>#processErrorHandler:}}), so an error at the bottom of one is a finding, not a quit of a headless image.
"
Class {
	#name : 'GtLOperationEnvironment',
	#superclass : 'Object',
	#instVars : [
		'host',
		'ids',
		'clock',
		'waiter',
		'runner',
		'planners',
		'targets',
		'observers',
		'observerProblems',
		'priority',
		'forksOperations',
		'capacities',
		'imageIdentity',
		'lease',
		'imageRecord',
		'processErrorHandler',
		'processTrees',
		'waitRefusal',
		'terminateTimeout'
	],
	#category : 'Gt4Llm-Operations-Running',
	#package : 'Gt4Llm-Operations',
	#tag : 'Running'
}

{ #category : 'instance creation' }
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

{ #category : 'capacities' }
GtLOperationEnvironment >> addCapacity: aCapacity [
	capacities at: aCapacity name put: aCapacity
]

{ #category : 'observers' }
GtLOperationEnvironment >> addObserver: anObserver [
	observers add: anObserver
]

{ #category : 'targets' }
GtLOperationEnvironment >> addTarget: aTarget [
	targets at: aTarget id put: aTarget
]

{ #category : 'accessing' }
GtLOperationEnvironment >> beForking [
	forksOperations := true
]

{ #category : 'capacities' }
GtLOperationEnvironment >> capacityAt: aName [
	^ capacities at: aName ifAbsent: [ nil ]
]

{ #category : 'accessing' }
GtLOperationEnvironment >> clock: aBlock [
	clock := aBlock
]

{ #category : 'locations' }
GtLOperationEnvironment >> fileAt: aFileOrLocation [
	"The one resolution of a location: a file reference as it is, or a location through the folder I name for its root (folderOfRoot:), else through my host's named roots (GtLHost>>#resolve:in:). Steps hand their host what I resolved (GtLOperationStep>>#fileAt:)."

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

{ #category : 'scheduling' }
GtLOperationEnvironment >> fork: aBlock at: aPriority named: aName [
	| aProcess |
	aProcess := aBlock newProcess.
	aProcess
		priority: aPriority;
		name: aName.
	processErrorHandler ifNotNil: [ :aHandler | aProcess errorHandler: aHandler ].
	^ aProcess resume
]

{ #category : 'views' }
GtLOperationEnvironment >> gtCapacitiesFor: aView [
	<gtView>
	capacities isEmpty ifTrue: [ ^ aView empty ].
	^ aView columnedList
		title: 'Capacities';
		question: 'Which counted capacities limit the operations of this environment, and how many places of each are in use?';
		priority: 25;
		items: [ capacities values asSortedCollection: [ :a :b | a name < b name ] ];
		column: 'Capacity' text: [ :each | each name ];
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
GtLOperationEnvironment >> gtSummaryFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Summary';
		question: 'Which image and VM session is this environment for, may it run operations, how does it run them, and does anything need attention?';
		priority: 5;
		items: [ {'Role' -> ids role.
				'VM session' -> ids vmSession.
				'Host' -> host.
				'Lease' -> lease.
				'Holds the lease' -> self holdsLease.
				'Runs operations'
					-> (forksOperations
							ifTrue: [ 'each in a process of its own, at priority ' , priority printString ]
							ifFalse: [ 'in the process that submits them' ]).
				'Planners' -> planners size.
				'Targets' -> targets size.
				'Capacities' -> capacities size.
				'Observers' -> observers size.
				'Observer problems' -> observerProblems asArray} ];
		column: 'Property'
			text: [ :each | each key ]
			width: 140;
		column: 'Value' text: [ :each | GtLOperation displayTextOf: each value ];
		send: [ :each | each value ]
]

{ #category : 'views' }
GtLOperationEnvironment >> gtTargetsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Targets';
		question: 'Which targets do the operations of this environment change, how did the last operation on each end, and which resources does each stand for?';
		priority: 10;
		items: [ targets values asSortedCollection: [ :a :b | a id < b id ] ];
		column: 'Target' text: [ :each | each id ];
		column: 'Last outcome' text: [ :each | each lastOutcome ifNil: [ '' ] ];
		column: 'Epoch'
			text: [ :each | each epoch ]
			width: 60;
		column: 'Resources'
			text: [ :each | ', ' join: (each resources ifNil: [ #() ]) ]
]

{ #category : 'lease' }
GtLOperationEnvironment >> holdsLease [
	"Invariant: operations run only in the lease holder. Any other noted holder, stale or not, means this image does not hold it: another VM session, or in this VM session another holder id than mine (leaseHolderId), such as a second workbench object on my root that took my stale lease over. Before the first read (unknown) the image is taken to hold it: an image takes the lease at activation, before its runner admits anything."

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
	anIdentity := imageIdentity ifNil: [ host currentProcessIdentity ].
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

{ #category : 'lease' }
GtLOperationEnvironment >> noteLease: aLeaseFact [
	"Told by the monitor after it read the lease (a cached fact). When the holder changed, every target restores again at its next use, since another image may have written its journals meanwhile. Any other holder, stale or not, means this image lost the lease: what runs here stops at once without undo (the new holder owns it), since its journal lines are no longer this image's to write."

	| aPrevious |
	aPrevious := lease.
	lease := aLeaseFact.
	(aPrevious isNil
		or: [ aPrevious isKnown not
				or: [ aPrevious holderVmSession ~= aLeaseFact holderVmSession
						or: [ aPrevious holderId ~= aLeaseFact holderId ] ] ])
		ifTrue: [ targets do: [ :each | each forgetRestore ] ].
	self holdsLease
		ifFalse: [ self runner stopInFlightBecause: 'this image lost the lease to ' , aLeaseFact holderText ]
]

{ #category : 'lease' }
GtLOperationEnvironment >> noteLeaseHolder: aVmSession [
	self noteLease: (GtLLeaseFact holder: aVmSession stale: false)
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

{ #category : 'observers' }
GtLOperationEnvironment >> notify: anOperation appended: anEvent [
	"Observers are optional: a failing one is recorded and never changes the run."

	observers
		do: [ :each | 
			[ each operation: anOperation appended: anEvent ]
				on: Error
				do: [ :anError | 
					observerProblems add: each class name , ': ' , anError messageText.
					anError return: nil ] ]
]

{ #category : 'accessing' }
GtLOperationEnvironment >> now [
	^ clock ifNil: [ DateAndTime now ] ifNotNil: [ clock value ]
]

{ #category : 'accessing' }
GtLOperationEnvironment >> observerProblems [
	^ observerProblems
]

{ #category : 'accessing' }
GtLOperationEnvironment >> observers [
	^ observers
]

{ #category : 'planners' }
GtLOperationEnvironment >> plannerAt: aKindKey [
	^ planners at: aKindKey ifAbsent: [ nil ]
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

{ #category : 'accessing' }
GtLOperationEnvironment >> priority [
	^ priority
]

{ #category : 'accessing' }
GtLOperationEnvironment >> priority: anInteger [
	priority := anInteger
]

{ #category : 'scheduling' }
GtLOperationEnvironment >> processErrorHandler: anObject [
	"anObject gets handleError: for an error that reaches the bottom of a process I fork (Process>>errorHandler:)."

	processErrorHandler := anObject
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

{ #category : 'targets' }
GtLOperationEnvironment >> renameTarget: aTarget to: aString [
	"Asked by my runner (GtLOperationRunner>>#renameTarget:to:): a target I hold stays mine under its new id."

	| isMine |
	isMine := (targets at: aTarget id ifAbsent: [ nil ]) == aTarget.
	isMine ifTrue: [ targets removeKey: aTarget id ].
	aTarget basicRenameTo: aString.
	isMine ifTrue: [ targets at: aString put: aTarget ]

]

{ #category : 'accessing' }
GtLOperationEnvironment >> runner [
	^ runner ifNil: [ runner := GtLOperationRunner environment: self ]
]

{ #category : 'scheduling' }
GtLOperationEnvironment >> schedule: anOperation [
	forksOperations
		ifFalse: [ ^ anOperation run ].
	self fork: [ anOperation run ] at: priority named: 'Operation ' , anOperation id , ' ' , anOperation label
]

{ #category : 'initialization' }
GtLOperationEnvironment >> setIds: anIds host: aHost [
	ids := anIds.
	host := aHost.
	waiter := GtLWaiter new.
	planners := Dictionary new.
	targets := Dictionary new.
	observers := OrderedCollection new.
	observerProblems := OrderedCollection new.
	priority := 20.
	forksOperations := false.
	capacities := Dictionary new.
	lease := GtLLeaseFact unknown.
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
	"At image start, also of an image saved while operations ran, I take new ids for the new VM session, note the lease as unknown and forget every restore; every operation of the previous VM session becomes inert and its process is terminated (once), so it writes nothing more, and the ended ones leave the runner's ledger (GtLOperationRunner>>#forgetEndedOperations). The journals then say what happened: the next restore reads those operations back as interrupted."

	self runner stopFromSnapshotBecause: 'the image was restarted from a snapshot'.
	self runner forgetEndedOperations.
	ids := ids forVmSession: aVmSession.
	imageRecord := nil.
	self imageRecord.
	lease := GtLLeaseFact unknown.
	targets do: [ :each | each forgetRestore ]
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

{ #category : 'processes' }
GtLOperationEnvironment >> terminateTimeout: aDuration [
	terminateTimeout := aDuration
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

{ #category : 'accessing' }
GtLOperationEnvironment >> waiter [
	^ waiter
]

{ #category : 'accessing' }
GtLOperationEnvironment >> waiter: aWaiter [
	waiter := aWaiter
]
