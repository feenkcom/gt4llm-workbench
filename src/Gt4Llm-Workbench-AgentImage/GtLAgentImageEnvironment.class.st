"
I am what a startup run touches of its agent image: its servers, its worlds, its Epicea log and the processes its snapshot brought back.

{{gtClass:GtLStartupRun}} and its steps reach the image only through me ({{gtMethod:GtLStartupRun>>#imageEnvironment}}), so that an example can give the run a fake environment that opens no socket and no window. I:
- start the MCP server and the PharoLink server on a port the run gives ({{gtMethod:GtLAgentImageEnvironment>>#startMcpServerOn:for:}}, {{gtMethod:GtLAgentImageEnvironment>>#startPharoLinkOn:for:}}), binding in the run's process so that a taken port fails the call and the run tries the next one; and stop the MCP servers the image inherited ({{gtMethod:GtLAgentImageEnvironment>>#stopInheritedServersFor:}})
- mark the image's worlds with the work session, or close them, as the spec's initial worlds say ({{gtMethod:GtLAgentImageEnvironment>>#markWorldsFor:}})
- raise the VM's external semaphore table before the services open their sockets ({{gtMethod:GtLAgentImageEnvironment>>#guardSocketsFor:}}): each socket takes three entries, and a full table quits the image
- give the run the image's Epicea log ({{gtClass:GtLEpiceaLogAccess}}), the changes files it holds ({{gtClass:GtLHeldChanges}}), the processes that were running evaluated code when the image was saved ({{gtMethod:GtLAgentImageEnvironment>>#restoredProcessesFor:}}), and the class of the Beacon observer when Gt4Llm-Operations-Beacon is loaded (looked up by name, since this package does not depend on it)
"
Class {
	#name : 'GtLAgentImageEnvironment',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-AgentImage-Image',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Image'
}

{ #category : 'accessing' }
GtLAgentImageEnvironment class >> externalSemaphoreLimit [
	^ 2048
]

{ #category : 'beacon' }
GtLAgentImageEnvironment >> beaconObserverClass [
	"The class of the Beacon observer when the image has it (Gt4Llm-Operations-Beacon is loaded only in an image with Beacon), else nil: named through Smalltalk globals, since this package depends on neither."

	^ Smalltalk globals at: #GtLBeaconObserver ifAbsent: [ nil ]
]

{ #category : 'worlds' }
GtLAgentImageEnvironment >> closeWorldsFor: aStartupRun [
	| theSpaces |
	theSpaces := self openSpaces.
	theSpaces do: [ :each | each close ].
	aStartupRun log: 'closed ' , theSpaces size printString , ' worlds'
]

{ #category : 'epicea' }
GtLAgentImageEnvironment >> epiceaLogAccess [
	^ GtLEpiceaLogAccess new
]

{ #category : 'starting' }
GtLAgentImageEnvironment >> guardSocketsFor: aStartupRun [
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
GtLAgentImageEnvironment >> heldChanges [
	^ GtLHeldChanges current
]

{ #category : 'private' }
GtLAgentImageEnvironment >> homeSelectorsOf: aProcess [
	| theSelectors aContext |
	theSelectors := OrderedCollection new.
	aContext := aProcess suspendedContext.
	[ aContext notNil and: [ theSelectors size < 100 ] ]
		whileTrue: [ theSelectors add: aContext homeMethod selector.
			aContext := aContext sender ].
	^ theSelectors
]

{ #category : 'restored processes' }
GtLAgentImageEnvironment >> isRestoredEvaluation: aProcess [
	"The process that saved the image resumes inside its save and runs the image's startup: it has a DoIt too, but it is not stuck."

	| theSelectors |
	(aProcess isTerminated or: [ aProcess == Processor activeProcess ])
		ifTrue: [ ^ false ].
	theSelectors := self homeSelectorsOf: aProcess.
	^ (theSelectors includesAny: #(#DoIt #DoItIn:))
		and: [ (theSelectors includes: #snapshot:andQuit:) not ]
]

{ #category : 'worlds' }
GtLAgentImageEnvironment >> markWorldsFor: aStartupRun [
	aStartupRun spec initialWorlds = #oneMarkedWorld
		ifFalse: [ ^ self closeWorldsFor: aStartupRun ].
	[ [ self markWorldsWithRetriesFor: aStartupRun ]
		on: Error
		do: [ :anError | aStartupRun log: 'world marking failed: ' , anError messageText ] ]
		forkAt: Processor userBackgroundPriority
		named: 'GtL mark session worlds'
]

{ #category : 'worlds' }
GtLAgentImageEnvironment >> markWorldsWithRetriesFor: aStartupRun [
	| aMarking anAppearance |
	anAppearance := aStartupRun descriptor appearance.
	aMarking := GtLWorldMarking current.
	aMarking info: (GtLAgentImageInfo startupRun: aStartupRun).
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
GtLAgentImageEnvironment >> openSpaces [
	^ BlParallelUniverse all flatCollect: [ :each | each spaces ]
]

{ #category : 'startup' }
GtLAgentImageEnvironment >> restoredProcessesFor: aStartupRun [
	^ (Process allSubInstances select: [ :each | self isRestoredEvaluation: each ])
		asArray
]

{ #category : 'servers' }
GtLAgentImageEnvironment >> startMcpServerOn: aPort for: aStartupRun [
	"The server binds its port here, in the startup run's process, so a taken port fails this call and the run tries the next port of the range."

	| aServer |
	aServer := GtLWorkSessionMcpServer new
			port: aPort;
			addTools: GtLTools gt;
			yourself.
	aServer start.
	GtLMcpServer current: aServer.
	^ aStartupRun keep: aServer as: 'mcp:' , aPort printString
]

{ #category : 'servers' }
GtLAgentImageEnvironment >> startPharoLinkOn: aPort for: aStartupRun [
	^ aStartupRun
		keep: (GtLLoopbackPharoLinkServer new
				listenPort: aPort;
				start;
				yourself)
		as: 'pharoLink:' , aPort printString
]

{ #category : 'servers' }
GtLAgentImageEnvironment >> stopInheritedServersFor: aStartupRun [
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
