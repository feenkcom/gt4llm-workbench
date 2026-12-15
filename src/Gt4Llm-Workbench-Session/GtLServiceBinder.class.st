"
I bind a service: I try the requested port and, when binding fails, the fallback ports of the run (GtLStartupRun>>#fallbackPortsFor:): the free ports of the port plan's range for the service's kind, none without a port plan. Fakes of me make binding fail on chosen ports.
"
Class {
	#name : 'GtLServiceBinder',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Session-Image',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Image'
}

{ #category : 'accessing' }
GtLServiceBinder class >> externalSemaphoreLimit [
	^ 2048
]

{ #category : 'worlds' }
GtLServiceBinder >> closeWorldsFor: aStartupRun [
	| theSpaces |
	theSpaces := self openSpaces.
	theSpaces do: [ :each | each close ].
	aStartupRun log: 'closed ' , theSpaces size printString , ' worlds'
]

{ #category : 'epicea' }
GtLServiceBinder >> epiceaLogAccess [
	^ GtLEpiceaLogAccess new
]

{ #category : 'starting' }
GtLServiceBinder >> guardSocketsFor: aStartupRun [
	"Each socket takes 3 entries of the VM's external semaphore table; when it is full the image quits. The table can grow safely only now, before the services open their sockets."

	| aLimit |
	aLimit := self class externalSemaphoreLimit.
	(Smalltalk vm maxExternalSemaphores ifNil: [ aLimit ]) < aLimit
		ifFalse: [ ^ self ].
	Smalltalk vm maxExternalSemaphoresSilently: aLimit.
	aStartupRun
		log: 'external semaphore table raised to '
				, Smalltalk vm maxExternalSemaphores printString
]

{ #category : 'accessing' }
GtLServiceBinder >> heldChanges [
	^ GtLHeldChanges current
]

{ #category : 'private' }
GtLServiceBinder >> homeSelectorsOf: aProcess [
	| theSelectors aContext |
	theSelectors := OrderedCollection new.
	aContext := aProcess suspendedContext.
	[ aContext notNil and: [ theSelectors size < 100 ] ]
		whileTrue: [ theSelectors add: aContext homeMethod selector.
			aContext := aContext sender ].
	^ theSelectors
]

{ #category : 'restored processes' }
GtLServiceBinder >> isRestoredEvaluation: aProcess [
	"The process that saved the image resumes inside its save and runs the image's startup: it has a DoIt too, but it is not stuck."

	| theSelectors |
	(aProcess isTerminated or: [ aProcess == Processor activeProcess ])
		ifTrue: [ ^ false ].
	theSelectors := self homeSelectorsOf: aProcess.
	^ (theSelectors includesAny: #(#DoIt #DoItIn:))
		and: [ (theSelectors includes: #snapshot:andQuit:) not ]
]

{ #category : 'worlds' }
GtLServiceBinder >> markWorldsFor: aStartupRun [
	aStartupRun spec initialWorlds = #oneMarkedWorld
		ifFalse: [ ^ self closeWorldsFor: aStartupRun ].
	[ [ self markWorldsWithRetriesFor: aStartupRun ]
		on: Error
		do: [ :anError | aStartupRun log: 'world marking failed: ' , anError messageText ] ]
		forkAt: Processor userBackgroundPriority
		named: 'GtL mark session worlds'
]

{ #category : 'worlds' }
GtLServiceBinder >> markWorldsWithRetriesFor: aStartupRun [
	| aMarking anAppearance |
	anAppearance := aStartupRun descriptor appearance.
	aMarking := GtLWorldMarking current.
	aMarking info: (GtLSessionImageInfo startupRun: aStartupRun).
	aMarking
		title: (aStartupRun descriptor title ifNil: [ aStartupRun descriptor name ])
		tint: (anAppearance ifNotNil: [ :anObject | anObject tint ]).
	aMarking markAll.
	aMarking startWatching.
	aStartupRun
		log: 'marked ' , self openSpaces size printString , ' worlds as ' , aMarking title
				, '; later worlds are marked too'
]

{ #category : 'worlds' }
GtLServiceBinder >> openSpaces [
	^ BlParallelUniverse all flatCollect: [ :each | each spaces ]
]

{ #category : 'startup' }
GtLServiceBinder >> restoredProcessesFor: aStartupRun [
	^ (Process allSubInstances select: [ :each | self isRestoredEvaluation: each ])
		asArray
]

{ #category : 'servers' }
GtLServiceBinder >> startMcpServerOn: aPort for: aStartupRun [
	"The server binds its port here, in the startup run's process, so a taken port fails this call and the run tries the next port of the range."

	| aServer |
	aServer := GtLSessionMcpServer new
			port: aPort;
			addTools: GtLTools gt;
			yourself.
	aServer start.
	GtLMcpServer current: aServer.
	^ aStartupRun keep: aServer as: 'mcp:' , aPort printString
]

{ #category : 'servers' }
GtLServiceBinder >> startPharoLinkOn: aPort for: aStartupRun [
	^ aStartupRun
		keep: (PharoLinkServer new
				listenPort: aPort;
				start;
				yourself)
		as: 'pharoLink:' , aPort printString
]

{ #category : 'servers' }
GtLServiceBinder >> stopInheritedServersFor: aStartupRun [
	GtLOnDemandMcpServer hasUniqueInstance
		ifTrue: [ GtLOnDemandMcpServer uniqueInstance stop.
			GtLOnDemandMcpServer cleanUniqueInstance.
			aStartupRun log: 'stopped the inherited MCP server' ].
	GtLMcpServer current
		ifNotNil: [ :aServer | 
			aServer isRunning
				ifTrue: [ aServer stop.
					aStartupRun
						log: 'stopped the inherited MCP server on ' , aServer port printString ].
			GtLMcpServer current: nil ]
]
