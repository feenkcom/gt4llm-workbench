"
I am the examples of the workbench model. They run on a memory file system with a fake operating system (GtLFakeProcessRunner): no process is started, no socket opened, no terminal opened.
"
Class {
	#name : 'GtLWorkbenchExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'work sessions' }
GtLWorkbenchExamples >> brokenDescriptorIsAProblemRow [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-1.3 agent-workbench/rule-5 an unreadable descriptor is a problem row, not an error'>
	| aWorkbench aDirectory aRow |
	aWorkbench := self memoryWorkbench.
	aDirectory := (aWorkbench layout sessionsDirectory / 'broken-0001')
			ensureCreateDirectory.
	aDirectory / 'session.json'
		writeStreamDo: [ :aStream | aStream nextPutAll: '{"formatVersion": 2, "spec": ' ].
	aWorkbench refresh.
	aRow := aWorkbench workSessions first.
	self assert: aRow name equals: 'broken-0001'.
	self assert: aRow status state equals: GtLWorkSessionState descriptorProblem.
	self assert: (aRow status allows: #delete).
	self assert: (aRow status allows: #startImage) not.
	^ aRow
]

{ #category : 'profiles' }
GtLWorkbenchExamples >> builtInProfiles [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 built-in profiles by pragma; New session starts from the local build, quick start from the release'>
	| theProfiles aWorkbench |
	theProfiles := GtLWorkbenchProfile builtIns.
	self
		assert: theProfiles first name
		equals: 'GT local build + Claude in Terminal'.
	self
		assert: (theProfiles collect: [ :each | each name ]) asSet size
		equals: theProfiles size.
	self assert: (theProfiles select: [ :each | each hasAgent ]) size >= 2.
	self
		assert: (theProfiles
				allSatisfy: [ :each | 
					(each template problemsFor: nil) isEmpty
						or: [ #(#existingInstallation #copyOfInstallation)
								includes: each template imageSource formChoice ] ]).
	aWorkbench := GtLWorkbench
			root: FileSystem memory / 'workbench'
			environment: (self fakeEnvironmentWithHome: FileSystem memory / 'home').
	self
		assert: aWorkbench newRequest profile name
		equals: 'GT local build + Claude in Terminal'.
	self
		assert: aWorkbench quickStartProfile name
		equals: 'GT release + Claude in Terminal'.
	^ theProfiles
]

{ #category : 'work sessions' }
GtLWorkbenchExamples >> cancelStopsTheChildProcess [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 agent-workbench/client-3.8 cancel stops the child processes of the running step'>
	| aWorkbench anOperation aRunner aWaiter |
	aWorkbench := self memoryWorkbench.
	aRunner := aWorkbench environment processRunner.
	aRunner longBehavior: #hangs.
	aWaiter := GtLWaiter new
			pollInterval: 20 milliSeconds;
			yourself.
	aWorkbench environment
		scheduler: GtLBackgroundScheduler new;
		waiter: aWaiter.
	anOperation := aWorkbench
			create: ((GtLWorkSessionRequest
					workbench: aWorkbench
					profile: GtLWorkbenchProfile releaseWithClaudeInTerminal)
					title: 'Cancel me';
					yourself).
	[ self
		assert: (aWaiter
				waitUntil: [ (aRunner processesOfKind: #long) notEmpty ]
				timeout: 3 seconds) ] ensure: [ anOperation workSession cancel ].
	self assert: (aWaiter waitUntil: [ anOperation isEnded ] timeout: 3 seconds).
	self assert: anOperation isCancelled.
	self assert: (aRunner processesOfKind: #long) isEmpty.
	self assert: anOperation workSession isBusy not.
	^ anOperation
]

{ #category : 'fixtures' }
GtLWorkbenchExamples >> commandLineOf: aWorkSession [
	"The line of the current run's wrapper script that starts the agent."

	^ (aWorkSession fileNamed: 'launch-' , aWorkSession currentRun launchId , '.sh')
		contents lines detect: [ :each | each beginsWith: 'exec ' ]
]

{ #category : 'agents' }
GtLWorkbenchExamples >> conversationTranscriptLines [
	"Two turns as Claude Code writes them: the first with a text, a failed Bash call, an MCP call and the answer; the second still running its first tool call."

	^ {'{"type":"user","timestamp":"2026-12-02T10:00:00Z","message":{"role":"user","content":"Fix the debugger stack filter"}}'.
		'{"type":"assistant","timestamp":"2026-12-02T10:00:05Z","message":{"id":"m1","model":"claude-opus-5-5","content":[{"type":"text","text":"Looking at the filter."}],"usage":{"input_tokens":10,"output_tokens":5,"cache_creation_input_tokens":0,"cache_read_input_tokens":1000}}}'.
		'{"type":"assistant","timestamp":"2026-12-02T10:00:06Z","message":{"id":"m1","model":"claude-opus-5-5","content":[{"type":"tool_use","id":"t1","name":"Bash","input":{"command":"ls src","description":"List the sources"}}],"usage":{"input_tokens":10,"output_tokens":5,"cache_creation_input_tokens":0,"cache_read_input_tokens":1000}}}'.
		'{"type":"user","timestamp":"2026-12-02T10:00:08Z","message":{"role":"user","content":[{"type":"tool_result","tool_use_id":"t1","content":"No such file","is_error":true}]}}'.
		'{"type":"assistant","timestamp":"2026-12-02T10:00:10Z","message":{"id":"m2","model":"claude-opus-5-5","content":[{"type":"tool_use","id":"t2","name":"mcp__gt-image__compileMethods","input":{"methods":[]}}],"usage":{"input_tokens":10,"output_tokens":5,"cache_creation_input_tokens":0,"cache_read_input_tokens":1000}}}'.
		'{"type":"user","timestamp":"2026-12-02T10:00:20Z","message":{"role":"user","content":[{"type":"tool_result","tool_use_id":"t2","content":[{"type":"text","text":"compiled"}]}]}}'.
		'{"type":"assistant","timestamp":"2026-12-02T10:00:30Z","message":{"id":"m3","model":"claude-opus-5-5","content":[{"type":"text","text":"Fixed: the filter now keeps the example frames."}],"usage":{"input_tokens":10,"output_tokens":5,"cache_creation_input_tokens":0,"cache_read_input_tokens":1000}}}'.
		'{"type":"user","timestamp":"2026-12-02T10:05:00Z","message":{"role":"user","content":"Run the examples"}}'.
		'{"type":"assistant","timestamp":"2026-12-02T10:05:02Z","message":{"id":"m4","model":"claude-opus-5-5","content":[{"type":"tool_use","id":"t3","name":"mcp__gt-image__examplesInClassesRun","input":{"classNames":["GtFooExamples"]}}],"usage":{"input_tokens":10,"output_tokens":5,"cache_creation_input_tokens":0,"cache_read_input_tokens":1000}}}'}
]

{ #category : 'status' }
GtLWorkbenchExamples >> crashedImageWithLiveAgent [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.1 state table: image down, agent alive'>
	| aWorkSession |
	aWorkSession := self createdWorkSession.
	aWorkSession environment processRunner crash: aWorkSession imageIdentity.
	aWorkSession workbench monitor probeAll.
	self
		assert: aWorkSession status state
		equals: GtLWorkSessionState imageDownAgentAlive.
	self assert: (aWorkSession status allows: #stopAgent).
	self assert: (aWorkSession status allows: #startImage).
	self assert: (aWorkSession status allows: #delete) not.
	^ aWorkSession
]

{ #category : 'work sessions' }
GtLWorkbenchExamples >> createdWorkSession [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-12.1 create: folder, installation, agent folder, descriptor, image, channel, agent in a terminal'>
	| aRequest anOperation aWorkSession |
	aRequest := self request.
	anOperation := aRequest workbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	self assert: aWorkSession name equals: 'session-0001'.
	self assert: (aWorkSession fileNamed: 'session.json') exists.
	self assert: aWorkSession controlChannel isVerified.
	self assert: aWorkSession currentRun outcome kind equals: #started.
	self assert: (aWorkSession agentFolder directory / 'CLAUDE.md') exists.
	self
		assert: (aWorkSession mcpConfigurationFileOf: aWorkSession currentRun) exists.
	self assert: aWorkSession currentRun mcpServiceNames asArray equals: #('mcp').
	self assert: aWorkSession status state equals: GtLWorkSessionState running.
	self assert: aWorkSession status agentState equals: #working.
	^ aWorkSession
]

{ #category : 'examples - requests' }
GtLWorkbenchExamples >> existingInstallationRequestAsksForBothFolders [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-5 an existing installation and an existing agent folder are chosen in the request; until then validate names what is missing'>
	| aWorkbench aFileSystem aRequest |
	aWorkbench := self memoryWorkbench.
	aFileSystem := aWorkbench layout root fileSystem.
	aRequest := aWorkbench newRequest
			profile: (aWorkbench profiles
					detect: [ :each | each name = 'Existing installation + Claude in Terminal' ]);
			yourself.
	self
		assert: (aRequest validate collect: [ :each | each text ]) asArray
		equals: #('choose the existing installation: a folder with a .image file' 'choose the existing agent folder').
	(aFileSystem / 'images' / 'gt-dev') ensureCreateDirectory.
	aRequest imageSource: (GtLInPlaceImageSource path: '/images/gt-dev').
	self
		assert: (aRequest validate collect: [ :each | each text ]) asArray first
		equals: 'no .image file in /images/gt-dev'.
	(aFileSystem / 'images' / 'gt-dev' / 'GlamorousToolkit.image') ensureCreateFile.
	(aFileSystem / 'agents' / 'mine') ensureCreateDirectory.
	aRequest agentFolderPolicy: (GtLExistingAgentFolderPolicy path: '/agents/mine').
	self assert: aRequest validate isEmpty.
	^ aRequest
]

{ #category : 'agents' }
GtLWorkbenchExamples >> failedLaunch [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-9 failed launch: no pid file is a failure with an explanation, not a running agent; a failed launch keeps its outcome on its run but never becomes the current run'>
	| aRequest anOperation aWorkSession |
	aRequest := self request.
	aRequest workbench environment processRunner agentBehavior: #noPidFile.
	anOperation := aRequest workbench create: aRequest.
	self assert: anOperation isFailed.
	self assert: anOperation failedStep label equals: 'Wait for the agent process'.
	self assert: (anOperation summary includesSubstring: 'Automation').
	aWorkSession := anOperation workSession.
	self assert: aWorkSession currentRun isNil.
	self assert: aWorkSession latestRun outcome kind equals: #timedOut.
	self
		assert: aWorkSession latestRun failedStep
		equals: 'Wait for the agent process'.
	self assert: aWorkSession status state equals: GtLWorkSessionState running.
	self assert: aWorkSession status agentState equals: #launchFailed.
	self assert: (aWorkSession status allows: #resumeAgent) not.
	^ anOperation
]

{ #category : 'fixtures' }
GtLWorkbenchExamples >> fakeEnvironmentWithHome: aHomeDirectory [
	| aRunner aClock |
	aRunner := GtLFakeProcessRunner new.
	aRunner fileSystem: aHomeDirectory fileSystem.
	aClock := GtLFakeClock new.
	^ GtLWorkbenchEnvironment new
		processRunner: aRunner;
		portProbe: (GtLFakePortProbe runner: aRunner);
		channelConnector: (GtLFakeChannelConnector runner: aRunner);
		clock: aClock;
		waiter: (GtLFakeWaiter clock: aClock);
		idGenerator: GtLSequentialIdGenerator new;
		downloader: GtLFakeDownloader new;
		scheduler: GtLSynchronousScheduler new;
		packageExporter: GtLFakePackageExporter new;
		managerGtBase: GtLManagerGtBase unknown;
		platform: (GtLPosixPlatform system: 'MacOS' architecture: 'aarch64');
		agentHome: aHomeDirectory;
		privateDirectory: aHomeDirectory / '.gtl-private';
		inheritedEnvironment: (Dictionary new
				at: 'HOME' put: aHomeDirectory fullName;
				at: 'AWS_PROFILE' put: 'example';
				at: 'CLAUDECODE' put: '1';
				yourself);
		yourself
]

{ #category : 'fixtures' }
GtLWorkbenchExamples >> fakeInstallationSource [
	^ GtLBlockImageSource
		label: 'Create a fake installation'
		version: 'fake-1'
		source: '[ :aDirectory :aStep | GtLFakeProcessRunner createInstallationIn: aDirectory ]'
]

{ #category : 'fixtures' }
GtLWorkbenchExamples >> fakeProfile [
	| aSpec |
	aSpec := GtLWorkbenchProfile
			claudeInTerminalTemplateFrom: self fakeInstallationSource.
	^ GtLWorkbenchProfile
		name: 'Fake installation + Claude in Terminal'
		description: 'For examples'
		template: aSpec
]

{ #category : 'fixtures' }
GtLWorkbenchExamples >> httpEntryAt: aUrl [
	^ OrderedDictionary new
		at: 'type' put: 'http';
		at: 'url' put: aUrl;
		yourself
]

{ #category : 'examples' }
GtLWorkbenchExamples >> liveChecksPutTheirRootsUnderOneFolderADeveloperSets [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-15 the live checks (never run on CI) name no developer''s folder: their workbench roots are under GtLWorkbenchLiveExamples root, a temporary folder unless a developer sets it'>
	| aSaved aRoot theLiterals |
	aSaved := GtLWorkbenchLiveExamples instVarNamed: #root.
	aRoot := FileSystem memory / 'live'.
	[ GtLWorkbenchLiveExamples root: nil.
	self
		assert: GtLWorkbenchLiveExamples root
		equals: (FileLocator temp / 'gtl-live') asFileReference.
	GtLWorkbenchLiveExamples root: aRoot.
	self
		assert: {GtLWorkbenchLiveExamples new liveRoot.
				GtLWorkbenchImageSourceLiveExamples new liveRoot.
				GtLWorkbenchManagerLiveExamples new liveRoot}
		equals: {aRoot / 'workbench'.
				aRoot / 'image-sources'.
				aRoot / 'manager'} ] ensure: [ GtLWorkbenchLiveExamples root: aSaved ].
	theLiterals := {GtLWorkbenchLiveExamples.
			GtLWorkbenchImageSourceLiveExamples.
			GtLWorkbenchManagerLiveExamples.
			GtLWorkbenchAcpLiveExamples}
			flatCollect: [ :aClass | 
				aClass methods
					flatCollect: [ :aMethod | aMethod literals select: [ :each | each isString ] ] ].
	self
		assert: (theLiterals
				select: [ :each | 
					#('/Users/' 'plan-runs' 'harness-work')
						anySatisfy: [ :aFolder | each includesSubstring: aFolder ] ]) asArray
		equals: #().
	^ theLiterals
]

{ #category : 'fixtures' }
GtLWorkbenchExamples >> mcpJsonWith: aName at: anEntry [
	"The contents of a .mcp.json naming one server."

	^ OrderedDictionary new
		at: 'mcpServers'
			put: (OrderedDictionary new
					at: aName put: anEntry;
					yourself);
		yourself
]

{ #category : 'workbench' }
GtLWorkbenchExamples >> memoryWorkbench [
	<gtExample>
	| aFileSystem aWorkbench |
	aFileSystem := FileSystem memory.
	aWorkbench := GtLWorkbench
			root: aFileSystem / 'workbench'
			environment: (self fakeEnvironmentWithHome: (aFileSystem / 'home') ensureCreateDirectory).
	aWorkbench lepiterDatabase: LeDatabase new.
	aWorkbench settings
		agentLaunchTimeout: 1 second;
		imageStartTimeout: 2 seconds;
		channelTimeout: 300 milliSeconds;
		bedrockAwsRegion: 'eu-central-1';
		signInTypesOf: GtLClaudeCodeAgentKind put: #(#bedrock #agentFolder).

	aWorkbench addProfile: self fakeProfile.
	self assert: aWorkbench workSessions isEmpty.
	self assert: aWorkbench layout root exists not.
	^ aWorkbench
]

{ #category : 'fixtures' }
GtLWorkbenchExamples >> memoryWorkbenchWithSettings: aDictionary [
	"A workbench in memory whose settings.json a user or another manager wrote as aDictionary before it read it."

	| aFileSystem aRoot |
	aFileSystem := FileSystem memory.
	aRoot := (aFileSystem / 'workbench') ensureCreateDirectory.
	(GtLAtomicFile on: aRoot / 'settings.json') writeJson: aDictionary.
	^ GtLWorkbench
		root: aRoot
		environment: (self fakeEnvironmentWithHome: (aFileSystem / 'home') ensureCreateDirectory)
]

{ #category : 'fixtures' }
GtLWorkbenchExamples >> prepareLaunchMessageOf: aWorkSession [
	"What the Prepare launch step of the latest launch said."

	^ ((aWorkSession operations
		select: [ :anOperation | anOperation steps anySatisfy: [ :each | each label = 'Prepare launch' ] ])
		last steps detect: [ :each | each label = 'Prepare launch' ]) message
]

{ #category : 'fixtures' }
GtLWorkbenchExamples >> record: thePorts in: aStoppedWorkSession [
	"The ports recorded in the spec and in session.json, as a stopped work session keeps them."

	aStoppedWorkSession spec services
		with: thePorts
		do: [ :aService :aPort | aService port: aPort ].
	aStoppedWorkSession writeDescriptor.
	self
		assert: (self recordedPortsOf: aStoppedWorkSession)
		equals: thePorts asArray.
	^ aStoppedWorkSession
]

{ #category : 'fixtures' }
GtLWorkbenchExamples >> recordedPortsOf: aWorkSession [
	^ ((GtLWorkSessionDescriptor readFromDirectory: aWorkSession directory) spec
		services collect: [ :each | each port ]) asArray
]

{ #category : 'fixtures' }
GtLWorkbenchExamples >> refreshActionOf: aWorkSession [
	^ aWorkSession actions detect: [ :each | each key = #refreshConfiguration ]
]

{ #category : 'requests' }
GtLWorkbenchExamples >> request [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-1 request + profile give a spec snapshot'>
	| aRequest aSpec |
	aRequest := self requestIn: self memoryWorkbench.
	self assert: aRequest validate isEmpty.
	aSpec := aRequest spec.
	self assert: aSpec profileName equals: 'Fake installation + Claude in Terminal'.
	self assert: (aSpec agentKind isKindOf: GtLClaudeCodeAgentKind).
	self assert: aSpec ~~ aRequest profile template.
	^ aRequest
]

{ #category : 'fixtures' }
GtLWorkbenchExamples >> requestIn: aWorkbench [
	^ (GtLWorkSessionRequest
		workbench: aWorkbench
		profile: (aWorkbench profileNamed: 'Fake installation + Claude in Terminal'))
		title: 'Fix the debugger';
		prompt: 'Reply with the word READY and nothing else.';
		yourself
]

{ #category : 'fixtures' }
GtLWorkbenchExamples >> secondManagerOn: aWorkbench [
	"A second manager on the same root, as another image makes it: not activated, its catalog not scanned yet."

	^ GtLWorkbench
		root: aWorkbench layout root
		environment: (aWorkbench environment copy
				vmSessionId: 'vm-second';
				yourself)
]

{ #category : 'examples' }
GtLWorkbenchExamples >> secondManagerOnTheSameRootIsReadOnly [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 several managers on one root: the lease holder manages, a second one is read-only'>
	| aWorkSession aFirst aSecond aScanned aCreate |
	aWorkSession := self createdWorkSession.
	aFirst := aWorkSession workbench.
	self assert: aFirst lease acquire.
	aSecond := GtLWorkbench
			root: aFirst layout root
			environment: aFirst environment.
	self assert: aSecond lease acquire not.
	self assert: aSecond isReadOnly.
	aSecond refresh.
	aScanned := aSecond workSessionNamed: aWorkSession name.
	self assert: aScanned toolbarActions isEmpty.
	self assert: aScanned stopImage isRefused.
	self
		assert: (aScanned queue lastOperation refusalReason
				includesSubstring: 'another manager holds the lease').
	aCreate := aSecond
			create: ((GtLWorkSessionRequest
					workbench: aSecond
					profile: GtLWorkbenchProfile releaseWithClaudeInTerminal)
					title: 'Not here';
					yourself).
	self assert: aCreate isRefused.
	self assert: aSecond workSessions size equals: 1.
	self assert: aFirst isReadOnly not.
	self assert: aWorkSession stopAgent isDone.
	^ aSecond
]

{ #category : 'examples - operations' }
GtLWorkbenchExamples >> startedSecondMcpServer [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.8 another MCP server in a running image; it is in the spec, so a restart starts it again'>
	| aWorkSession anOperation aService aDescriptor |
	aWorkSession := self createdWorkSession.
	aWorkSession environment processRunner
		answer: 8302
		toEvaluationsIncluding: 'startAddedServiceNamed: ''mcp-2'''.
	anOperation := aWorkSession startMcpServer.
	self assert: anOperation isDone description: [ anOperation summary ].
	aService := aWorkSession services detect: [ :each | each name = 'mcp-2' ].
	self assert: aService boundPort equals: 8302.
	self
		assert: (aWorkSession workbench portAllocator isFree: 8302 for: 'another') not.
	aDescriptor := GtLWorkSessionDescriptor
			readFromDirectory: aWorkSession directory.
	self assert: (aDescriptor spec serviceNamed: 'mcp-2') port equals: 8302.
	self
		assert: (aDescriptor spec startupSteps
				anySatisfy: [ :each | each startsService: 'mcp-2' ]).
	self assert: aWorkSession mcpService name equals: 'mcp'.
	^ aWorkSession
]

{ #category : 'work sessions' }
GtLWorkbenchExamples >> stoppedWorkSession [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-6.6 agent-workbench/client-5.1 stop agent, then stop image through the control channel'>
	| aWorkSession aRunner aChannel |
	aWorkSession := self createdWorkSession.
	aRunner := aWorkSession environment processRunner.
	aChannel := aWorkSession controlChannel.
	self assert: aWorkSession stopAgent isDone.
	self assert: (aRunner processesOfKind: #agent) isEmpty.
	self assert: aWorkSession stopImage isDone.
	self assert: (aRunner processesOfKind: #image) isEmpty.
	self
		assert: (aChannel evaluations
				anySatisfy: [ :each | each includesSubstring: 'andQuit: true' ]).
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	self assert: aWorkSession status agentState equals: #ended.
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkbenchExamples >> transcriptLines [
	"Records as Claude Code writes them: a user prompt, an assistant message in two records with the same id and usage, a tool result, an AI title and a record type the reader does not know."

	^ {'{"type":"user","timestamp":"2026-12-02T10:00:00Z","version":"2.1.334","message":{"role":"user","content":"Fix the debugger stack filter"}}'.
		'{"type":"assistant","timestamp":"2026-12-02T10:00:05Z","message":{"id":"msg_1","model":"claude-opus-5-5","content":[{"type":"text","text":"Looking."}],"usage":{"input_tokens":10,"output_tokens":5,"cache_creation_input_tokens":1000,"cache_read_input_tokens":20000}}}'.
		'{"type":"assistant","timestamp":"2026-12-02T10:00:06Z","message":{"id":"msg_1","model":"claude-opus-5-5","content":[{"type":"tool_use","name":"Agent","input":{"description":"Find the filter"}}],"usage":{"input_tokens":10,"output_tokens":5,"cache_creation_input_tokens":1000,"cache_read_input_tokens":20000}}}'.
		'{"type":"ai-title","aiTitle":"Debugger stack filter"}'.
		'{"type":"user","timestamp":"2026-12-02T10:01:00Z","message":{"role":"user","content":[{"type":"tool_result","content":"done"}]}}'.
		'{"type":"api-request-shape","whatever":1}'}
]

{ #category : 'status' }
GtLWorkbenchExamples >> unresponsiveImage [
	"The image stops answering after its Start handed it over: the process lives, the channel was lost and a new one times out. A Start whose channel never answers stops its own image instead (see GtLWorkbenchLifecycleExamples>>startHandsTheImageOverOnlyAtItsVerifiedControlChannel)."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.1 state table: process alive, channel and MCP time out'>
	| aWorkSession |
	aWorkSession := self stoppedWorkSession.
	self assert: (aWorkSession submitOperation: #startImage) isDone.
	(aWorkSession environment processRunner processes
		detect: [ :each | each identity isSameAs: aWorkSession imageIdentity ])
		beHanging.
	aWorkSession imageController replaceChannelWith: nil.
	aWorkSession workbench monitor probeAll.
	self assert: aWorkSession status state equals: GtLWorkSessionState unresponsive.
	self assert: (aWorkSession status allows: #killImage).
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkbenchExamples >> usersFolderIn: aWorkbench files: aDictionary [
	"A user's own agent folder, projects/my-agent, with JSON files: relative path -> dictionary."

	| aFolder |
	aFolder := (aWorkbench layout root fileSystem / 'projects' / 'my-agent')
			ensureCreateDirectory.
	aDictionary
		keysAndValuesDo: [ :aPath :aJson | 
			| aFile |
			aFile := aFolder resolveString: aPath.
			aFile parent ensureCreateDirectory.
			(GtLAtomicFile on: aFile) writeJson: aJson ].
	^ aFolder
]

{ #category : 'agents' }
GtLWorkbenchExamples >> workSessionWithConversation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.4 the monitor reads the conversation''s transcript into turns'>
	| aWorkSession aTranscript |
	aWorkSession := self createdWorkSession.
	aTranscript := aWorkSession agentHome / 'transcript.jsonl'.
	aTranscript
		writeStreamDo: [ :aStream | 
			self conversationTranscriptLines
				do: [ :each | 
					aStream
						nextPutAll: each;
						lf ] ].
	self
		writeHookRecord: 'sessionstart'
		of: aWorkSession
		data: (Dictionary new
				at: 'session_id' put: aWorkSession currentConversation conversationId;
				at: 'transcript_path' put: aTranscript fullName;
				yourself).
	aWorkSession workbench monitor tick.
	self assert: aWorkSession activity turns size equals: 2.
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkbenchExamples >> writeHookRecord: anEventName of: aWorkSession data: aDictionary [
	"Writes what the hook command of the agent folder writes, under the same name."

	| aFile |
	aFile := aWorkSession workbench layout registryDirectory ensureCreateDirectory
			/ (aWorkSession currentRun launchId , '.' , anEventName , '.'
					, aWorkSession now asUnixTime printString , '-42.json').
	(GtLAtomicFile on: aFile) writeJson: aDictionary.
	^ aFile
]
