"
I am the only source of the ports of a workbench's work sessions, so that two creates or starts in flight never get the same port.

Choosing a free port and reserving it is one step under my mutex. A new port comes from the range of its service's kind (the settings' {{gtMethod:GtLWorkbenchSettings>>#portRangesByKind}}) and skips the workbench MCP tools' port, a port a process holds and every port a work session claims ({{gtClass:GtLPortClaim}}: bound by its image, reserved for a start, or recorded in its `session.json`, also by stopped and read-only work sessions). At Start a work session keeps its recorded ports unless another live work session reserved one or a process holds it; a typed port stays as typed, even outside its kind's range.

Validation in the UI or an MCP request never probes: it reads the claims and the ports the monitor last saw listening. I read the claims from the catalog without locking it or a work session, so my mutex is never part of a lock order. My Ports view lists the claims ({{gtMethod:GtLPortAllocator>>#claims}}) and marks a port two work sessions claim as shared.
"
Class {
	#name : 'GtLPortAllocator',
	#superclass : 'Object',
	#instVars : [
		'workbench',
		'reservations',
		'mutex'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLPortAllocator class >> workbench: aWorkbench [
	^ self new setWorkbench: aWorkbench
]

{ #category : 'allocating' }
GtLPortAllocator >> allocateServicesOf: aSpec for: aName [
	self
		critical: [ aSpec services
				do: [ :each | 
					each port ifNil: [ each port: (self nextFreePortOfKind: each kind for: aName) ].
					reservations at: each port put: aName ] ].
	self signalPorts: #allocated for: aName.
	^ aSpec
]

{ #category : 'private' }
GtLPortAllocator >> basicReleaseAllOf: aName [
	reservations := reservations reject: [ :each | each = aName ]
]

{ #category : 'testing' }
GtLPortAllocator >> canKeep: aServiceSpec for: aName [
	"At Start a recorded port stays unless another live work session reserved it or a process holds it; it stays also outside the range of its kind, where it was typed: agents and clients may know it."

	aServiceSpec port ifNil: [ ^ false ].
	^ self isFree: aServiceSpec port for: aName
]

{ #category : 'testing' }
GtLPortAllocator >> canRequest: aPort for: aName [
	"Validation: no other work session claims the port and the monitor did not see it listening at its last probe."

	^ (self isClaimed: aPort byOtherThan: aName) not
		and: [ (workbench monitor lastListeningPorts includes: aPort) not ]
]

{ #category : 'claims' }
GtLPortAllocator >> claimedPortsExcept: aName [
	^ ((self claims reject: [ :each | each workSessionName = aName ])
		collect: [ :each | each port ]) asSet
]

{ #category : 'claims' }
GtLPortAllocator >> claims [
	"Every port a work session of the catalog holds on to (running, stopped or read-only): bound by its image, reserved for a start, or recorded in its spec; and the reservations no service names any more. One claim per port and work session, sorted by port."

	^ self
		critical: [ | theClaims |
			theClaims := OrderedCollection new.
			workbench workSessions
				do: [ :aWorkSession | theClaims addAll: (self claimsOf: aWorkSession) ].
			reservations
				keysAndValuesDo: [ :aPort :aName | 
					(theClaims
						anySatisfy: [ :each | each port = aPort and: [ each workSessionName = aName ] ])
						ifFalse: [ theClaims
								add: (GtLPortClaim
										port: aPort
										kind: nil
										workSessionName: aName
										reason: #reserved) ] ].
			theClaims
				sort: [ :a :b | 
					a port < b port
						or: [ a port = b port and: [ a workSessionName <= b workSessionName ] ] ] ]
]

{ #category : 'claims' }
GtLPortAllocator >> claimsOf: aWorkSession [
	| theClaims |
	theClaims := OrderedCollection new.
	aWorkSession services
		do: [ :aService | 
			({aService boundPort.
				aService spec port} reject: [ :each | each isNil ]) asSet
				do: [ :aPort | 
					(theClaims anySatisfy: [ :each | each port = aPort ])
						ifFalse: [ theClaims
								add: (GtLPortClaim
										port: aPort
										kind: aService spec kind
										workSessionName: aWorkSession name
										reason: (self
												reasonOf: aPort
												service: aService
												in: aWorkSession)) ] ] ].
	^ theClaims
]

{ #category : 'locking' }
GtLPortAllocator >> critical: aBlock [
	"Choosing a free port and reserving it is one step: two creates or starts in flight never get the same port."

	^ mutex critical: aBlock
]

{ #category : 'printing' }
GtLPortAllocator >> describeTaken: aPort service: aServiceName [
	^ 'port ' , aPort printString , ' for ' , aServiceName , ' is taken'
		, (self takerOf: aPort)
]

{ #category : 'validating' }
GtLPortAllocator >> duplicatePortProblemsIn: aDictionary [
	^ ((aDictionary associations groupedBy: [ :each | each value ]) associations
		select: [ :each | each value size > 1 ]
		thenCollect: [ :each | 
			'port ' , each key printString , ' is typed for both '
				, (' and ' join: (each value collect: [ :anAssociation | anAssociation key ])) ])
		asArray
]

{ #category : 'gt-extensions' }
GtLPortAllocator >> gtPortsFor: aView [
	<gtView>
	| theShared |
	^ aView columnedList
		title: 'Ports';
		priority: 10;
		question: 'Which ports are claimed, by which work session, and why?';
		items: [ | theClaims |
			theClaims := self claims.
			theShared := self sharedPortsIn: theClaims.
			theClaims ];
		column: 'Port'
			text: [ :each | 
				(theShared includes: each port)
					ifTrue: [ (each port printString , ' shared') asRopedText foreground: Color red ]
					ifFalse: [ each port printString ] ]
			width: 90;
		column: 'Kind'
			text: [ :each | each kind ifNil: [ '' ] ]
			width: 60;
		column: 'Work session'
			text: [ :each | self titleOfWorkSessionNamed: each workSessionName ]
			width: 180;
		column: 'Folder'
			text: [ :each | each workSessionName ]
			width: 110;
		column: 'Claim' text: [ :each | each reasonText ]
]

{ #category : 'testing' }
GtLPortAllocator >> isClaimed: aPort byOtherThan: aName [
	"Reserved, bound or recorded by another work session of the catalog, running, stopped or read-only."

	^ (self claimedPortsExcept: aName) includes: aPort
]

{ #category : 'testing' }
GtLPortAllocator >> isFree: aPort for: aName [
	"Now, by probing: no other live work session reserved the port and no process holds it."

	^ (self isReserved: aPort byOtherThan: aName) not
		and: [ (self isHeld: aPort) not ]
]

{ #category : 'testing' }
GtLPortAllocator >> isHeld: aPort [
	"Asks the OS (a bind probe): never from the UI or MCP process."

	^ workbench system portProbe isHeld: aPort
]

{ #category : 'testing' }
GtLPortAllocator >> isReserved: aPort byOtherThan: aName [
	^ (reservations at: aPort ifAbsent: [ aName ]) ~= aName
]

{ #category : 'allocating' }
GtLPortAllocator >> keepReservationsOf: aWorkSession [
	"A work session whose image the monitor found alive keeps its ports reserved, also after a workbench image restart, which forgets every reservation: Start and the Ports view then treat it as live. The image process is checked under my mutex, so a stop or a kill that forgets it and releases the ports leaves nothing behind. A port that another work session reserved meanwhile stays theirs."

	self
		critical: [ aWorkSession imageController imageProcess
				ifNotNil: [ aWorkSession services
						do: [ :each | 
							each port
								ifNotNil: [ :aPort | reservations at: aPort ifAbsentPut: [ aWorkSession name ] ] ] ] ]
]

{ #category : 'allocating' }
GtLPortAllocator >> nextFreePortOfKind: aKind for: aName [
	"A port of the kind's range that no work session claims, not even a stopped one, that is not the workbench MCP tools' port and that no process holds."

	^ self
		critical: [ | theTaken aPort |
			theTaken := self portsNotForNewServicesOf: aName.
			aPort := (self rangeOfKind: aKind)
					detect: [ :each | (theTaken includes: each) not and: [ (self isHeld: each) not ] ]
					ifNone: [ self error: (self noFreePortTextOfKind: aKind) ].
			reservations at: aPort put: aName.
			aPort ]
]

{ #category : 'validating' }
GtLPortAllocator >> noFreePortProblemsOf: aSpec name: aName [
	| theTaken theNew |
	theTaken := (self portsNotForNewServicesOf: aName)
			addAll: workbench monitor lastListeningPorts;
			addAll: ((aSpec services collect: [ :each | each port ]) reject: [ :each | each isNil ]);
			yourself.
	theNew := (aSpec services select: [ :each | each port isNil ])
			groupedBy: [ :each | each kind ifNil: [ #other ] ].
	^ (theNew associations
		select: [ :each | 
			((self rangeOfKind: each key) count: [ :aPort | (theTaken includes: aPort) not ])
				< each value size ]
		thenCollect: [ :each | self noFreePortTextOfKind: each key ]) asArray
]

{ #category : 'printing' }
GtLPortAllocator >> noFreePortTextOfKind: aKind [
	"When the only port of the range is the workbench MCP tools' port, the remedy is a wider range."

	| aRange aRangeText |
	aRange := workbench settings portRangeForKind: aKind.
	aRangeText := workbench settings portRangeTextOfKind: aKind.
	(aRange first = aRange last
		and: [ aRange first = workbench settings workbenchMcpToolsPortOrDefault ])
		ifTrue: [ ^ 'no free ' , (aKind ifNil: [ #other ]) asString , ' port in ' , aRangeText
				, ': its only port is the workbench MCP tools'' port; widen the range in Settings to two ports at least' ].
	^ 'no free ' , (aKind ifNil: [ #other ]) asString , ' port in ' , aRangeText
		, ': delete the work sessions you no longer need, or widen the range in Settings'
]

{ #category : 'ports' }
GtLPortAllocator >> portPlanFor: aName [
	"What an agent image may bind when its requested port is taken: the ranges of the current settings, avoiding the ports in them that other work sessions or the workbench MCP tools claim."

	| theRangePorts theAvoided |
	theRangePorts := (workbench settings portPlanAvoiding: #()) portsOfAllRanges.
	theAvoided := (self claimedPortsExcept: aName)
			add: workbench settings workbenchMcpToolsPortOrDefault;
			yourself.
	^ workbench settings
		portPlanAvoiding: (theAvoided select: [ :each | theRangePorts includes: each ]) asSortedCollection
				asArray
]

{ #category : 'allocating' }
GtLPortAllocator >> portsNotForNewServicesOf: aName [
	"The ports a new service of aName is never given: those another work session claims, every reservation (one of aName's other services may hold it) and the workbench MCP tools' port."

	^ (self claimedPortsExcept: aName)
		addAll: reservations keys;
		add: workbench settings workbenchMcpToolsPortOrDefault;
		yourself
]

{ #category : 'private' }
GtLPortAllocator >> portsReservedFor: aName [
	^ (reservations keys select: [ :each | (reservations at: each) = aName ])
		asSortedCollection asArray
]

{ #category : 'ports' }
GtLPortAllocator >> portsToProbe [
	"Every port of the ranges, and the claimed ports outside them (such as a port typed outside them)."

	^ ((workbench settings portPlanAvoiding: #()) portsOfAllRanges
		addAll: (self claims collect: [ :each | each port ]);
		yourself) asSortedCollection asArray
]

{ #category : 'allocating' }
GtLPortAllocator >> probeProblemsForServicesOf: aSpec for: aName [
	"Called inside the Create operation: its explicit ports are probed in the operation's process."

	^ self
		critical: [ (aSpec services
				select: [ :each | each port notNil and: [ (self isFree: each port for: aName) not ] ])
				collect: [ :each | self describeTaken: each port service: each name ] ]
]

{ #category : 'validating' }
GtLPortAllocator >> problemsForExplicitPorts: aDictionary name: aName [
	"Validation runs in the UI or MCP process: it reads the claims and the ports the monitor last saw listening and never probes. The Create operation probes the explicit ports in its first step."

	^ self
		critical: [ (self duplicatePortProblemsIn: aDictionary)
				, ((aDictionary associations
						reject: [ :each | self canRequest: each value for: aName ])
						collect: [ :each | self describeTaken: each value service: each key ]) ]
]

{ #category : 'validating' }
GtLPortAllocator >> problemsForPortsOf: aSpec name: aName [
	"Validation, by the claims and the ports the monitor last saw listening; it never probes. Each kind of service whose port the workbench chooses needs a free port in its range."

	^ self critical: [ (self noFreePortProblemsOf: aSpec name: aName) asArray ]
]

{ #category : 'accessing' }
GtLPortAllocator >> rangeOfKind: aKind [
	^ (workbench settings portPlanAvoiding: #()) portsOfKind: aKind
]

{ #category : 'allocating' }
GtLPortAllocator >> reallocateServicesOf: aSpec for: aName [
	"The ports that stay are reserved first, so a new port never duplicates one of them. A stopped work session's claim never moves a recorded port: of two stopped work sessions that recorded one port, the first to start keeps it and the next one moves while the first runs."

	self
		critical: [ | theMoving |
			self basicReleaseAllOf: aName.
			theMoving := aSpec services reject: [ :each | self canKeep: each for: aName ].
			(aSpec services copyWithoutAll: theMoving)
				do: [ :each | reservations at: each port put: aName ].
			theMoving
				do: [ :each | each port: (self nextFreePortOfKind: each kind for: aName) ] ].
	self
		signalPorts: #released
		for: aName
		ports: #().
	self signalPorts: #reallocated for: aName.
	^ aSpec
]

{ #category : 'claims' }
GtLPortAllocator >> reasonOf: aPort service: aService in: aWorkSession [
	aService boundPort = aPort ifTrue: [ ^ #bound ].
	(reservations at: aPort ifAbsent: [ nil ]) = aWorkSession name
		ifTrue: [ ^ #reserved ].
	^ #recorded
]

{ #category : 'allocating' }
GtLPortAllocator >> releaseAllOf: aName [
	self critical: [ self basicReleaseAllOf: aName ].
	self
		signalPorts: #released
		for: aName
		ports: #()
]

{ #category : 'accessing' }
GtLPortAllocator >> reservations [
	^ self critical: [ reservations copy ]
]

{ #category : 'allocating' }
GtLPortAllocator >> reserve: aPort for: aName [
	self critical: [ reservations at: aPort put: aName ].
	self signalPorts: #reserved for: aName
]

{ #category : 'initialization' }
GtLPortAllocator >> setWorkbench: aWorkbench [
	workbench := aWorkbench.
	reservations := Dictionary new.
	mutex := Mutex new
]

{ #category : 'claims' }
GtLPortAllocator >> sharedPortsIn: theClaims [
	"Ports that more than one work session claims, such as the recorded ports of older stopped sessions."

	^ ((theClaims groupedBy: [ :each | each port ])
		select: [ :each | (each collect: [ :aClaim | aClaim workSessionName ]) asSet size > 1 ])
		keys asSet
]

{ #category : 'signals' }
GtLPortAllocator >> signalPorts: anEventName for: aName [
	self
		signalPorts: anEventName
		for: aName
		ports: (self critical: [ self portsReservedFor: aName ])
]

{ #category : 'signals' }
GtLPortAllocator >> signalPorts: anEventName for: aName ports: thePorts [
	"The ports reserved for aName after the change, by port. Signalled outside my mutex: a slow logger never holds up the ports of the other work sessions."

	workbench beaconLog
		emit: (GtLPortSignal
				key: 'ports'
				event: anEventName asString
				data: (Dictionary new
						at: 'workSession' put: aName asString;
						at: 'ports' put: thePorts;
						yourself))
]

{ #category : 'printing' }
GtLPortAllocator >> takerOf: aPort [
	(reservations includesKey: aPort)
		ifTrue: [ ^ ' by ' , (reservations at: aPort) ].
	^ self claims
		detect: [ :each | each port = aPort ]
		ifFound: [ :aClaim | ' by ' , aClaim workSessionName , ' (' , aClaim reasonText , ')' ]
		ifNone: [ ' by another process' ]
]

{ #category : 'accessing' }
GtLPortAllocator >> titleOfWorkSessionNamed: aName [
	"The title the user knows a work session by; the name of a claim no work session of the catalog has any more."

	^ workbench workSessions
		detect: [ :each | each name = aName ]
		ifFound: [ :aWorkSession | aWorkSession title ]
		ifNone: [ aName ]
]
