"
I am the examples of the session package at work: specs and descriptors round-trip through JSON (unknown keys kept, newer formats read-only), and the startup run of a session image (client step reached, fatal failure, second run skipped, bind fallback). All run on a memory file system with GtLFakeServiceBinder.
"
Class {
	#name : 'GtLWorkbenchSessionExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Session-Examples',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Examples'
}

{ #category : 'examples - resilience' }
GtLWorkbenchSessionExamples >> aProcessRunningEvaluatedCodeIsTakenForRestored [
	"The startup run looks before it forks anything: then only a snapshot can have brought back a process with a DoIt in its stack. A process of the image's own code is not one, nor the process that saved the image and now runs its startup."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.10 a process running evaluated code is taken for restored'>
	| anEvaluated anOwn aSaving anEnvironment theAnswers |
	anEvaluated := Smalltalk compiler
			evaluate: '[ Semaphore new wait ] forkAt: 30 named: ''example evaluated request'''.
	anOwn := [ Semaphore new wait ] forkAt: 30 named: 'example own process'.
	aSaving := self processThatSavedTheImage.
	anEnvironment := GtLSessionImageEnvironment new.
	(Delay forMilliseconds: 10) wait.
	[ theAnswers := {anEnvironment isRestoredEvaluation: anEvaluated.
			anEnvironment isRestoredEvaluation: anOwn.
			anEnvironment isRestoredEvaluation: aSaving} ]
		ensure: [ anEvaluated terminate.
			anOwn terminate ].
	self assert: theAnswers equals: #(true false false).
	^ theAnswers
]

{ #category : 'examples - spec' }
GtLWorkbenchSessionExamples >> clientSandboxStep [
	<gtExample>
	^ GtLBlockStartupStep
		label: 'Turn off outside connections'
		source: '[ :aRun | aRun keep: true as: ''sandboxed'' ]'
]

{ #category : 'examples - descriptor' }
GtLWorkbenchSessionExamples >> descriptor [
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
GtLWorkbenchSessionExamples >> descriptorDirectory [
	<gtExample>
	^ self descriptorDirectoryOf: self descriptor
]

{ #category : 'examples - startup' }
GtLWorkbenchSessionExamples >> descriptorDirectoryOf: aDescriptor [
	| aDirectory |
	aDirectory := (self sessionsDirectory / 'fix-parser-k3x9')
			ensureCreateDirectory.
	(GtLAtomicFile on: aDirectory / GtLWorkSessionDescriptor fileName)
		writeJson: aDescriptor asDictionary.
	^ aDirectory
]

{ #category : 'examples - startup' }
GtLWorkbenchSessionExamples >> descriptorDirectoryWithPortPlan: aPortPlan [
	| aDescriptor |
	aDescriptor := self descriptor.
	aDescriptor portPlan: aPortPlan.
	^ self descriptorDirectoryOf: aDescriptor
]

{ #category : 'examples - descriptor' }
GtLWorkbenchSessionExamples >> descriptorKeepsUnknownKeys [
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
GtLWorkbenchSessionExamples >> descriptorOfNewerFormatIsReadOnly [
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
				, ' is newer than '
				, GtLWorkSessionDescriptor currentFormatVersion printString , ': read-only'.
	self assert: aDescriptor spec startupSteps notEmpty.
	self
		assert: (aDescriptor spec allStrategies allSatisfy: [ :each | each isResolved ]).
	^ aDescriptor
]

{ #category : 'examples - descriptor' }
GtLWorkbenchSessionExamples >> descriptorReadBack [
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

{ #category : 'examples - tool calls' }
GtLWorkbenchSessionExamples >> executedToolCallFailureShowsItsError [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.14 a tool call that failed in the session image shows its error, from the error record of newer gt4llm and from the request record of older releases, which only carries the tool use id'>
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
GtLWorkbenchSessionExamples >> executedToolCallLeadsToItsToolMessage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.14 the manager inspects the tool message gt4llm keeps for an executed call itself: of its views, Arguments, Message Data and Message JSON render through PharoLink, and in the session image the Facts of the call lead to it'>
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
GtLWorkbenchSessionExamples >> executedToolCallsFallBackToNameArgumentsAndTime [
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
GtLWorkbenchSessionExamples >> executedToolCallsFindTheCallByToolUseId [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.14 the session image finds the tool call its MCP server ran by the tool use id Claude Code sends, on the port of its server'>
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

{ #category : 'examples - startup' }
GtLWorkbenchSessionExamples >> heartbeatEndsWithItsVmSession [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-4.1 the heartbeat of a startup run belongs to its VM session: the heartbeat a snapshot brought back does not beat in the next VM session, the run of that VM session ends it, and the status file names the new VM session'>
	| aDirectory anEnvironment aRestored aGhost aNext aVmSessionId aStatus |
	aDirectory := self descriptorDirectory.
	anEnvironment := GtLFakeSessionImageEnvironment new.
	aRestored := (self startupRunOn: aDirectory environment: anEnvironment)
			runOnce;
			startHeartbeat;
			yourself.
	aGhost := aRestored heartbeatProcess.
	self assert: aRestored status isReady.
	self assert: aRestored beatsInThisVmSession not.
	aVmSessionId := Smalltalk session id asString.
	aNext := (self startupRunOn: aDirectory environment: anEnvironment)
			vmSessionId: aVmSessionId;
			processIdentity: ((GtLProcessIdentity pid: 4343 startTime: 'Wed Dec  2 04:00:00 2026')
					vmSessionId: aVmSessionId;
					yourself);
			runOnce;
			yourself.
	self assert: aGhost isTerminated.
	self assert: aRestored heartbeatProcess isNil.
	self assert: aNext beatsInThisVmSession.
	aStatus := GtLImageStatus readFromDirectory: aDirectory.
	self assert: aStatus identity vmSessionId equals: aVmSessionId.
	self assert: aStatus identity pid equals: 4343.
	^ aStatus
]

{ #category : 'examples - resilience' }
GtLWorkbenchSessionExamples >> interruptRequestOfAnEarlierVmSessionSuspendsNothing [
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

{ #category : 'examples - resilience' }
GtLWorkbenchSessionExamples >> mcpServerOnATakenPortFailsInItsCallerAndLeavesNoListener [
	"The startup run's port fallback sees the failure only when the bind happens in its own process; an unhandled bind failure in the server's listener ended a headless image."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.6 mcp server on ataken port fails in its caller and leaves no listener'>
	| aHolder aServer aFailure |
	aHolder := Socket newTCP.
	aServer := GtLSessionMcpServer new.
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
GtLWorkbenchSessionExamples >> mcpServerWithHistory [
	"An MCP server of a session image with three calls as gt4llm keeps them: one Claude Code sent with its tool use id, one of a client that sends none, and one that failed."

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

{ #category : 'fixtures - tool calls' }
GtLWorkbenchSessionExamples >> newerErrorRecordOf: aToolMessage [
	"The record newer gt4llm keeps for a tool that failed; older releases (v1.1.721) do not have its class."

	^ (self class environment at: #GtLMcpServerToolCallErrorRecord) new
		exception: (ZeroDivide new messageText: 'ZeroDivide');
		jsonRpc: (self toolsCallRequestWithId: aToolMessage toolCall id);
		toolMessage: aToolMessage;
		yourself
]

{ #category : 'examples - startup' }
GtLWorkbenchSessionExamples >> portPlanAvoiding: thePorts [
	^ GtLPortPlan
		ranges: (OrderedDictionary new
				at: 'mcp' put: #(8300 8349);
				at: 'control' put: #(9300 9349);
				at: 'other' put: #(9400 9449);
				yourself)
		avoid: thePorts
]

{ #category : 'examples - restored processes' }
GtLWorkbenchSessionExamples >> processThatSavedTheImage [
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
GtLWorkbenchSessionExamples >> pulseGoesOnAfterAFailedWriteAndSaysWhatFailed [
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
GtLWorkbenchSessionExamples >> sentRequestTo: aPort [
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

{ #category : 'examples' }
GtLWorkbenchSessionExamples >> sessionPackageNeedsNoMethodOfTheManagerPackage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-27 a session image loads only the session package, so none of its methods may send a selector that only the manager package implements, or name a class of the manager package'>
	| aSession aManager theManagerSelectors theElsewhere theGaps |
	aSession := 'Gt4Llm-Workbench-Session' asPackage.
	aManager := 'Gt4Llm-Workbench' asPackage.
	theManagerSelectors := (aManager methods collect: [ :each | each selector ])
			asSet.
	theElsewhere := Set new.
	SystemNavigation default
		allBehaviorsDo: [ :aBehavior | 
			aBehavior
				methodsDo: [ :each | 
					((theManagerSelectors includes: each selector) and: [ each package ~~ aManager ])
						ifTrue: [ theElsewhere add: each selector ] ] ].
	theGaps := OrderedCollection new.
	aSession methods
		do: [ :aMethod | 
			((aMethod ast allChildren select: [ :each | each isMessage ])
				collect: [ :each | each selector ]
				as: Set)
				do: [ :aSelector | 
					((theManagerSelectors includes: aSelector)
						and: [ (theElsewhere includes: aSelector) not ])
						ifTrue: [ theGaps add: aMethod printString , ' sends #' , aSelector ] ].
			({aMethod} , aMethod allBlocks asArray flatCollect: [ :each | each literals ])
				do: [ :aLiteral | 
					(aLiteral isVariableBinding
						and: [ aLiteral value isClass and: [ aLiteral value package == aManager ] ])
						ifTrue: [ theGaps add: aMethod printString , ' names ' , aLiteral key ] ] ].
	self
		assert: theGaps isEmpty
		description: [ 'the session package needs the manager package: ' , (', ' join: theGaps) ].
	^ theGaps
]

{ #category : 'examples - descriptor' }
GtLWorkbenchSessionExamples >> sessionsDirectory [
	<gtExample>
	^ (FileSystem memory / 'workbench' / 'sessions') ensureCreateDirectory
]

{ #category : 'examples - spec' }
GtLWorkbenchSessionExamples >> specRoundTripKeepsClientStep [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-1 a client step survives the JSON round trip'>
	| aSpec aCopy |
	aSpec := self specWithClientStep.
	aCopy := GtLWorkSessionSpec
			fromDictionary: (GtLAtomicFile jsonFromString: aSpec jsonString).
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
GtLWorkbenchSessionExamples >> specWithClientStep [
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
		add: GtLStopDuplicateServersStep new;
		add: (GtLStartMcpServerStep service: 'mcp');
		add: (GtLStartPharoLinkStep service: 'control');
		add: self clientSandboxStep;
		add: GtLMarkWorldsStep new.
	self assert: aSpec startupSteps size equals: 5.
	^ aSpec
]

{ #category : 'examples - spec' }
GtLWorkbenchSessionExamples >> specWithMissingStrategyClass [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-2 readers keep what they do not understand'>
	| aDictionary aSpec |
	aDictionary := self specWithClientStep asDictionary.
	aDictionary
		at: 'managerHooks'
		put: {OrderedDictionary new
					at: 'class' put: 'ClientSnapshotHook';
					at: 'snapshotFile' put: 'changes.snapshot';
					yourself}.
	aSpec := GtLWorkSessionSpec fromDictionary: aDictionary.
	self assert: aSpec managerHooks first isResolved not.
	self assert: aSpec unresolvedStrategies size equals: 1.
	self
		assert: ((aSpec problemsFor: nil) first includesSubstring: 'ClientSnapshotHook').
	self
		assert: (aSpec asDictionary at: 'managerHooks')
		equals: (aDictionary at: 'managerHooks').
	^ aSpec
]

{ #category : 'examples - startup' }
GtLWorkbenchSessionExamples >> startupBindFallbackAvoidsPortsOfOtherWorkSessions [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.12 the bind fallback of a session image skips the ports the portPlan says other work sessions claim, also those of stopped ones'>
	| aDirectory aRun aStatus |
	aDirectory := self
			descriptorDirectoryWithPortPlan: (self portPlanAvoiding: #(8300 8303 9300)).
	aRun := self
			startupRunOn: aDirectory
			environment: (GtLFakeSessionImageEnvironment failingOn: #(8301 8302)).
	aRun runOnce.
	aStatus := GtLImageStatus readFromDirectory: aDirectory.
	self assert: aStatus isReady.
	self assert: (aStatus boundPorts at: 'mcp') equals: 8304.
	self assert: (aStatus boundPorts at: 'control') equals: 9301.
	^ aStatus
]

{ #category : 'examples - startup' }
GtLWorkbenchSessionExamples >> startupBindFallbackUsesTheRangeOfTheServiceKind [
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
			startupRunOn: aDirectory
			environment: (GtLFakeSessionImageEnvironment failingOn: #(8301 8302 8300)).
	aRun runOnce.
	aStatus := GtLImageStatus readFromDirectory: aDirectory.
	self assert: aStatus isReady.
	self assert: (aStatus boundPorts at: 'mcp') equals: 8303.
	self assert: (aStatus boundPorts at: 'control') equals: 9300.
	^ aStatus
]

{ #category : 'examples - startup' }
GtLWorkbenchSessionExamples >> startupRunBindFallback [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-4.5 bind failure falls back to another port of the range and reports it'>
	| aDirectory aRun aStatus |
	aDirectory := self
			descriptorDirectoryWithPortPlan: (self portPlanAvoiding: #(8302)).
	aRun := self
			startupRunOn: aDirectory
			environment: (GtLFakeSessionImageEnvironment failingOn: #(8301 8300)).
	aRun runOnce.
	aStatus := GtLImageStatus readFromDirectory: aDirectory.
	self assert: aStatus isReady.
	self assert: (aStatus boundPorts at: 'mcp') equals: 8303.
	self
		assert: (aRun logLines
				anySatisfy: [ :each | each includesSubstring: 'could not bind mcp on 8301' ]).
	^ aStatus
]

{ #category : 'examples' }
GtLWorkbenchSessionExamples >> startupRunBindFallbackGoesPastTheFirstTenFreePorts [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-4.5 a service binds on any free port of the range, also after the first ten free ports failed'>
	| aDirectory aRun aStatus |
	aDirectory := self
			descriptorDirectoryWithPortPlan: (self portPlanAvoiding: #(8302)).
	aRun := self
			startupRunOn: aDirectory
			environment: (GtLFakeSessionImageEnvironment failingOn: #(8300 8301) , (8303 to: 8312) asArray).
	aRun runOnce.
	aStatus := GtLImageStatus readFromDirectory: aDirectory.
	self assert: aStatus isReady.
	self assert: (aStatus boundPorts at: 'mcp') equals: 8313.
	self assert: (aStatus boundPorts at: 'control') equals: 8302.
	^ aStatus
]

{ #category : 'examples' }
GtLWorkbenchSessionExamples >> startupRunConfirmsItsIdentityInItsStatusFileOnly [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 agent-workbench/rule-10 workbench.lock is the manager''s file; the session image confirms its identity and VM session id in its status file only'>
	| aDirectory aRun aStatus |
	aDirectory := self descriptorDirectory.
	(aDirectory / 'image') ensureCreateDirectory.
	aRun := self startupRunOn: aDirectory environment: GtLFakeSessionImageEnvironment new.
	aRun runOnce.
	self assert: (aDirectory / 'image' / GtLInstallationLock fileName) exists not.
	self assert: (aDirectory / GtLInstallationLock fileName) exists not.
	aStatus := GtLImageStatus readFromDirectory: aDirectory.
	self
		assert: (aStatus identity
				isSameAs: (GtLProcessIdentity pid: 4242 startTime: 'Wed Dec  2 03:30:00 2026')).
	self assert: aStatus identity vmSessionId equals: 'vm-session-1'.
	^ aStatus
]

{ #category : 'examples - startup' }
GtLWorkbenchSessionExamples >> startupRunFatalFailure [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-6 a fatal startup failure fails the run and skips the rest'>
	| aDirectory aDescriptor aRun aStatus |
	aDirectory := (self sessionsDirectory / 'failing-a1b2') ensureCreateDirectory.
	aDescriptor := self descriptor.
	aDescriptor spec startupSteps
		add: (GtLBlockStartupStep
				label: 'Load client code'
				source: '[ :aRun | aRun error: ''client package missing'' ]')
		beforeIndex: 2.
	(GtLAtomicFile on: aDirectory / GtLWorkSessionDescriptor fileName)
		writeJson: aDescriptor asDictionary.
	aRun := self startupRunOn: aDirectory environment: GtLFakeSessionImageEnvironment new.
	aRun runOnce.
	aStatus := GtLImageStatus readFromDirectory: aDirectory.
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
GtLWorkbenchSessionExamples >> startupRunListsTheEvaluationsItsSnapshotBroughtBack [
	"A process that was busy or blocked in evaluated code when the image was saved comes back at every start."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.10 startup run lists the evaluations its snapshot brought back'>
	| aDirectory aRestored anEnvironment aRun aStatus |
	aDirectory := self descriptorDirectory.
	aRestored := [ Semaphore new wait ] forkAt: 30 named: 'agent request'.
	anEnvironment := GtLFakeSessionImageEnvironment new restoredProcesses: {aRestored}.
	aRun := self startupRunOn: aDirectory environment: anEnvironment.
	[ aRun runOnce ] ensure: [ aRestored terminate ].
	aStatus := GtLImageStatus readFromDirectory: aDirectory.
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
GtLWorkbenchSessionExamples >> startupRunOn: aDirectory environment: anEnvironment [
	^ GtLStartupRun new
		descriptor: (GtLWorkSessionDescriptor readFromDirectory: aDirectory);
		sessionDirectory: aDirectory;
		vmSessionId: 'vm-session-1';
		processIdentity: ((GtLProcessIdentity pid: 4242 startTime: 'Wed Dec  2 03:30:00 2026')
				vmSessionId: 'vm-session-1';
				yourself);
		imageEnvironment: anEnvironment;
		completedRuns: Set new;
		yourself
]

{ #category : 'examples - startup' }
GtLWorkbenchSessionExamples >> startupRunReachesClientStep [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-1 agent-workbench/client-4.3 the client step reaches the image startup run; re-runnable from the descriptor alone'>
	| aDirectory aRun aStatus |
	aDirectory := self descriptorDirectory.
	aRun := self startupRunOn: aDirectory environment: GtLFakeSessionImageEnvironment new.
	aRun runOnce.
	self assert: (aRun keptObjects at: 'sandboxed').
	aStatus := GtLImageStatus readFromDirectory: aDirectory.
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
GtLWorkbenchSessionExamples >> startupRunRecordsStepTimesAndWritesItsTrace [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-4.2 the session image''s startup run gives its steps times and writes logs/startup.jsonl, one line per step'>
	| aDirectory aRun theLines aFirstLine |
	aDirectory := self descriptorDirectory.
	aRun := self startupRunOn: aDirectory environment: GtLFakeSessionImageEnvironment new.
	aRun runOnce.
	aRun steps
		do: [ :each | 
			self assert: (aRun recordOf: each) startedAt notNil.
			self assert: (aRun recordOf: each) endedAt notNil ].
	theLines := (aDirectory / 'logs' / 'startup.jsonl') contents lines.
	self assert: theLines size equals: aRun steps size.
	aFirstLine := NeoJSONReader fromString: theLines first.
	self assert: (aFirstLine at: 'step') equals: aRun steps first label.
	self assert: (aFirstLine at: 'state') equals: 'done'.
	self assert: (aFirstLine at: 'vmSession') equals: 'vm-session-1'.
	self assert: (aFirstLine includesKey: 'startedAt').
	^ aRun
]

{ #category : 'examples - restored processes' }
GtLWorkbenchSessionExamples >> startupRunSuspendsTheRestoredProcessesAndHoldsThemForResumeOrTerminate [
	"Suspended on request, a restored process stays in the image: it can be resumed, or suspended again and terminated. The status file says which state each one is in."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.10 startup run suspends the restored processes and holds them for resume or terminate'>
	| aDirectory aRestored aRun theAnswers |
	aDirectory := self descriptorDirectory.
	aRestored := [ Semaphore new wait ] forkAt: 30 named: 'agent request'.
	aRun := self
			startupRunOn: aDirectory
			environment: (GtLFakeSessionImageEnvironment new restoredProcesses: {aRestored}).
	theAnswers := OrderedCollection new.
	[ aRun runOnce.
	theAnswers add: aRun suspendRestoredProcesses.
	theAnswers add: aRestored isSuspended.
	theAnswers
		add: ((GtLImageStatus readFromDirectory: aDirectory) restoredProcesses first
				at: 'state').
	theAnswers add: aRun resumeRestoredProcesses.
	theAnswers add: aRestored isSuspended.
	theAnswers add: aRun terminateRestoredProcesses.
	theAnswers add: aRun suspendRestoredProcesses.
	theAnswers add: aRun terminateRestoredProcesses.
	theAnswers add: aRestored isTerminated ] ensure: [ aRestored terminate ].
	self
		assert: theAnswers asArray
		equals: #('suspended 1: agent request' true 'suspended' 'running 1: agent request' false 'no restored process is suspended' 'suspended 1: agent request' 'terminated 1: agent request' true).
	^ theAnswers
]

{ #category : 'examples - startup' }
GtLWorkbenchSessionExamples >> startupRunTwiceRunsOnce [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-6 the startup DoIt evaluated twice runs the steps once per VM session'>
	| aDirectory anEnvironment aCompletedRuns aSecondRun |
	aDirectory := self descriptorDirectory.
	anEnvironment := GtLFakeSessionImageEnvironment new.
	aCompletedRuns := Set new.
	(self startupRunOn: aDirectory environment: anEnvironment)
		completedRuns: aCompletedRuns;
		runOnce.
	aSecondRun := (self startupRunOn: aDirectory environment: anEnvironment)
			completedRuns: aCompletedRuns;
			runOnce;
			yourself.
	self
		assert: anEnvironment startedServers asArray
		equals: #('mcp:8301' 'pharoLink:8302').
	self
		assert: (aSecondRun logLines last includesSubstring: 'skipped a second run').
	^ aSecondRun
]

{ #category : 'examples' }
GtLWorkbenchSessionExamples >> startupRunWritesQuittingWhenItsImageQuits [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.3 the session image writes the state quitting into its status file at its own shut-down, in its VM session only, so that the manager tells a quit from a crash'>
	| aDirectory aRun aStatus |
	aDirectory := self descriptorDirectory.
	(aDirectory / 'image') ensureCreateDirectory.
	aRun := self startupRunOn: aDirectory environment: GtLFakeSessionImageEnvironment new.
	aRun runOnce.
	self assert: aRun isOfThisVmSession not.
	aRun noteQuitting.
	aStatus := GtLImageStatus readFromDirectory: aDirectory.
	self assert: aStatus isQuitting.
	self
		assert: (aStatus
				isOf: (GtLProcessIdentity pid: 4242 startTime: 'Wed Dec  2 03:30:00 2026')).
	^ aStatus
]

{ #category : 'examples - resilience' }
GtLWorkbenchSessionExamples >> starvedHttpServerKeepsAtMostItsLimitAndAnswersTheRest503 [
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
GtLWorkbenchSessionExamples >> strategyDictionaryNamingANonStrategyClass [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-1 agent-workbench/client-1.3 a descriptor cannot instantiate arbitrary classes'>
	| aStrategy |
	aStrategy := GtLWorkbenchStrategy
			fromSpecDictionary: (Dictionary new
					at: 'class' put: 'Smalltalk';
					yourself).
	self assert: aStrategy isResolved not.
	^ aStrategy
]

{ #category : 'fixtures - tool calls' }
GtLWorkbenchSessionExamples >> toolsCallRequestWithId: anId [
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
GtLWorkbenchSessionExamples >> waitUntil: aBlock [
	| aDeadline |
	aDeadline := DateAndTime now + 2 seconds.
	[ aBlock value or: [ DateAndTime now > aDeadline ] ]
		whileFalse: [ (Delay forMilliseconds: 20) wait ]
]

{ #category : 'examples - resilience' }
GtLWorkbenchSessionExamples >> watchdogSuspendsTheProcessItInterruptsAndTerminatesItOnRequest [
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
		ensure: [ aProcess isTerminated ifFalse: [ aProcess terminate ] ].
	self assert: (GtLInterruptedProcess readFromDirectory: aDirectory) isNil.
	^ aReport
]

{ #category : 'examples - worlds' }
GtLWorkbenchSessionExamples >> worldLabelOpensADropdownWithTheSessionAndItsActions [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-8.2 the label on the top bar of a session image''s world is a dropdown: it shows the title, id, folder, ports, workbench, agent and state the image knows from its startup, and the actions that make sense inside the session image (session folder, copy id, services and startup)'>
	| aMarking aScripter aSpace theIds |
	aMarking := GtLWorldMarking new
			info: (GtLSessionImageInfo startupRun: self startupRunReachesClientStep);
			yourself.
	aMarking title: 'Fix the parser' tint: (Color fromHexString: 'E8F0FE').
	aScripter := BlScripter new.
	aScripter element: (BlElement new size: 900 @ 500).
	aSpace := aScripter space.
	aMarking mark: aSpace.
	self assert: aSpace title equals: aMarking title.
	aScripter pulse.
	aScripter
		clickStep: [ :s | 
			s
				label: 'Open the session label';
				onSpaceRoot;
				id: #gtlWorkSessionLabel ].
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
	theIds := #(#'session-image-open-folder' #'session-image-copy-id' #'session-image-inspect-startup').
	self
		assert: (theIds allSatisfy: [ :each | (aSpace root query // each) isNotEmpty ]).
	^ aScripter
]

{ #category : 'examples - worlds' }
GtLWorkbenchSessionExamples >> worldMarkingTitlesTheWindowWithTheTitleAndTheId [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-8.2 a session image''s window title carries the session''s title and its id; a rename from the manager keeps the id; an image the startup did not mark keeps the plain title'>
	| aMarking aPlain |
	aMarking := GtLWorldMarking new
			info: (GtLSessionImageInfo startupRun: self startupRunReachesClientStep);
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
GtLWorkbenchSessionExamples >> worldSavedWithAnOlderLabelIsMarkedWithTheNewOne [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-8.2 agent-workbench/rule-27 a world saved by an earlier session package keeps its old top-bar label (a plain BrLabel with the same id); marking it replaces that label with the session dropdown, once, instead of sending the old element the new API'>
	| aMarking aScripter aSpace theLabels |
	aMarking := GtLWorldMarking new
			info: (GtLSessionImageInfo startupRun: self startupRunReachesClientStep);
			yourself.
	aMarking title: 'Fix the parser' tint: (Color fromHexString: 'E8F0FE').
	aScripter := BlScripter new.
	aScripter element: (BlElement new size: 900 @ 500).
	aSpace := aScripter space.
	aSpace root
		addChild: (BrLabel new
				id: #gtlWorkSessionLabel;
				aptitude: BrGlamorousLabelAptitude new;
				text: 'GT — Fix the parser').
	aMarking mark: aSpace.
	aMarking mark: aSpace.
	aScripter pulse.
	theLabels := (aSpace root query // #gtlWorkSessionLabel) all.
	self assert: theLabels size equals: 1.
	self assert: (theLabels first isKindOf: BrButton).
	^ aScripter
]
