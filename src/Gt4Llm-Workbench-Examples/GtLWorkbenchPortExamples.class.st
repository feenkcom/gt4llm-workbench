"
I test the ports of work sessions: where each port comes from, which ports a work session keeps, and when a port is refused.

Everything runs on memory workbenches with the fake processes and port probe; the port allocator ({{gtClass:GtLPortAllocator}}) is the only source of ports. The examples cover:
- each service takes its port from the range of its kind, and the monitor probes every range ({{gtMethod:GtLWorkbenchPortExamples>>#servicePortsComeFromTheRangeOfTheirKind}})
- the workbench MCP tools' port is never given to a work session ({{gtMethod:GtLWorkbenchPortExamples>>#workbenchMcpToolsPortIsNeverGivenToASession}})
- a new work session skips the ports a stopped one recorded, the stopped one keeps them at Start, and Delete frees them ({{gtMethod:GtLWorkbenchPortExamples>>#deletedWorkSessionFreesItsPorts}})
- a typed control port stays where it is typed
- validation refuses a typed port a stopped work session recorded, two services with the same port and an MCP range whose only port is the workbench MCP tools' port
- validation refuses a request when no port is free and names the remedy, and a Create whose last free port was taken after validation leaves no folder ({{gtMethod:GtLWorkbenchPortExamples>>#noFreePortIsAValidationProblemThatNamesTheRemedy}})
- Reserve ports writes the port plan of the current settings into `session.json`: the ranges and the claimed ports that the image's bind fallback avoids ({{gtMethod:GtLWorkbenchPortExamples>>#reservePortsWritesThePortPlanOfTheCurrentSettings}})
- after a restart of the workbench image, a running image keeps its ports reserved and a stopped session sharing ports with a running one is no Conflict ({{gtMethod:GtLWorkbenchPortExamples>>#runningImageKeepsItsPortsReservedAfterARestart}})
- ports two stopped sessions recorded are shared until the first one starts, and the next one, started while the first runs, moves

{{gtExample:GtLWorkbenchPortExamples>>#sharedPortOfStoppedSessionsIsKeptByTheFirstToStart|codeExpanded=false|previewExpanded=true|previewHeight=200}}
"
Class {
	#name : 'GtLWorkbenchPortExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Model',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Model'
}

{ #category : 'fixtures' }
GtLWorkbenchPortExamples >> createIn: aWorkbench title: aTitle [
	| aRequest anOperation |
	aRequest := (GtLWorkbenchExamples new requestIn: aWorkbench)
			title: aTitle;
			yourself.
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	^ anOperation workSession
]

{ #category : 'examples' }
GtLWorkbenchPortExamples >> createThatFindsNoFreePortLeavesNoFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.12 a Create whose last free port was taken after validation (a process holds it) fails without leaving anything: no session folder, no reservation, no row'>
	| aWorkbench aCreate |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench settings at: #mcpPortRange put: #(8300 8301).
	aWorkbench system host processes holdPortByForeignProcess: 8300.
	aCreate := aWorkbench create: (GtLWorkbenchExamples new requestIn: aWorkbench).
	self assert: aCreate isFailed.
	self
		assert: (aCreate summary includesSubstring: 'no free mcp port in 8300-8301').
	self
		assert: (aWorkbench layout sessionsDirectory exists not
				or: [ aWorkbench layout sessionsDirectory children isEmpty ]).
	self assert: aWorkbench portAllocator reservations isEmpty.
	self assert: aWorkbench workSessions isEmpty.
	^ aCreate
]

{ #category : 'examples' }
GtLWorkbenchPortExamples >> deletedWorkSessionFreesItsPorts [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.12 Delete frees the ports of a work session: nothing claims them any more and the next Create takes them again'>
	| aFirst aWorkbench aNext |
	aFirst := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aFirst workbench.
	self
		assert: (aWorkbench portAllocator claims collect: [ :each | each port ]) asArray
		equals: #(8300 9300).
	self assert: aFirst deleteWithAgentFolder isDone.
	self assert: aWorkbench portAllocator claims isEmpty.
	aNext := self createIn: aWorkbench title: 'After the delete'.
	self assert: (self portsOf: aNext) equals: #(8300 9300).
	^ aNext
]

{ #category : 'examples' }
GtLWorkbenchPortExamples >> explicitPortRecordedByAStoppedWorkSessionIsRefused [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.12 a port typed into a new request that a stopped work session recorded is a validation problem that names the work session; Create is refused'>
	| aFirst aRequest theProblems |
	aFirst := GtLWorkbenchExamples new stoppedWorkSession.
	aRequest := GtLWorkbenchExamples new requestIn: aFirst workbench.
	aRequest port: 9300 forService: 'control'.
	theProblems := aRequest validate.
	self
		assert: (theProblems collect: [ :each | each text ]) asArray
		equals: {'port 9300 for control is taken by ' , aFirst name
					, ' (recorded in its session.json)'}.
	self assert: (aFirst workbench create: aRequest) isRefused.
	aRequest port: 9310 forService: 'control'.
	self assert: aRequest validate isEmpty.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchPortExamples >> mcpRangeOfOnlyTheWorkbenchMcpToolsPortIsRefused [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.12 an MCP range whose only port is the workbench MCP tools'' port leaves none for the work sessions: Settings refuse it with the reason, and a range a script sets makes validation say so; with the workbench MCP tools'' port outside it, one port is enough'>
	| aWorkbench aRequest |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	self
		assert: (aWorkbench changeSettingAt: #mcpPortRange to: '8632-8632')
		equals: 'MCP ports of the work sessions: 8632-8632 leaves no port for the work sessions: its only port is the workbench MCP tools'' port; give the range two ports at least, or set the workbench MCP tools'' port outside it'.
	self assert: aWorkbench settings mcpPortRange equals: #(8300 8349).
	aWorkbench settings at: #mcpPortRange put: #(8632 8632).
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	self
		assert: (aRequest validate collect: [ :each | each text ]) asArray
		equals: #('no free mcp port in 8632-8632: its only port is the workbench MCP tools'' port; widen the range in Settings to two ports at least').
	aWorkbench settings at: #mcpPortRange put: #(8300 8349).
	self
		assert: (aWorkbench changeSettingAt: #workbenchMcpToolsPort to: '8700') isNil.
	self assert: (aWorkbench changeSettingAt: #mcpPortRange to: '8632-8632') isNil.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	self
		assert: aRequest validate isEmpty
		description: [ aRequest validate printString ].
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchPortExamples >> monitorProbesEveryPortRange [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.12 the monitor probes every port of the three ranges and the claimed ports outside them, such as a typed control port, so request validation knows them all'>
	| aWorkSession aProbe |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	GtLWorkbenchExamples new record: #(8300 8401) in: aWorkSession.
	aProbe := aWorkSession system portProbe.
	aProbe connections removeAll.
	aWorkSession workbench monitor probePortRange.
	self
		assert: aProbe connections asSet
		equals: ((8300 to: 8349) , (9300 to: 9349) , (9400 to: 9449) , #(8401)) asSet.
	self assert: aProbe connections size equals: aProbe connections asSet size.
	^ aProbe
]

{ #category : 'examples' }
GtLWorkbenchPortExamples >> newWorkSessionSkipsThePortsOfAStoppedOne [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.12 a new work session takes no port that a stopped work session recorded: the second Create gets the next MCP and control ports, and the stopped one keeps its own in its session.json'>
	| aFirst aSecond |
	aFirst := GtLWorkbenchExamples new stoppedWorkSession.
	self assert: (self portsOf: aFirst) equals: #(8300 9300).
	self assert: aFirst workbench portAllocator reservations isEmpty.
	aSecond := self createIn: aFirst workbench title: 'Second'.
	self assert: (self portsOf: aSecond) equals: #(8301 9301).
	self assert: (self portsOf: aFirst) equals: #(8300 9300).
	self assert: (GtLWorkbenchExamples new recordedPortsOf: aFirst) equals: #(8300 9300).
	^ aSecond
]

{ #category : 'examples' }
GtLWorkbenchPortExamples >> noFreePortIsAValidationProblemThatNamesTheRemedy [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.12 when every port of a kind is claimed, also by stopped work sessions, validation says so and names the remedy: delete work sessions or widen the range in Settings'>
	| aWorkbench aRequest |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench settings at: #mcpPortRange put: #(8300 8302).
	self stop: (self createIn: aWorkbench title: 'One').
	self stop: (self createIn: aWorkbench title: 'Two').
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	self
		assert: (aRequest validate collect: [ :each | each text ]) asArray
		equals: #('no free mcp port in 8300-8302: delete the work sessions you no longer need, or widen the range in Settings').
	self assert: (aWorkbench create: aRequest) isRefused.
	self
		assert: (aWorkbench portAllocator noFreePortTextOfKind: nil)
		equals: 'no free other port in 9400-9449: delete the work sessions you no longer need, or widen the range in Settings'.
	^ aRequest
]

{ #category : 'fixtures' }
GtLWorkbenchPortExamples >> portsOf: aWorkSession [
	^ (aWorkSession services collect: [ :each | each port ]) asArray
]

{ #category : 'examples' }
GtLWorkbenchPortExamples >> reservePortsWritesThePortPlanOfTheCurrentSettings [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.12 Reserve ports writes the descriptor''s portPlan from the current settings: the range of each kind and the ports in them that other work sessions or the workbench MCP tools claim, which the image''s bind fallback avoids; a settings change counts from the next start'>
	| aSecond aFirst aPlan |
	aSecond := self newWorkSessionSkipsThePortsOfAStoppedOne.
	aFirst := aSecond workbench workSessions detect: [ :each | each ~~ aSecond ].
	aFirst workbench settings at: #otherPortRange put: #(9500 9549).
	self startImageOf: aFirst.
	aPlan := (GtLWorkSessionDescriptor readFromDirectory: aFirst directory)
			portPlan.
	self assert: (aPlan rangeForKind: #mcp) equals: #(8300 8349).
	self assert: (aPlan rangeForKind: #control) equals: #(9300 9349).
	self assert: (aPlan rangeForKind: #other) equals: #(9500 9549).
	self assert: aPlan avoid equals: #(8301 8349 9301).
	self
		assert: ((aPlan candidatePortsForKind: #mcp) first: 2)
		equals: #(8300 8302).
	self
		assert: aFirst descriptorFile descriptor portPlan avoid
		equals: #(8301 8349 9301).
	^ aPlan
]

{ #category : 'fixtures' }
GtLWorkbenchPortExamples >> restartedWorkbenchImageOfARunningAndAStoppedSessionSharingPorts [
	"Two work sessions recorded 8300 and 9300, as a copied session folder or a session.json edited by hand leaves them; the first one's image runs while the workbench image restarts, as the default quit policy leaves it."

	| aFirst aSecond aWorkbench |
	aFirst := GtLWorkbenchExamples new stoppedWorkSession.
	aSecond := self stop: (self createIn: aFirst workbench title: 'Second').
	GtLWorkbenchExamples new record: #(8300 9300) in: aSecond.
	self startImageOf: aFirst.
	self assert: (self portsOf: aFirst) equals: #(8300 9300).
	aWorkbench := GtLWorkbench
			root: aFirst workbench layout root
			system: aFirst system.
	aWorkbench lepiterDatabase: LeDatabase new.
	aWorkbench catalog scan.
	self assert: aWorkbench workSessions size equals: 2.
	self assert: aWorkbench portAllocator reservations isEmpty.
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchPortExamples >> runningImageKeepsItsPortsReservedAfterARestart [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.12 after a workbench image restart, a work session whose own image the monitor finds alive gets its ports reserved again, so Start and the Ports view treat it as live; its Stop frees them, also from a probe that saw the image alive just before'>
	| aWorkbench aFirst anAllocator |
	aWorkbench := self
			restartedWorkbenchImageOfARunningAndAStoppedSessionSharingPorts.
	anAllocator := aWorkbench portAllocator.
	aFirst := aWorkbench workSessions
			detect: [ :each | each imageController imageProcess notNil ].
	aWorkbench monitor probe: aFirst.
	self
		assert: (anAllocator reservations associations
				asSortedCollection: [ :a :b | a key < b key ]) asArray
		equals: {8300 -> aFirst name.
				9300 -> aFirst name}.
	self
		assert: ((anAllocator claims select: [ :each | each workSessionName = aFirst name ])
				collect: [ :each | each reason ]) asArray
		equals: #(#reserved #reserved).
	self assert: aFirst stopImage isDone.
	aWorkbench monitor probe: aFirst.
	self assert: anAllocator reservations isEmpty.
	anAllocator keepReservationsOf: aFirst.
	self assert: anAllocator reservations isEmpty.
	^ anAllocator
]

{ #category : 'examples' }
GtLWorkbenchPortExamples >> servicePortsComeFromTheRangeOfTheirKind [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.12 each service takes its port from the range of its kind: MCP from 8300-8349, control from 9300-9349, any other kind (such as a client''s daemon) from 9400-9449'>
	| aWorkSession |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkSession spec lifecycleHooks: {GtLExampleDaemonHook new}.
	self startImageOf: aWorkSession.
	self
		assert: (aWorkSession services collect: [ :each | each spec kind -> each port ]) asArray
		equals: {#mcp -> 8300.
				#control -> 9300.
				#other -> 9400}.
	self
		assert: (aWorkSession workbench settings portRangeForKind: #daemon)
		equals: #(9400 9449).
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchPortExamples >> sharedPortOfStoppedSessionsIsKeptByTheFirstToStart [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.12 two stopped work sessions that recorded the same ports (a copied session folder, or a session.json edited by hand): the allocator names the ports shared (the Ports view shows them in red); the first to start keeps them, and the next one, started while the first runs, moves to ports no work session claims'>
	| aSecond aFirst anAllocator |
	aSecond := self stop: self newWorkSessionSkipsThePortsOfAStoppedOne.
	aFirst := aSecond workbench workSessions detect: [ :each | each ~~ aSecond ].
	anAllocator := aFirst workbench portAllocator.
	GtLWorkbenchExamples new record: #(8300 9300) in: aSecond.
	self
		assert: (anAllocator claims
				collect: [ :each | each port printString , ' ' , each workSessionName , ' ' , each reason ])
				asArray
		equals: {'8300 ' , aFirst name , ' recorded'.
				'8300 ' , aSecond name , ' recorded'.
				'9300 ' , aFirst name , ' recorded'.
				'9300 ' , aSecond name , ' recorded'}.
	self
		assert: (anAllocator sharedPortsIn: anAllocator claims)
		equals: #(8300 9300) asSet.
	self startImageOf: aFirst.
	self assert: (self portsOf: aFirst) equals: #(8300 9300).
	self startImageOf: aSecond.
	self assert: (self portsOf: aSecond) equals: #(8301 9301).
	self
		assert: (GtLWorkbenchExamples new recordedPortsOf: aSecond)
		equals: #(8301 9301).
	self assert: (anAllocator sharedPortsIn: anAllocator claims) isEmpty.
	^ anAllocator
]

{ #category : 'fixtures' }
GtLWorkbenchPortExamples >> startImageOf: aWorkSession [
	| aStart |
	aStart := aWorkSession startImage.
	self assert: aStart isDone description: [ aStart summary ].
	^ aStart
]

{ #category : 'fixtures' }
GtLWorkbenchPortExamples >> stop: aWorkSession [
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession stopImage isDone.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchPortExamples >> stoppedSessionSharingPortsWithARunningOneIsNoConflictAfterARestart [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.12 after a workbench image restart, a stopped work session whose recorded ports are held while another work session claims them is Stopped, not Conflict: Conflict means a process outside the workbench holds a port. Its Start moves the held ports'>
	| aWorkbench aSecond |
	aWorkbench := self
			restartedWorkbenchImageOfARunningAndAStoppedSessionSharingPorts.
	aSecond := self workSessionTitled: 'Second' in: aWorkbench.
	aWorkbench monitor probe: aSecond.
	self assert: aSecond latestProbe listeningPorts asArray equals: #(8300 9300).
	self assert: aSecond latestProbe foreignPorts isEmpty.
	self assert: aSecond status state equals: GtLWorkSessionState stopped.
	self startImageOf: aSecond.
	self assert: (self portsOf: aSecond) equals: #(8301 9301).
	^ aSecond
]

{ #category : 'examples' }
GtLWorkbenchPortExamples >> stoppedWorkSessionKeepsItsPortsAtStart [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.12 a stopped work session keeps its recorded ports at Start, also after a newer work session was created and runs'>
	| aSecond aFirst |
	aSecond := self newWorkSessionSkipsThePortsOfAStoppedOne.
	aFirst := aSecond workbench workSessions detect: [ :each | each ~~ aSecond ].
	self startImageOf: aFirst.
	self assert: (self portsOf: aFirst) equals: #(8300 9300).
	self assert: (GtLWorkbenchExamples new recordedPortsOf: aFirst) equals: #(8300 9300).
	self assert: (self portsOf: aSecond) equals: #(8301 9301).
	^ aFirst
]

{ #category : 'examples' }
GtLWorkbenchPortExamples >> twoServicesOfARequestCannotHaveTheSamePort [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.12 two services of one request with the same typed port are a validation problem'>
	| aRequest |
	aRequest := GtLWorkbenchExamples new
			requestIn: GtLWorkbenchExamples new memoryWorkbench.
	aRequest
		port: 9310 forService: 'mcp';
		port: 9310 forService: 'control'.
	self
		assert: (aRequest validate collect: [ :each | each text ]) asArray
		equals: #('port 9310 is typed for both mcp and control').
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchPortExamples >> typedControlPortStaysWhereItIsTyped [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.12 a typed control port is valid and stays where it is typed at every start, also outside the control range, in the MCP range too'>
	| aWorkbench aRequest aWorkSession |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest port: 8310 forService: 'control'.
	self assert: aRequest validate isEmpty.
	aWorkSession := (aWorkbench create: aRequest) workSession.
	self assert: (self portsOf: aWorkSession) equals: #(8300 8310).
	self stop: aWorkSession.
	self startImageOf: aWorkSession.
	self assert: (self portsOf: aWorkSession) equals: #(8300 8310).
	self
		assert: (GtLWorkbenchExamples new recordedPortsOf: aWorkSession)
		equals: #(8300 8310).
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkbenchPortExamples >> workSessionTitled: aTitle in: aWorkbench [
	^ aWorkbench workSessions detect: [ :each | each title = aTitle ]
]

{ #category : 'examples' }
GtLWorkbenchPortExamples >> workbenchMcpToolsPortIsNeverGivenToASession [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.12 the port of the workbench MCP tools (workbenchMcpToolsPort, else the last port of the MCP range) is never given to a work session, and the port plan avoids it; the plan avoids no port outside its ranges'>
	| aWorkbench aFirst aSecond |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench settings
		at: #mcpPortRange put: #(8300 8302);
		at: #workbenchMcpToolsPort put: 8300.
	aFirst := self createIn: aWorkbench title: 'One'.
	self assert: (self portsOf: aFirst) equals: #(8301 9300).
	aWorkbench settings at: #workbenchMcpToolsPort put: nil.
	aWorkbench portAllocator reserve: 8399 for: 'a client daemon'.
	aSecond := self createIn: aWorkbench title: 'Two'.
	self assert: (self portsOf: aSecond) equals: #(8300 9301).
	self assert: aSecond portPlan avoid equals: #(8301 8302 9300).
	^ aSecond portPlan
]
