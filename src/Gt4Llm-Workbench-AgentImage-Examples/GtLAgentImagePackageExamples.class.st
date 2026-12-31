"
I test what the agent-image package does inside an agent image, from its specs and startup to its servers, watchdog, tool calls and worlds.

Most examples run on a memory file system with a {{gtClass:GtLFakeAgentImageEnvironment}}; those of the servers open real sockets on the loopback interface. They cover:
- specs and descriptors in JSON: a client step survives the round trip, unknown keys are kept, a newer format makes the descriptor read-only, a record cannot name a class that is not a strategy
- the startup ({{gtClass:GtLAgentImageStartup}}): it reaches a client's step, stops at a fatal failure, and runs only once per VM session
- ports: a service whose requested port is taken binds a free port of its kind's range, past the ports of other work sessions
- the startup's record: it writes each step with its times to logs/startup.jsonl, names the workbench's Start as the cause of its status, and notes quitting at shut-down
- restored processes: the heartbeat ends with its VM session, and the processes a snapshot brought back are found, then suspended, resumed or terminated
- the servers: MCP and PharoLink listen on 127.0.0.1 only, a taken port fails in the caller, a starved HTTP server keeps its connection limit and answers 503 ({{gtClass:GtLGuardedHttpServer}})
- the watchdog ({{gtClass:GtLImageWatchdog}}): the pulse goes on after a failed write, an interrupt suspends the busy process and terminates it on request, a request of an earlier VM session suspends nothing
- the executed tool calls ({{gtClass:GtLExecutedToolCalls}}): found by tool use id or by name, arguments and time, with the error of a failed one
- the worlds ({{gtClass:GtLWorldMarking}}): the window title with the title and id, the work session button at the end of the toolbar with its dropdown, its cut label, its tooltip and its readable colour, an older top-bar label removed
- the rule that the agent-image packages need no other workbench package ({{gtMethod:GtLAgentImagePackageExamples>>#agentImagePackagesNeedNoOtherWorkbenchPackage}})

My fixtures ({{gtMethod:GtLAgentImagePackageExamples>>#descriptor}}, {{gtMethod:GtLAgentImagePackageExamples>>#descriptorDirectory}}, {{gtMethod:GtLAgentImagePackageExamples>>#agentImageStartupOn:environment:}}) are used by {{gtClass:GtLAgentImageStartupExamples}}, {{gtClass:GtLOwnWorkReplaySessionExamples}}, {{gtClass:GtLCodePolicyExamples}} and {{gtClass:GtLImageContractExamples}}, and by examples of Gt4Llm-Workbench-Examples.

{{gtExample:GtLAgentImagePackageExamples>>#agentImageStartupBindFallback|codeExpanded=false|previewExpanded=true}}

{{gtExample:GtLAgentImagePackageExamples>>#executedToolCallsFindTheCallByToolUseId|codeExpanded=false|previewExpanded=true}}
"
Class {
	#name : 'GtLAgentImagePackageExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-AgentImage-Examples-Image',
	#package : 'Gt4Llm-Workbench-AgentImage-Examples',
	#tag : 'Image'
}

{ #category : 'examples - resilience' }
GtLAgentImagePackageExamples >> aProcessRunningEvaluatedCodeIsTakenForRestored [
	"The startup looks before it forks anything: then only a snapshot can have brought back a process with a DoIt in its stack. A process of the image's own code is not one, nor the process that saved the image and now runs its startup."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.10 a process running evaluated code is taken for restored'>
	| anEvaluated anOwn aSaving anEnvironment theAnswers |
	anEvaluated := Smalltalk compiler
			evaluate: '[ Semaphore new wait ] forkAt: 30 named: ''example evaluated request'''.
	anOwn := [ Semaphore new wait ] forkAt: 30 named: 'example own process'.
	aSaving := self processThatSavedTheImage.
	anEnvironment := GtLAgentImageEnvironment new.
	(Delay forMilliseconds: 10) wait.
	[ theAnswers := {anEnvironment isRestoredEvaluation: anEvaluated.
			anEnvironment isRestoredEvaluation: anOwn.
			anEnvironment isRestoredEvaluation: aSaving} ]
		ensure: [ GtLProcessTerminator terminate: anEvaluated.
			GtLProcessTerminator terminate: anOwn ].
	self assert: theAnswers equals: #(true false false).
	^ theAnswers
]

{ #category : 'examples' }
GtLAgentImagePackageExamples >> aTornInterruptRequestIsDeletedAndNoted [
	"A request that cannot be read (a torn write) would be read again at every pulse: it is deleted, unanswered, and the next pulse says why."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.2 an interrupt request that cannot be read is deleted unanswered and noted in the pulse'>
	| aDirectory aWatchdog aFile |
	aDirectory := FileSystem memory root / 'session'.
	aDirectory ensureCreateDirectory.
	aWatchdog := GtLImageWatchdog sessionDirectory: aDirectory.
	aFile := aDirectory / GtLImageWatchdog interruptRequestFileName.
	aFile
		writeStreamDo: [ :aStream | aStream nextPutAll: '{"formatVersion":1,"vmSess' ].
	aWatchdog answerInterruptRequestSafely.
	self assert: aFile exists not.
	self assert: aWatchdog interrupted isNil.
	self
		assert: (aWatchdog failure
				beginsWith: 'interrupt: the request could not be read and was deleted')
		description: [ aWatchdog failure printString ].
	^ aWatchdog
]

{ #category : 'examples' }
GtLAgentImagePackageExamples >> agentImagePackagesNeedNoOtherWorkbenchPackage [
	"Rule 27, self-contained agent-image packages: an agent image loads only the agent-image packages of the baseline, so their methods, extension methods included, need nothing of the other workbench packages. The required ones need nothing of an optional one either, Operations-Beacon included, which an agent image without GT's Beacon skips; an optional one needs only the required packages below the agent-image package. The generic packages are loaded without the workbench too, by a launcher: each needs nothing of a workbench package but itself and the generic ones below it, and names no class of gt4llm; so does each one's examples package, with the examples packages below it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-27 an agent image loads only Host, Operations, Operations-Beacon (when the image has GT''s Beacon) and the agent-image package, so none of their methods, extension methods included, names a class of another workbench package or sends a selector that only another workbench package implements; Host, Operations and the agent-image package need nothing of Operations-Beacon, which needs only Host and Operations; Host, Operations and Operations-Images, and their examples packages, name no class of gt4llm and need nothing of a workbench package above them'>
	| theAgentImageNames theRequired theBelow theGaps |
	theAgentImageNames := GtLWorkbenchPackages agentImagePackageNames.
	self
		assert: theAgentImageNames
		equals: #('Gt4Llm-Host' 'Gt4Llm-Operations' 'Gt4Llm-Operations-Beacon' 'Gt4Llm-Workbench-AgentImage').
	theRequired := theAgentImageNames
			reject: [ :each | 
				GtLWorkbenchPackages optionalAgentImagePackages
					anySatisfy: [ :anOptional | anOptional key = each ] ].
	self
		assert: theRequired
		equals: #('Gt4Llm-Host' 'Gt4Llm-Operations' 'Gt4Llm-Workbench-AgentImage').
	theBelow := theRequired copyWithout: GtLWorkbenchPackages agentImagePackageName.
	theGaps := (self
			gapsOf: theRequired
			toward: (GtLWorkbenchPackages packageNames
					reject: [ :each | theRequired includes: each ])) asOrderedCollection.
	GtLWorkbenchPackages optionalAgentImagePackages
		do: [ :anOptional | 
			theGaps
				addAll: (self
						gapsOf: {anOptional key}
						toward: (GtLWorkbenchPackages packageNames
								reject: [ :each | each = anOptional key or: [ theBelow includes: each ] ])) ].
	theGaps addAll: self gapsOfTheGenericPackages.
	self
		assert: theGaps isEmpty
		description: [ 'the agent-image or generic packages need another package: '
				, (', ' join: theGaps) ].
	^ theGaps asArray
]

{ #category : 'examples - startup' }
GtLAgentImagePackageExamples >> agentImageStartupBindFallback [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-4.5 bind failure falls back to another port of the range and reports it'>
	| aDirectory aRun aStatus |
	aDirectory := self
			descriptorDirectoryWithPortPlan: (self portPlanAvoiding: #(8302)).
	aRun := self
			agentImageStartupOn: aDirectory
			environment: (GtLFakeAgentImageEnvironment failingOn: #(8301 8300)).
	aRun runOnce.
	aStatus := GtLStartupStatus readFromDirectory: aDirectory.
	self assert: aStatus isReady.
	self assert: (aStatus boundPorts at: 'mcp') equals: 8303.
	self
		assert: (aRun logLines
				anySatisfy: [ :each | each includesSubstring: 'could not bind mcp on 8301' ]).
	^ aStatus
]

{ #category : 'examples' }
GtLAgentImagePackageExamples >> agentImageStartupBindFallbackGoesPastTheFirstTenFreePorts [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-4.5 a service binds on any free port of the range, also after the first ten free ports failed'>
	| aDirectory aRun aStatus |
	aDirectory := self
			descriptorDirectoryWithPortPlan: (self portPlanAvoiding: #(8302)).
	aRun := self
			agentImageStartupOn: aDirectory
			environment: (GtLFakeAgentImageEnvironment failingOn: #(8300 8301) , (8303 to: 8312) asArray).
	aRun runOnce.
	aStatus := GtLStartupStatus readFromDirectory: aDirectory.
	self assert: aStatus isReady.
	self assert: (aStatus boundPorts at: 'mcp') equals: 8313.
	self assert: (aStatus boundPorts at: 'control') equals: 8302.
	^ aStatus
]

{ #category : 'examples - startup' }
GtLAgentImagePackageExamples >> agentImageStartupFatalFailure [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-6 a fatal startup failure fails the run and skips the rest'>
	| aDirectory aDescriptor aRun aStatus |
	aDirectory := (self sessionsDirectory / 'failing-a1b2') ensureCreateDirectory.
	aDescriptor := self descriptor.
	aDescriptor spec startupSteps
		add: (GtLBlockStartupAction
				label: 'Load client code'
				source: '[ :aRun | aRun error: ''client package missing'' ]')
		beforeIndex: 2.
	GtLCanonicalJson
		write: aDescriptor asDictionary
		toFile: aDirectory / GtLWorkSessionDescriptor fileName.
	aRun := self
			agentImageStartupOn: aDirectory
			environment: GtLFakeAgentImageEnvironment new.
	aRun runOnce.
	aStatus := GtLStartupStatus readFromDirectory: aDirectory.
	self assert: aStatus isFailed.
	self
		assert: ((aStatus steps detect: [ :each | (each at: 'label') = 'Load client code' ])
				at: 'message')
		equals: 'client package missing'.
	self
		assert: ((aStatus steps
				detect: [ :each | (each at: 'label') = 'Start MCP server (mcp)' ])
				at: 'state')
		equals: 'skipped'.
	self assert: aRun imageEnvironment startedServers isEmpty.
	^ aStatus
]

{ #category : 'examples - resilience' }
GtLAgentImagePackageExamples >> agentImageStartupListsTheEvaluationsItsSnapshotBroughtBack [
	"A process that was busy or blocked in evaluated code when the image was saved comes back at every start."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.10 startup lists the evaluations its snapshot brought back'>
	| aDirectory aRestored anEnvironment aRun aStatus |
	aDirectory := self descriptorDirectory.
	aRestored := [ Semaphore new wait ] forkAt: 30 named: 'agent request'.
	anEnvironment := GtLFakeAgentImageEnvironment new
			restoredProcesses: {aRestored}.
	aRun := self agentImageStartupOn: aDirectory environment: anEnvironment.
	[ aRun runOnce ] ensure: [ GtLProcessTerminator terminate: aRestored ].
	aStatus := GtLStartupStatus readFromDirectory: aDirectory.
	self
		assert: (aStatus restoredProcesses collect: [ :each | each at: 'name' ]) asArray
		equals: #('agent request').
	self assert: (aStatus restoredProcesses first at: 'state') equals: 'running'.
	self
		assert: (aRun logLines
				anySatisfy: [ :each | 
					each
						includesSubstring: 'restored from the snapshot: agent request at priority 30' ]).
	^ aStatus
]

{ #category : 'examples - startup' }
GtLAgentImagePackageExamples >> agentImageStartupOn: aDirectory environment: anEnvironment [
	^ GtLAgentImageStartup new
		descriptor: (GtLWorkSessionDescriptor readFromDirectory: aDirectory);
		sessionDirectory: aDirectory;
		vmSessionId: 'vm-session-1';
		processIdentity: ((GtLProcessIdentity pid: 4242 startTime: 'Wed Dec  2 03:30:00 2026')
				vmSessionId: 'vm-session-1';
				yourself);
		imageEnvironment: anEnvironment;
		scope: GtLStartupScope new;
		yourself
]

{ #category : 'examples - startup' }
GtLAgentImagePackageExamples >> agentImageStartupReachesClientStep [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-1 agent-workbench/client-4.3 the client step reaches the image startup; re-runnable from the descriptor alone'>
	| aDirectory aRun aStatus |
	aDirectory := self descriptorDirectory.
	aRun := self agentImageStartupOn: aDirectory environment: GtLFakeAgentImageEnvironment new.
	aRun runOnce.
	self assert: (aRun keptObjects at: 'sandboxed').
	aStatus := GtLStartupStatus readFromDirectory: aDirectory.
	self assert: aStatus isReady.
	self assert: (aStatus boundPorts at: 'mcp') equals: 8301.
	self assert: (aStatus boundPorts at: 'control') equals: 8302.
	self assert: aStatus identity pid equals: 4242.
	self
		assert: (aStatus steps collect: [ :each | each at: 'state' ]) asSet asArray
		equals: #(#done).
	self assert: (aDirectory / 'logs' / 'startup.log') exists.
	^ aRun
]

{ #category : 'examples' }
GtLAgentImagePackageExamples >> agentImageStartupRecordsStepTimesAndWritesItsTrace [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-4.2 the agent image''s startup gives its steps times and writes logs/startup.jsonl, one line per step'>
	| aDirectory aRun theLines aFirstLine |
	aDirectory := self descriptorDirectory.
	aRun := self
			agentImageStartupOn: aDirectory
			environment: GtLFakeAgentImageEnvironment new.
	aRun runOnce.
	theLines := (aDirectory / 'logs' / 'startup.jsonl') contents lines.
	self assert: theLines size equals: aRun steps size.
	theLines
		do: [ :each | 
			| aLine |
			aLine := NeoJSONReader fromString: each.
			self assert: (aLine at: 'startedAt') notNil.
			self assert: (aLine at: 'endedAt') notNil ].
	self
		assert: (aRun operation stepRuns allSatisfy: [ :each | each startedText notEmpty ]).
	aFirstLine := NeoJSONReader fromString: theLines first.
	self assert: (aFirstLine at: 'step') equals: aRun steps first label.
	self assert: (aFirstLine at: 'state') equals: 'done'.
	self assert: (aFirstLine at: 'vmSession') equals: 'vm-session-1'.
	self assert: (aFirstLine includesKey: 'startedAt').
	^ aRun
]

{ #category : 'examples - restored processes' }
GtLAgentImagePackageExamples >> agentImageStartupSuspendsTheRestoredProcessesAndHoldsThemForResumeOrTerminate [
	"Suspended on request, a restored process stays in the image: it can be resumed, or suspended again and terminated. The status file says which state each one is in."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.10 startup suspends the restored processes and holds them for resume or terminate'>
	| aDirectory aRestored aRun theAnswers |
	aDirectory := self descriptorDirectory.
	aRestored := [ Semaphore new wait ] forkAt: 30 named: 'agent request'.
	aRun := self
			agentImageStartupOn: aDirectory
			environment: (GtLFakeAgentImageEnvironment new restoredProcesses: {aRestored}).
	theAnswers := OrderedCollection new.
	[ aRun runOnce.
	theAnswers add: aRun suspendRestoredProcesses.
	theAnswers add: aRestored isSuspended.
	theAnswers
		add: ((GtLStartupStatus readFromDirectory: aDirectory) restoredProcesses first
				at: 'state').
	theAnswers add: aRun resumeRestoredProcesses.
	theAnswers add: aRestored isSuspended.
	theAnswers add: aRun terminateRestoredProcesses.
	theAnswers add: aRun suspendRestoredProcesses.
	theAnswers add: aRun terminateRestoredProcesses.
	theAnswers add: aRestored isTerminated ]
		ensure: [ GtLProcessTerminator terminate: aRestored ].
	self
		assert: theAnswers asArray
		equals: #('suspended 1: agent request' true 'suspended' 'running 1: agent request' false 'no restored process is suspended' 'suspended 1: agent request' 'terminated 1: agent request' true).
	^ theAnswers
]

{ #category : 'examples - startup' }
GtLAgentImagePackageExamples >> agentImageStartupTwiceRunsOnce [
	"A second startup of the same VM session and folder, from another object, runs no step, writes no status and answers the first one's operation."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-6 the startup DoIt evaluated twice runs the steps once per VM session'>
	| aDirectory anEnvironment aScope aFirstRun aSecondRun |
	aDirectory := self descriptorDirectory.
	anEnvironment := GtLFakeAgentImageEnvironment new.
	aScope := GtLStartupScope new.
	aFirstRun := (self agentImageStartupOn: aDirectory environment: anEnvironment)
			scope: aScope;
			runOnce;
			yourself.
	aSecondRun := (self agentImageStartupOn: aDirectory environment: anEnvironment)
			scope: aScope;
			runOnce;
			yourself.
	self
		assert: anEnvironment startedServers asArray
		equals: #('mcp:8301' 'pharoLink:8302').
	self
		assert: (aSecondRun logLines last includesSubstring: 'skipped a second run').
	self assert: aSecondRun operation == aFirstRun operation.
	self assert: aSecondRun status isNil.
	^ aSecondRun
]

{ #category : 'examples' }
GtLAgentImagePackageExamples >> agentImageStartupWritesQuittingWhenItsImageQuits [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.3 the agent image writes the state quitting into its status file at its own shut-down, in its VM session only, so that the workbench image tells a quit from a crash'>
	| aDirectory aRun aStatus |
	aDirectory := self descriptorDirectory.
	(aDirectory / 'image') ensureCreateDirectory.
	aRun := self agentImageStartupOn: aDirectory environment: GtLFakeAgentImageEnvironment new.
	aRun runOnce.
	self assert: aRun isOfThisVmSession not.
	aRun noteQuitting.
	aStatus := GtLStartupStatus readFromDirectory: aDirectory.
	self assert: aStatus isQuitting.
	self
		assert: (aStatus
				isOf: (GtLProcessIdentity pid: 4242 startTime: 'Wed Dec  2 03:30:00 2026')).
	^ aStatus
]

{ #category : 'examples - startup' }
GtLAgentImagePackageExamples >> agentImageStartupWritesTheStartAsTheCauseOfItsStatus [
	"The agent image's startup names the workbench operation that started it (the descriptor's startOperation) as the cause of every status it writes, so the Start that waits takes only the status it caused."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-10 a Start joins only the status its startup wrote for it: the descriptor names the Start (startOperation) and the status names it as its cause'>
	| aDescriptor aDirectory aRun aStatus |
	aDescriptor := self descriptor.
	aDescriptor startOperation: 'start-operation-17'.
	aDirectory := self descriptorDirectoryOf: aDescriptor.
	aRun := self
			agentImageStartupOn: aDirectory
			environment: GtLFakeAgentImageEnvironment new.
	aRun runOnce.
	aStatus := GtLStartupStatus readFromDirectory: aDirectory.
	self assert: aStatus isReady.
	self assert: aStatus cause equals: 'start-operation-17'.
	^ aStatus
]

{ #category : 'fixtures' }
GtLAgentImagePackageExamples >> classesNamedBy: aMethod [
	^ (({aMethod} , aMethod allBlocks asArray
		flatCollect: [ :each | each literals ])
		select: [ :each | each isVariableBinding and: [ each value isClass ] ])
		collect: [ :each | each value ]
]

{ #category : 'examples - spec' }
GtLAgentImagePackageExamples >> clientSandboxStep [
	<gtExample>
	^ GtLBlockStartupAction
		label: 'Turn off outside connections'
		source: '[ :aRun | aRun keep: true as: ''sandboxed'' ]'
]

{ #category : 'examples' }
GtLAgentImagePackageExamples >> controlServerListensOnTheLoopbackInterfaceOnly [
	"The PharoLink server of an agent image's control channel evaluates any code: it takes connections from this machine only."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-4.2 the PharoLink server of the control channel that the startup starts listens on 127.0.0.1 only'>
	| aServer anAddress |
	aServer := GtLAgentImageEnvironment new
			startPharoLinkOn: 0
			for: GtLAgentImageStartup new.
	anAddress := [ aServer serverSocket localAddress ] ensure: [ aServer stop ].
	self assert: anAddress equals: #[127 0 0 1].
	^ anAddress
]

{ #category : 'examples - descriptor' }
GtLAgentImagePackageExamples >> descriptor [
	<gtExample>
	^ GtLWorkSessionDescriptor new
		id: 'fix-parser-k3x9';
		name: 'fix-parser-k3x9';
		title: 'Fix the parser';
		created: (DateAndTime
				year: 2026
				month: 12
				day: 2
				hour: 3
				minute: 30
				second: 0);
		spec: self specWithClientStep;
		appearance: GtLWorkSessionColorPalette default appearances first copy;
		yourself
]

{ #category : 'examples - descriptor' }
GtLAgentImagePackageExamples >> descriptorDirectory [
	<gtExample>
	^ self descriptorDirectoryOf: self descriptor
]

{ #category : 'examples - startup' }
GtLAgentImagePackageExamples >> descriptorDirectoryOf: aDescriptor [
	| aDirectory |
	aDirectory := (self sessionsDirectory / 'fix-parser-k3x9')
			ensureCreateDirectory.
	GtLCanonicalJson
		write: aDescriptor asDictionary
		toFile: aDirectory / GtLWorkSessionDescriptor fileName.
	^ aDirectory
]

{ #category : 'examples - startup' }
GtLAgentImagePackageExamples >> descriptorDirectoryWithPortPlan: aPortPlan [
	| aDescriptor |
	aDescriptor := self descriptor.
	aDescriptor portPlan: aPortPlan.
	^ self descriptorDirectoryOf: aDescriptor
]

{ #category : 'examples - descriptor' }
GtLAgentImagePackageExamples >> descriptorKeepsUnknownKeys [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-2 readers keep unknown keys'>
	| aDictionary aDescriptor |
	aDictionary := self descriptor asDictionary.
	aDictionary at: 'clientBuildVersion' put: '2026.11'.
	(aDictionary at: 'spec')
		at: 'daemon'
		put: (OrderedDictionary new
				at: 'port' put: 8303;
				yourself).
	aDescriptor := GtLWorkSessionDescriptor
			fromDictionary: aDictionary
			directory: self sessionsDirectory / 'fix-parser-k3x9'.
	self
		assert: (aDescriptor asDictionary at: 'clientBuildVersion')
		equals: '2026.11'.
	self
		assert: (((aDescriptor asDictionary at: 'spec') at: 'daemon') at: 'port')
		equals: 8303.
	^ aDescriptor
]

{ #category : 'examples - descriptor' }
GtLAgentImagePackageExamples >> descriptorOfNewerFormatIsReadOnly [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-2 agent-workbench/request-9.10 a newer format makes the work session read-only, with a problem naming the version; its spec still reads'>
	| aDictionary aDescriptor |
	aDictionary := self descriptor asDictionary.
	aDictionary
		at: 'formatVersion'
		put: GtLWorkSessionDescriptor currentFormatVersion + 1.
	aDescriptor := GtLWorkSessionDescriptor
			fromDictionary: aDictionary
			directory: self sessionsDirectory / 'fix-parser-k3x9'.
	self assert: aDescriptor isReadOnly.
	self
		assert: aDescriptor allProblems first
		equals: 'session.json format '
				, (GtLWorkSessionDescriptor currentFormatVersion + 1) printString
				, ' was written by a newer or an unreleased workbench (this one reads format '
				, GtLWorkSessionDescriptor currentFormatVersion printString , '): read-only'.
	self assert: aDescriptor spec startupSteps notEmpty.
	self
		assert: (aDescriptor spec allStrategies allSatisfy: [ :each | each isResolved ]).
	^ aDescriptor
]

{ #category : 'examples - descriptor' }
GtLAgentImagePackageExamples >> descriptorReadBack [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-1.2 the descriptor is read back with its spec'>
	| aDescriptor |
	aDescriptor := GtLWorkSessionDescriptor
			readFromDirectory: self descriptorDirectory.
	self assert: aDescriptor id equals: 'fix-parser-k3x9'.
	self assert: aDescriptor title equals: 'Fix the parser'.
	self assert: aDescriptor appearance colorName equals: 'blue'.
	self
		assert: aDescriptor spec startupSteps fourth label
		equals: 'Turn off outside connections'.
	self assert: aDescriptor allProblems isEmpty.
	^ aDescriptor
]

{ #category : 'examples' }
GtLAgentImagePackageExamples >> executedToolCallErrorViewRendersForAnExceptionNeverSignalled [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.14 the Error view of a failed tool call renders also when its error record holds an exception that was never signalled, which has no stack'>
	| aFailed |
	aFailed := self executedToolCallFailureShowsItsError.
	self assert: aFailed stackLines isEmpty.
	GtLHostExamples new assertView: #gtErrorFor: of: aFailed.
	^ aFailed
]

{ #category : 'examples - tool calls' }
GtLAgentImagePackageExamples >> executedToolCallFailureShowsItsError [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.14 a tool call that failed in the agent image shows its error, from the error record of newer gt4llm and from the request record of older releases, which only carries the tool use id'>
	| aServer theCalls aFailed aMessage |
	aServer := self mcpServerWithHistory.
	aMessage := aServer historySnapshot last.
	aServer privateAddErrorRecord: (self newerErrorRecordOf: aMessage).
	theCalls := GtLExecutedToolCalls servers: {8300 -> aServer}.
	aFailed := theCalls withId: 'toolu_bdrk_03'.
	self assert: aFailed isFailed.
	self assert: aFailed stateText equals: 'failed'.
	self assert: (aFailed errorText includesSubstring: 'ZeroDivide').
	self assert: aFailed toolMessage == aMessage.
	self assert: (theCalls withId: 'toolu_bdrk_01') isFailed not.
	aServer := self mcpServerWithHistory.
	aServer
		privateAddErrorRecord: (GtLMcpServerRequestHandlerErrorRecord new
				exception: (ZeroDivide new messageText: 'ZeroDivide');
				jsonRpc: (self toolsCallRequestWithId: 'toolu_bdrk_03');
				yourself).
	aFailed := (GtLExecutedToolCalls servers: {8300 -> aServer})
			withId: 'toolu_bdrk_03'.
	self assert: aFailed isFailed.
	self assert: (aFailed errorText includesSubstring: 'ZeroDivide').
	self
		assert: ((GtLExecutedToolCalls servers: {8300 -> aServer}) withId: 'toolu_bdrk_01')
				isFailed not.
	^ aFailed
]

{ #category : 'examples - tool calls' }
GtLAgentImagePackageExamples >> executedToolCallLeadsToItsToolMessage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.14 the workbench image inspects the tool message gt4llm keeps for an executed call itself: of its views, Arguments, Message Data and Message JSON render through PharoLink, and in the agent image the Facts of the call lead to it'>
	| aServer aCall theTitles theFact |
	aServer := self mcpServerWithHistory.
	aCall := (GtLExecutedToolCalls servers: {8300 -> aServer})
			withId: 'toolu_bdrk_01'.
	theTitles := ((GtRemotePhlowViewedObject object: aCall toolMessage)
			getViewsDeclarations at: 'views') collect: [ :each | each at: 'title' ].
	#('Arguments' 'Message Data' 'Message JSON')
		do: [ :aTitle | 
			self
				assert: (theTitles includes: aTitle)
				description: aTitle , ' of the tool message does not render remotely' ].
	theFact := aCall factPairs detect: [ :each | each key = 'Tool message' ].
	self assert: theFact value == aCall toolMessage.
	^ aCall
]

{ #category : 'examples - tool calls' }
GtLAgentImagePackageExamples >> executedToolCallsFallBackToNameArgumentsAndTime [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.14 a call that came without a tool use id is found by its tool, equal arguments and a time within five seconds of the agent''s call'>
	| aServer theCalls aCall aStart |
	aServer := self mcpServerWithHistory.
	theCalls := GtLExecutedToolCalls servers: {8300 -> aServer}.
	aStart := DateAndTime fromString: '2026-12-07T10:01:00+01:00'.
	aCall := theCalls
			detectId: 'toolu_bdrk_02'
			name: 'smalltalkCodeEvaluation'
			arguments: '{"code":"6 * 7"}'
			from: aStart
			to: aStart + 3 seconds.
	self assert: aCall matchedBy equals: #nameArgumentsAndTime.
	self assert: aCall toolMessage == aServer historySnapshot second.
	self assert: aCall id isNil.
	self
		assert: (theCalls
				withName: 'smalltalkCodeEvaluation'
				arguments: '{"code":"6 * 8"}'
				from: aStart
				to: aStart + 3 seconds) isNil.
	self
		assert: (theCalls
				withName: 'smalltalkCodeEvaluation'
				arguments: '{"code":"6 * 7"}'
				from: aStart + 1 minute
				to: nil) isNil.
	^ aCall
]

{ #category : 'examples - tool calls' }
GtLAgentImagePackageExamples >> executedToolCallsFindTheCallByToolUseId [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.14 the agent image finds the tool call its MCP server ran by the tool use id Claude Code sends, on the port of its server'>
	| aServer theCalls aCall theFacts |
	aServer := self mcpServerWithHistory.
	theCalls := GtLExecutedToolCalls servers: {8300 -> aServer}.
	aCall := theCalls withId: 'toolu_bdrk_01'.
	self assert: aCall toolName equals: 'smalltalkCodeEvaluation'.
	self assert: aCall port equals: 8300.
	self assert: aCall matchedBy equals: #toolUseId.
	self assert: aCall isFailed not.
	self assert: aCall toolMessage == aServer historySnapshot first.
	theFacts := STON fromString: aCall summaryString.
	self assert: (theFacts at: 'port') equals: 8300.
	self assert: (theFacts at: 'matchedBy') equals: 'toolUseId'.
	self assert: (theFacts at: 'state') equals: 'done'.
	self assert: (theCalls withId: 'toolu_bdrk_99') isNil.
	self assert: (theCalls withId: nil) isNil.
	self assert: theCalls all size equals: 3.
	self assert: theCalls all first id equals: 'toolu_bdrk_03'.
	^ aCall
]

{ #category : 'fixtures' }
GtLAgentImagePackageExamples >> gapsOf: thePackageNames toward: theOtherNames [
	"What the methods of the packages thePackageNames, extension methods included, need of the loaded packages theOtherNames: a class of theirs they name, or a selector they send that only those packages implement. A package of either that is not loaded (a load of only some groups) has nothing to check."

	| theOthers theOtherSelectors theElsewhere theGaps |
	theOthers := (theOtherNames
			collect: [ :each | self packageOrganizer packageNamed: each ifAbsent: [ nil ] ])
			reject: [ :each | each isNil ].
	theOtherSelectors := (theOthers
			flatCollect: [ :each | each methods collect: [ :aMethod | aMethod selector ] ])
			asSet.
	theElsewhere := Set new.
	SystemNavigation default
		allBehaviorsDo: [ :aBehavior | 
			aBehavior
				methodsDo: [ :each | 
					((theOtherSelectors includes: each selector)
						and: [ (theOthers includes: each package) not ])
						ifTrue: [ theElsewhere add: each selector ] ] ].
	theGaps := OrderedCollection new.
	(thePackageNames flatCollect: [ :each | self methodsOfPackageNamed: each ])
		do: [ :aMethod | 
			((aMethod ast allChildren select: [ :each | each isMessage ])
				collect: [ :each | each selector ]
				as: Set)
				do: [ :aSelector | 
					((theOtherSelectors includes: aSelector)
						and: [ (theElsewhere includes: aSelector) not ])
						ifTrue: [ theGaps add: aMethod printString , ' sends #' , aSelector ] ].
			(self classesNamedBy: aMethod)
				do: [ :aClass | 
					(theOthers includes: aClass package)
						ifTrue: [ theGaps add: aMethod printString , ' names ' , aClass name ] ] ].
	^ theGaps asArray
]

{ #category : 'fixtures' }
GtLAgentImagePackageExamples >> gapsOfTheGenericPackages [
	"Host, then Operations, then Operations-Images, each followed by its examples package: each may need only itself and the ones before it of the workbench packages, and names no class of gt4llm."

	| theGeneric theGaps |
	theGeneric := #('Gt4Llm-Host' 'Gt4Llm-Host-Examples' 'Gt4Llm-Operations' 'Gt4Llm-Operations-Examples' 'Gt4Llm-Operations-Images' 'Gt4Llm-Operations-Images-Examples').
	theGaps := OrderedCollection new.
	theGeneric
		doWithIndex: [ :aName :anIndex | 
			| theAllowed |
			theAllowed := theGeneric first: anIndex.
			theGaps
				addAll: (self
						gapsOf: {aName}
						toward: (GtLWorkbenchPackages packageNames reject: [ :each | theAllowed includes: each ])).
			(self methodsOfPackageNamed: aName)
				do: [ :aMethod | 
					(self classesNamedBy: aMethod)
						do: [ :aClass | 
							((aClass package name beginsWith: 'Gt4Llm')
								and: [ (GtLWorkbenchPackages packageNames includes: aClass package name) not ])
								ifTrue: [ theGaps add: aMethod printString , ' names ' , aClass name , ' of gt4llm' ] ] ] ].
	^ theGaps asArray
]

{ #category : 'examples - startup' }
GtLAgentImagePackageExamples >> heartbeatEndsWithItsVmSession [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-4.1 the heartbeat of a startup belongs to its VM session: the heartbeat a snapshot brought back does not beat in the next VM session, the run of that VM session ends it, and the status file names the new VM session'>
	| aDirectory anEnvironment theStartups aRestored aGhost aNext aVmSessionId aStatus |
	aDirectory := self descriptorDirectory.
	anEnvironment := GtLFakeAgentImageEnvironment new.
	theStartups := GtLStartupScope new.
	aRestored := (self agentImageStartupOn: aDirectory environment: anEnvironment)
			scope: theStartups;
			runOnce;
			startHeartbeat;
			yourself.
	aGhost := aRestored heartbeatProcess.
	self assert: aRestored status isReady.
	self assert: aRestored beatsInThisVmSession not.
	aVmSessionId := Smalltalk session id asString.
	aNext := (self agentImageStartupOn: aDirectory environment: anEnvironment)
			scope: theStartups;
			vmSessionId: aVmSessionId;
			processIdentity: ((GtLProcessIdentity pid: 4343 startTime: 'Wed Dec  2 04:00:00 2026')
					vmSessionId: aVmSessionId;
					yourself);
			runOnce;
			yourself.
	self assert: aGhost isTerminated.
	self assert: aRestored heartbeatProcess isNil.
	self assert: aNext beatsInThisVmSession.
	aStatus := GtLStartupStatus readFromDirectory: aDirectory.
	self assert: aStatus identity vmSessionId equals: aVmSessionId.
	self assert: aStatus identity pid equals: 4343.
	^ aStatus
]

{ #category : 'examples - resilience' }
GtLAgentImagePackageExamples >> interruptRequestOfAnEarlierVmSessionSuspendsNothing [
	"A request left by an earlier VM session (a snapshot taken while it waited) must not suspend a process of the next start."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.2 interrupt request of an earlier vm session suspends nothing'>
	| aDirectory aWatchdog |
	aDirectory := FileSystem memory root / 'session'.
	aDirectory ensureCreateDirectory.
	aWatchdog := GtLImageWatchdog sessionDirectory: aDirectory.
	GtLImageWatchdog
		requestInterruptIn: aDirectory
		vmSessionId: 'an earlier VM session'.
	aWatchdog answerInterruptRequest.
	self assert: aWatchdog interrupted isNil.
	self assert: (GtLInterruptedProcess readFromDirectory: aDirectory) isNil.
	self
		assert: (aDirectory / GtLImageWatchdog interruptRequestFileName) exists not.
	^ aWatchdog
]

{ #category : 'examples' }
GtLAgentImagePackageExamples >> markedWorld [
	"A world whose toolbar the agent image marked for the work session Fix the parser (fix-parser-k3x9): the work session button is the last item of its toolbar."

	<gtExample>
	<return: #BlScripter>
	| aMarking aScripter |
	aMarking := GtLWorldMarking new
			info: (GtLAgentImageInfo agentImageStartup: self agentImageStartupReachesClientStep);
			yourself.
	aMarking title: 'Fix the parser' tint: (Color fromHexString: 'E8F0FE').
	aMarking
		buttonColor: (GtLWorkSessionAppearance colorForWhiteText: (Color fromHexString: '3B82F6')).
	aScripter := BlScripter new
			extent: 1300 @ 500;
			element: GtLPlainWorldElement new;
			yourself.
	aMarking mark: aScripter space.
	aScripter pulse.
	^ aScripter
]

{ #category : 'examples' }
GtLAgentImagePackageExamples >> markedWorldShowsTheWorkSessionButtonLastInItsToolbar [
	<gtExample>
	<return: #BlScripter>
	<gtLRequirement: 'agent-workbench/client-8.2 a world of an agent image shows its work session as a button at the right end of its toolbar: the title, else the id, cut when it is long, with the title and the id whole in its tooltip, white text on the marker colour also while hovered; a rename changes it; a world the agent image did not mark has no such button'>
	| aScripter aMarking aButton anUnmarked |
	aScripter := self markedWorld.
	aMarking := aScripter element userData at: GtLWorldMarking worldElementKey.
	aButton := (aScripter element query // #gtlWorkSessionButton) anyOne.
	self assert: aButton parent children last == aButton.
	self assert: aButton label asString equals: 'Fix the parser'.
	self assert: aButton background paint color equals: aMarking buttonColor.
	aScripter
		mouseMoveOverStep: [ :aStep | 
			aStep
				label: 'Hover the work session button';
				id: #gtlWorkSessionButton ].
	self
		assert: (((aButton query // BlTextElement) anyOne text attributesAt: 1)
				detect: [ :each | each isKindOf: BlTextForegroundAttribute ]) paint
		equals: Color white.
	self
		assert: aMarking buttonTooltipText
		equals: 'Work session Fix the parser' , String cr , 'fix-parser-k3x9'.
	aMarking
		title: 'A rather long work session title that goes on'
		tint: (Color fromHexString: 'E8F0FE').
	aMarking mark: aScripter space.
	aScripter pulse.
	self
		assert: (aScripter element query // #gtlWorkSessionButton) all size
		equals: 1.
	aButton := (aScripter element query // #gtlWorkSessionButton) anyOne.
	self assert: aButton label asString equals: 'A rather long work session …'.
	self
		assert: aButton label asString size
		equals: GtLWorldMarking maximumButtonLabelSize.
	self
		assert: aMarking buttonTooltipText
		equals: 'Work session A rather long work session title that goes on' , String cr
				, 'fix-parser-k3x9'.
	aMarking title: 'fix-parser-k3x9' tint: nil.
	self assert: aMarking buttonLabelText equals: 'fix-parser-k3x9'.
	self assert: aMarking buttonTooltipText equals: 'Work session fix-parser-k3x9'.
	anUnmarked := BlScripter new
			extent: 1300 @ 500;
			element: GtLPlainWorldElement new;
			yourself.
	anUnmarked pulse.
	self assert: (anUnmarked element query // #gtlWorkSessionButton) isEmpty.
	^ aScripter
]

{ #category : 'examples - resilience' }
GtLAgentImagePackageExamples >> mcpServerOnATakenPortFailsInItsCallerAndLeavesNoListener [
	"The startup's port fallback sees the failure only when the bind happens in its own process; an unhandled bind failure in the server's listener ended a headless image."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.6 mcp server on ataken port fails in its caller and leaves no listener'>
	| aHolder aServer aFailure |
	aHolder := Socket newTCP.
	aServer := GtLWorkSessionMcpServer new.
	[ aHolder listenOn: 0 backlogSize: 1.
	aServer port: aHolder localPort.
	aFailure := [ aServer start.
		nil ] on: SocketError do: [ :anError | anError ] ]
		ensure: [ aServer stop.
			aHolder destroy ].
	self assert: aFailure notNil.
	self assert: aServer isRunning not.
	^ aFailure
]

{ #category : 'fixtures - tool calls' }
GtLAgentImagePackageExamples >> mcpServerWithHistory [
	"An MCP server of an agent image with three calls as gt4llm keeps them: one Claude Code sent with its tool use id, one of a client that sends none, and one that failed."

	| aServer aCall |
	aServer := GtLMcpServer new
			port: 8300;
			yourself.
	aCall := aServer
			addToolMessageForCall: (GtLFunctionToolCall new
					id: 'toolu_bdrk_01';
					name: 'smalltalkCodeEvaluation';
					rawArguments: (Dictionary new
							at: 'code' put: '3 + 4';
							yourself)).
	aCall
		createdAt: (DateAndTime fromString: '2026-12-07T10:00:05+01:00');
		output: (GtLWrappedObjectModel new model: 7).
	aCall := aServer
			addToolMessageForCall: (GtLFunctionToolCall new
					name: 'smalltalkCodeEvaluation';
					rawArguments: (Dictionary new
							at: 'code' put: '6 * 7';
							yourself)).
	aCall
		createdAt: (DateAndTime fromString: '2026-12-07T10:01:02+01:00');
		output: (GtLWrappedObjectModel new model: 42).
	aCall := aServer
			addToolMessageForCall: (GtLFunctionToolCall new
					id: 'toolu_bdrk_03';
					name: 'smalltalkCodeEvaluation';
					rawArguments: (Dictionary new
							at: 'code' put: '1 / 0';
							yourself)).
	aCall createdAt: (DateAndTime fromString: '2026-12-07T10:02:00+01:00').
	^ aServer
]

{ #category : 'fixtures' }
GtLAgentImagePackageExamples >> methodsOfPackageNamed: aName [
	"Its methods, extension methods included, or none when the package is not loaded."

	^ (self packageOrganizer packageNamed: aName ifAbsent: [ nil ])
		ifNil: [ #() ]
		ifNotNil: [ :aPackage | aPackage methods ]
]

{ #category : 'fixtures - tool calls' }
GtLAgentImagePackageExamples >> newerErrorRecordOf: aToolMessage [
	"The record newer gt4llm keeps for a tool that failed; older releases (v1.1.721) do not have its class."

	^ (self class environment at: #GtLMcpServerToolCallErrorRecord) new
		exception: (ZeroDivide new messageText: 'ZeroDivide');
		jsonRpc: (self toolsCallRequestWithId: aToolMessage toolCall id);
		toolMessage: aToolMessage;
		yourself
]

{ #category : 'examples - startup' }
GtLAgentImagePackageExamples >> portPlanAvoiding: thePorts [
	^ GtLPortPlan
		ranges: (OrderedDictionary new
				at: 'mcp' put: #(8300 8349);
				at: 'control' put: #(9300 9349);
				at: 'other' put: #(9400 9449);
				yourself)
		avoid: thePorts
]

{ #category : 'examples - restored processes' }
GtLAgentImagePackageExamples >> processThatSavedTheImage [
	"Built from contexts and never resumed: a DoIt that called the save, as the process looks that resumes from the snapshot."

	| aDoIt aSave |
	aDoIt := Context
			sender: nil
			receiver: nil
			method: (Smalltalk compiler evaluate: 'thisContext') method
			arguments: #().
	aSave := Context
			sender: aDoIt
			receiver: SessionManager default
			method: SessionManager >> #snapshot:andQuit:
			arguments: #(true true).
	^ Process forContext: aSave priority: 30
]

{ #category : 'examples - watchdog' }
GtLAgentImagePackageExamples >> pulseGoesOnAfterAFailedWriteAndSaysWhatFailed [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.1 a pulse write that fails (here the session folder is a file for a moment) does not end the pulse: the next pulse is written and says what failed, the one after is clean'>
	| aDirectory aWatchdog aPulse |
	aDirectory := FileSystem memory root / 'session'.
	aDirectory writeStreamDo: [ :aStream | aStream nextPutAll: 'not a folder' ].
	aWatchdog := GtLImageWatchdog sessionDirectory: aDirectory.
	aWatchdog writePulseSafely.
	self assert: (aWatchdog failure beginsWith: 'pulse: ').
	aDirectory delete.
	aDirectory ensureCreateDirectory.
	aWatchdog writePulseSafely.
	aPulse := GtLImagePulse readFromDirectory: aDirectory.
	self assert: (aPulse writeProblem beginsWith: 'pulse: ').
	self assert: aWatchdog failure isNil.
	aWatchdog writePulseSafely.
	self assert: (GtLImagePulse readFromDirectory: aDirectory) writeProblem isNil.
	^ aPulse
]

{ #category : 'private' }
GtLAgentImagePackageExamples >> sentRequestTo: aPort [
	| aSocket |
	aSocket := Socket newTCP.
	aSocket
		connectTo: NetNameResolver loopBackAddress
		port: aPort
		waitForConnectionFor: 2.
	aSocket
		sendData: 'GET / HTTP/1.1' , String crlf , 'Host: localhost' , String crlf , String crlf.
	^ aSocket
]

{ #category : 'examples - descriptor' }
GtLAgentImagePackageExamples >> sessionsDirectory [
	<gtExample>
	^ (FileSystem memory / 'workbench' / 'sessions') ensureCreateDirectory
]

{ #category : 'examples - spec' }
GtLAgentImagePackageExamples >> specRoundTripKeepsClientStep [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-1 a client step survives the JSON round trip'>
	| aSpec aCopy |
	aSpec := self specWithClientStep.
	aCopy := GtLWorkSessionSpec
			fromDictionary: (GtLCanonicalJson read: aSpec jsonString).
	self
		assert: (aCopy startupSteps collect: #label) asArray
		equals: (aSpec startupSteps collect: #label) asArray.
	self
		assert: aCopy startupSteps fourth source
		equals: self clientSandboxStep source.
	self assert: (aCopy serviceNamed: 'mcp') port equals: 8301.
	self
		assert: ((aCopy serviceNamed: 'mcp') serverNameFor: 8301)
		equals: 'worker_8301'.
	self assert: aCopy jsonString equals: aSpec jsonString.
	^ aCopy
]

{ #category : 'examples - spec' }
GtLAgentImagePackageExamples >> specWithClientStep [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-1 spec, not profile name'>
	| aSpec |
	aSpec := GtLWorkSessionSpec new
			profileName: 'Client profile';
			yourself.
	aSpec services
		add: (GtLServiceSpec mcp
				port: 8301;
				option: 'serverName' put: 'worker_<port>';
				yourself);
		add: (GtLServiceSpec control
				port: 8302;
				yourself).
	aSpec startupSteps
		add: GtLStopDuplicateServersAction new;
		add: (GtLStartMcpServerAction service: 'mcp');
		add: (GtLStartPharoLinkAction service: 'control');
		add: self clientSandboxStep;
		add: GtLMarkWorldsStartupAction new.
	self assert: aSpec startupSteps size equals: 5.
	^ aSpec
]

{ #category : 'examples - spec' }
GtLAgentImagePackageExamples >> specWithMissingStrategyClass [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-2 readers keep what they do not understand'>
	| aDictionary aSpec |
	aDictionary := self specWithClientStep asDictionary.
	aDictionary
		at: 'lifecycleHooks'
		put: {OrderedDictionary new
					at: 'class' put: 'ClientSnapshotHook';
					at: 'snapshotFile' put: 'changes.snapshot';
					yourself}.
	aSpec := GtLWorkSessionSpec fromDictionary: aDictionary.
	self assert: aSpec lifecycleHooks first isResolved not.
	self assert: aSpec unresolvedStrategies size equals: 1.
	self
		assert: ((aSpec problemsFor: nil) first includesSubstring: 'ClientSnapshotHook').
	self
		assert: (aSpec asDictionary at: 'lifecycleHooks')
		equals: (aDictionary at: 'lifecycleHooks').
	^ aSpec
]

{ #category : 'examples - startup' }
GtLAgentImagePackageExamples >> startupBindFallbackAvoidsPortsOfOtherWorkSessions [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.12 the bind fallback of an agent image skips the ports the portPlan says other work sessions claim, also those of stopped ones'>
	| aDirectory aRun aStatus |
	aDirectory := self
			descriptorDirectoryWithPortPlan: (self portPlanAvoiding: #(8300 8303 9300)).
	aRun := self
			agentImageStartupOn: aDirectory
			environment: (GtLFakeAgentImageEnvironment failingOn: #(8301 8302)).
	aRun runOnce.
	aStatus := GtLStartupStatus readFromDirectory: aDirectory.
	self assert: aStatus isReady.
	self assert: (aStatus boundPorts at: 'mcp') equals: 8304.
	self assert: (aStatus boundPorts at: 'control') equals: 9301.
	^ aStatus
]

{ #category : 'examples - startup' }
GtLAgentImagePackageExamples >> startupBindFallbackUsesTheRangeOfTheServiceKind [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.12 a service whose requested port is taken binds on a free port of the range of its kind, from the descriptor''s portPlan; the plan keeps the keys of a newer workbench'>
	| aPlan aDirectory aRun aStatus aDescriptor |
	aPlan := GtLPortPlan
			fromDictionary: ((self portPlanAvoiding: #()) asDictionary
					at: 'note' put: 'from a newer workbench';
					yourself).
	aDirectory := self descriptorDirectoryWithPortPlan: aPlan.
	aDescriptor := GtLWorkSessionDescriptor readFromDirectory: aDirectory.
	self
		assert: ((aDescriptor asDictionary at: 'portPlan') at: 'note')
		equals: 'from a newer workbench'.
	aRun := self
			agentImageStartupOn: aDirectory
			environment: (GtLFakeAgentImageEnvironment failingOn: #(8301 8302 8300)).
	aRun runOnce.
	aStatus := GtLStartupStatus readFromDirectory: aDirectory.
	self assert: aStatus isReady.
	self assert: (aStatus boundPorts at: 'mcp') equals: 8303.
	self assert: (aStatus boundPorts at: 'control') equals: 9300.
	^ aStatus
]

{ #category : 'examples - resilience' }
GtLAgentImagePackageExamples >> starvedHttpServerKeepsAtMostItsLimitAndAnswersTheRest503 [
	"A handler that never ends stands for one a busy process starves: its connection stays open. Each socket takes 3 entries of the external semaphore table; when it is full the image quits."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.5 starved http server keeps at most its limit and answers the rest503'>
	| aGate aServer theClients theAnswers |
	aGate := Semaphore new.
	aServer := (GtLGuardedHttpServer onPort: 0)
			maximumNumberOfConcurrentConnections: 2;
			delegate: (ZnValueDelegate
					with: [ :aRequest | 
						aGate waitTimeoutMilliseconds: 5000.
						ZnResponse ok: (ZnEntity text: 'late') ]);
			yourself.
	theClients := OrderedCollection new.
	[ aServer start.
	2 timesRepeat: [ theClients add: (self sentRequestTo: aServer port) ].
	self waitUntil: [ aServer connectionCount = 2 ].
	theAnswers := (1 to: 2)
			collect: [ :each | 
				| aClient |
				aClient := theClients add: (self sentRequestTo: aServer port).
				(aClient receiveDataTimeout: 2) lines first ] ]
		ensure: [ 4 timesRepeat: [ aGate signal ].
			theClients do: [ :each | each destroy ].
			aServer stop ].
	self assert: (theAnswers allSatisfy: [ :each | each includesSubstring: '503' ]).
	^ theAnswers
]

{ #category : 'examples - spec' }
GtLAgentImagePackageExamples >> strategyDictionaryNamingANonStrategyClass [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-1 agent-workbench/client-1.3 a descriptor cannot instantiate arbitrary classes'>
	| aStrategy |
	aStrategy := GtLTypedRecord
			fromSpecDictionary: (Dictionary new
					at: 'class' put: 'Smalltalk';
					yourself).
	self assert: aStrategy isResolved not.
	^ aStrategy
]

{ #category : 'fixtures - tool calls' }
GtLAgentImagePackageExamples >> toolsCallRequestWithId: anId [
	^ GtLMcpJsonRpc new
		method: 'tools/call';
		params: (Dictionary new
				at: 'name' put: 'smalltalkCodeEvaluation';
				at: '_meta'
					put: (Dictionary new
							at: 'claudecode/toolUseId' put: anId;
							yourself);
				yourself);
		yourself
]

{ #category : 'private' }
GtLAgentImagePackageExamples >> waitUntil: aBlock [
	| aDeadline |
	aDeadline := DateAndTime now + 2 seconds.
	[ aBlock value or: [ DateAndTime now > aDeadline ] ]
		whileFalse: [ (Delay forMilliseconds: 20) wait ]
]

{ #category : 'examples - resilience' }
GtLAgentImagePackageExamples >> watchdogSuspendsTheProcessItInterruptsAndTerminatesItOnRequest [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.2 watchdog suspends the process it interrupts and terminates it on request'>
	| aDirectory aWatchdog aProcess aReport |
	aDirectory := FileSystem memory root / 'session'.
	aDirectory ensureCreateDirectory.
	aWatchdog := GtLImageWatchdog sessionDirectory: aDirectory.
	aProcess := [ Semaphore new wait ] forkAt: 30 named: 'example busy process'.
	[ aWatchdog interrupt: aProcess at: DateAndTime now.
	aReport := GtLInterruptedProcess readFromDirectory: aDirectory.
	self assert: aProcess isSuspended.
	self
		assert: aReport summaryText
		equals: 'suspended example busy process at priority 30'.
	self
		assert: aWatchdog terminateInterrupted
		equals: 'terminated example busy process' ]
		ensure: [ GtLProcessTerminator terminate: aProcess ].
	self assert: (GtLInterruptedProcess readFromDirectory: aDirectory) isNil.
	^ aReport
]

{ #category : 'examples' }
GtLAgentImagePackageExamples >> workSessionButtonFollowsANewTitleAndColour [
	"The workbench writes a rename or another colour to the descriptor, then marks the worlds again with the title and the tint (GtLWorldMarking class>>#markingSource:title:tint:): the button takes its colour from the appearance the descriptor has now, darkens while hovered, and the dropdown's Title row says what the button says."

	<gtExample>
	<return: #BlScripter>
	<gtLRequirement: 'agent-workbench/client-8.2 a world marked again after a rename or a change of the work session''s colour shows the new title and the new colour on its work session button, and the new title in the dropdown''s Title row; the button darkens while hovered'>
	| aScripter aSpace aMarking anAppearance aDescriptor aButton |
	aScripter := self markedWorld.
	aSpace := aScripter space.
	aMarking := aScripter element userData at: GtLWorldMarking worldElementKey.
	anAppearance := GtLWorkSessionColorPalette default appearances second copy.
	self assert: anAppearance buttonColor ~= aMarking buttonColor.
	aDescriptor := GtLWorkSessionDescriptor
			readFromDirectory: aMarking info directory.
	aDescriptor
		title: 'Parser fix';
		appearance: anAppearance.
	GtLCanonicalJson
		write: aDescriptor asDictionary
		toFile: aMarking info directory / GtLWorkSessionDescriptor fileName.
	aMarking title: 'Parser fix' tint: anAppearance tint.
	aMarking mark: aSpace.
	aScripter pulse.
	aButton := (aScripter element query // #gtlWorkSessionButton) anyOne.
	self assert: aButton label asString equals: 'Parser fix'.
	self assert: aButton background paint color equals: anAppearance buttonColor.
	aScripter
		mouseMoveOverStep: [ :aStep | 
			aStep
				label: 'Hover the work session button';
				id: #gtlWorkSessionButton ].
	self
		assert: aButton background paint color
		equals: anAppearance buttonColor darker.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Open the work session button';
				id: #gtlWorkSessionButton ].
	aScripter pulseUntilReady.
	self
		assert: (aSpace root query // #gtlWorkSessionInfoTitle) anyOne text asString
		equals: 'Parser fix'.
	self
		assert: (aSpace root query // #gtlWorkSessionInfoId) anyOne text asString
		equals: 'fix-parser-k3x9'.
	^ aScripter
]

{ #category : 'examples' }
GtLAgentImagePackageExamples >> workSessionButtonTextReadsOnEveryMarkerColour [
	"The button is the marker colour darkened until white text on it has a contrast of at least 4.5 to 1; a colour already dark enough stays as it is."

	<gtExample>
	<return: #Array>
	<gtLRequirement: 'agent-workbench/client-8.2 the work session button of a world has the colour of the work session''s marker, darkened where needed so that its white text has a contrast of at least 4.5 to 1'>
	| theColors |
	theColors := GtLWorkSessionColorPalette default appearances
			collect: [ :each | each buttonColor ].
	self
		assert: (theColors
				allSatisfy: [ :each | (GtLWorkSessionAppearance contrastOfWhiteOn: each) >= 4.5 ]).
	self
		assert: (GtLWorkSessionAppearance colorForWhiteText: (Color fromHexString: '1F2937'))
		equals: (Color fromHexString: '1F2937').
	self
		assert: (GtLWorkSessionAppearance contrastOfWhiteOn: (Color fromHexString: 'F08C24'))
				< 4.5.
	self
		assert: (GtLWorkSessionAppearance contrastOfWhiteOn: GtLWorldMarking new buttonColor)
				>= 4.5.
	^ theColors
]

{ #category : 'examples - resilience' }
GtLAgentImagePackageExamples >> workSessionMcpServerListensOnTheLoopbackInterfaceOnly [
	"The MCP server of an agent image evaluates any code: it takes connections from this machine only."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-4.2 the MCP server the startup starts listens on 127.0.0.1 only'>
	| aServer anAddress |
	aServer := GtLWorkSessionMcpServer new
			port: 0;
			yourself.
	[ aServer start.
	anAddress := aServer server serverSocket localAddress ]
		ensure: [ aServer stop ].
	self assert: anAddress equals: #[127 0 0 1].
	^ anAddress
]

{ #category : 'examples' }
GtLAgentImagePackageExamples >> worldButtonOpensADropdownWithTheSessionAndItsActions [
	<gtExample>
	<return: #BlScripter>
	<gtLRequirement: 'agent-workbench/client-8.2 the work session button of an agent image''s world opens a dropdown: it shows the title, id, folder, ports, workbench, agent and state the image knows from its startup, and the actions that make sense inside the agent image (session folder, copy id, services and startup)'>
	| aScripter aSpace theIds |
	aScripter := self markedWorld.
	aSpace := aScripter space.
	self
		assert: aSpace title
		equals: (aScripter element userData at: GtLWorldMarking worldElementKey) title.
	aScripter
		clickStep: [ :s | 
			s
				label: 'Open the work session button';
				id: #gtlWorkSessionButton ].
	aScripter pulseUntilReady.
	self
		assert: (aSpace root query // #gtlWorkSessionInfoId) anyOne text asString
		equals: 'fix-parser-k3x9'.
	self
		assert: (aSpace root query // #gtlWorkSessionInfoPorts) anyOne text asString
		equals: 'mcp 8301, control 8302'.
	self
		assert: (aSpace root query // #gtlWorkSessionInfoState) anyOne text asString
		equals: 'ready'.
	theIds := #(#'agent-image-open-folder' #'agent-image-copy-id' #'agent-image-inspect-startup').
	self
		assert: (theIds allSatisfy: [ :each | (aSpace root query // each) isNotEmpty ]).
	^ aScripter
]

{ #category : 'examples - worlds' }
GtLAgentImagePackageExamples >> worldMarkingTitlesTheWindowWithTheTitleAndTheId [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-8.2 an agent image''s window title carries the session''s title and its id; a rename from the workbench image keeps the id; an image the startup did not mark keeps the plain title'>
	| aMarking aPlain |
	aMarking := GtLWorldMarking new
			info: (GtLAgentImageInfo agentImageStartup: self agentImageStartupReachesClientStep);
			yourself.
	aMarking title: 'Fix the parser' tint: (Color fromHexString: 'E8F0FE').
	self assert: aMarking title equals: 'GT — Fix the parser · fix-parser-k3x9'.
	aMarking title: 'Parser fix' tint: (Color fromHexString: 'E8F0FE').
	self assert: aMarking title equals: 'GT — Parser fix · fix-parser-k3x9'.
	aMarking title: 'fix-parser-k3x9' tint: nil.
	self assert: aMarking title equals: 'GT — fix-parser-k3x9'.
	aPlain := GtLWorldMarking new.
	aPlain title: 'Fix the parser' tint: nil.
	self assert: aPlain title equals: 'GT — Fix the parser'.
	^ aMarking
]

{ #category : 'examples' }
GtLAgentImagePackageExamples >> worldSavedWithAnOlderLabelShowsTheWorkSessionButtonInstead [
	<gtExample>
	<return: #BlScripter>
	<gtLRequirement: 'agent-workbench/client-8.2 agent-workbench/rule-27 a world saved by an earlier agent-image package keeps the label that package put on its top bar (an element with the id gtlWorkSessionLabel); marking it removes that label and shows the work session button in the toolbar, once, however often it is marked'>
	| aMarking aScripter aSpace |
	aMarking := GtLWorldMarking new
			info: (GtLAgentImageInfo agentImageStartup: self agentImageStartupReachesClientStep);
			yourself.
	aMarking title: 'Fix the parser' tint: (Color fromHexString: 'E8F0FE').
	aScripter := BlScripter new
			extent: 1300 @ 500;
			element: GtLPlainWorldElement new;
			yourself.
	aSpace := aScripter space.
	aSpace root
		addChild: (BrLabel new
				id: #gtlWorkSessionLabel;
				aptitude: BrGlamorousLabelAptitude new;
				text: 'GT — Fix the parser').
	aMarking mark: aSpace.
	aMarking mark: aSpace.
	aScripter pulse.
	self assert: (aSpace root query // #gtlWorkSessionLabel) isEmpty.
	self assert: (aSpace root query // #gtlWorkSessionButton) all size equals: 1.
	^ aScripter
]
