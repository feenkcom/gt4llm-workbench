"
I check live, in real images, the workbench MCP tools and the worker orchestrator.

My examples are marked `<noTest>`, so CI and the run tools leave them out. My checks download a GT release into the workbench root workbenchImage of {{gtMethod:GtLWorkbenchLiveExamples class>>#root}} (set it with root: before running me), start worker images (no agent) on the ports 8420-8437 and serve the workbench MCP tools on 8439; one check runs a real Claude Code in the workbench agent folder. Each check forks its work and writes its progress to scratch/live-*.log of that root; the workbench stays on my class side for inspection until forgetLive.
- {{gtMethod:GtLWorkbenchImageLiveExamples>>#workbenchMcpToolsOverJsonRpc}}: the workbench MCP tools service called over JSON-RPC, as the workbench agent calls it: list the tools, launch a worker, wait until it runs, shut it down
- {{gtMethod:GtLWorkbenchImageLiveExamples>>#orchestratorWithinTheRunningLimit}}: the worker orchestrator ({{gtClass:GtLWorkerOrchestrator}}) launches workers within the running limit, waits until they are ready and refuses one more
- {{gtMethod:GtLWorkbenchImageLiveExamples>>#workbenchAgentFolderServesTheTools}}: a real Claude Code in the workbench agent folder connects to the workbench's MCP server and sees its tools
"
Class {
	#name : 'GtLWorkbenchImageLiveExamples',
	#superclass : 'Object',
	#instVars : [
		'logFile',
		'mcpSessionId'
	],
	#classInstVars : [
		'live'
	],
	#category : 'Gt4Llm-Workbench-Examples-Image',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Image'
}

{ #category : 'accessing' }
GtLWorkbenchImageLiveExamples class >> forgetLive [
	live := nil
]

{ #category : 'accessing' }
GtLWorkbenchImageLiveExamples class >> live [
	^ live
]

{ #category : 'accessing' }
GtLWorkbenchImageLiveExamples class >> live: aWorkbench [
	live := aWorkbench
]

{ #category : 'workbench MCP tools' }
GtLWorkbenchImageLiveExamples >> assertNoError: aResult [
	(aResult at: 'isError' ifAbsent: [ false ]) = true
		ifTrue: [ self error: 'tool error: ' , (self textOf: aResult) ].
	^ aResult
]

{ #category : 'workbench MCP tools' }
GtLWorkbenchImageLiveExamples >> call: aToolName with: aDictionary timeout: aSeconds [
	"Answers the tool's text and logs it with its error flag."

	| aJson aResult aText |
	aJson := self
			rpc: 'tools/call'
			params: (OrderedDictionary new
					at: 'name' put: aToolName;
					at: 'arguments' put: aDictionary;
					yourself)
			timeout: aSeconds.
	aResult := aJson
			at: 'result'
			ifAbsent: [ ^ self error: 'JSON-RPC error: ' , aJson printString ].
	aText := ((aResult at: 'content')
			collect: [ :each | each at: 'text' ifAbsent: [ '' ] ])
			inject: ''
			into: [ :all :each | all , each ].
	self
		log: aToolName , ' isError='
				, (aResult at: 'isError' ifAbsent: [ false ]) printString , ': ' , aText.
	^ aResult
]

{ #category : 'transfer' }
GtLWorkbenchImageLiveExamples >> evaluateIn: aWorkSession source: aString [
	| aResult |
	aResult := aWorkSession imageController controlChannel evaluate: aString.
	aResult isSuccess
		ifFalse: [ self error: aWorkSession name , ': ' , aResult errorText ].
	self
		log: aWorkSession name , ' evaluated ' , aString printString , ' -> '
				, aResult value printString.
	^ aResult value
]

{ #category : 'progress' }
GtLWorkbenchImageLiveExamples >> fork: aBlock named: aName [
	"Every live check runs in a protected background process; its errors end in the log."

	[ [ aBlock value.
	self log: 'END' ]
		on: Error
		do: [ :anError | self log: 'ERROR ' , anError class name , ': ' , anError messageText asString ] ]
		forkAt: Processor userBackgroundPriority
		named: aName.
	^ logFile
]

{ #category : 'fixtures' }
GtLWorkbenchImageLiveExamples >> liveRoot [
	^ GtLWorkbenchLiveExamples root / 'workbenchImage'
]

{ #category : 'fixtures' }
GtLWorkbenchImageLiveExamples >> liveWorkbench [
	"One workbench on my live root for all live checks, kept on my class side; sessions get ports 8420-8437, the workbench MCP tools service 8439. On the latest release it waits for the look-up of the latest tag, up to a minute."

	<gtExample>
	<noTest>
	| aWorkbench |
	self class live
		ifNotNil: [ :aLive | ^ GtLWorkbenchLiveExamples lookUpTheLatestReleaseIn: aLive ].
	aWorkbench := GtLWorkbench root: self liveRoot system: GtLWorkbenchSystem new.
	aWorkbench settings
		at: #mcpPortRange put: #(8420 8429);
		at: #controlPortRange put: #(8430 8434);
		at: #otherPortRange put: #(8435 8437).
	aWorkbench saveSettings.
	aWorkbench layout workbenchAgentFolder: self liveRoot / 'workbench-agent'.
	aWorkbench refresh.
	self class live: aWorkbench.
	^ GtLWorkbenchLiveExamples lookUpTheLatestReleaseIn: aWorkbench
]

{ #category : 'progress' }
GtLWorkbenchImageLiveExamples >> log: aString [
	logFile
		writeStreamDo: [ :aStream | 
			aStream
				setToEnd;
				nextPutAll: Time now print24;
				space;
				nextPutAll: aString;
				lf ]
]

{ #category : 'progress' }
GtLWorkbenchImageLiveExamples >> logTo: aName [
	logFile := (self liveRoot / 'scratch') ensureCreateDirectory / aName.
	logFile ensureDelete
]

{ #category : 'workbench MCP tools' }
GtLWorkbenchImageLiveExamples >> orchestratorWithinTheRunningLimit [
	"Live check A2: three workers with a running limit of two: two ready with agent-<port>.json, one refused; then shut down. Forked; progress in scratch/live-a2.log."

	<gtExample>
	<noTest>
	<gtLRequirement: 'agent-workbench/client-12.2 the orchestrator launches workers within the running limit, waits for readiness and exports agent-<port>.json'>
	| aWorkbench |
	self logTo: 'live-a2.log'.
	aWorkbench := self liveWorkbench.
	^ self
		fork: [ self runOrchestratorCheckIn: aWorkbench ]
		named: 'GtL w3 live check A2'
]

{ #category : 'workbench MCP tools' }
GtLWorkbenchImageLiveExamples >> rpc: aMethod params: aDictionary timeout: aSeconds [
	"A JSON-RPC call to the workbench MCP tools service, as an MCP client does; answers the parsed JSON body (plain JSON or the data line of an event stream)."

	| aBody aClient aResponse aText |
	aBody := NeoJSONWriter
			toString: (OrderedDictionary new
					at: 'jsonrpc' put: '2.0';
					at: 'id' put: 1;
					at: 'method' put: aMethod;
					at: 'params' put: aDictionary;
					yourself).
	aClient := ZnClient new
			url: (GtLHost loopbackUrlOfPort: self workbenchMcpToolsPort);
			headerAt: 'Accept' put: 'application/json, text/event-stream';
			entity: (ZnEntity with: aBody type: ZnMimeType applicationJson);
			timeout: aSeconds;
			yourself.
	mcpSessionId ifNotNil: [ aClient headerAt: 'Mcp-Session-Id' put: mcpSessionId ].
	aResponse := [ aClient
			post;
			response ] ensure: [ aClient close ].
	aResponse headers
		at: 'Mcp-Session-Id'
		ifPresent: [ :anId | mcpSessionId := anId ].
	aText := aResponse contents asString.
	(aText lines anySatisfy: [ :each | each beginsWith: 'data:' ])
		ifTrue: [ aText := ((aText lines select: [ :each | each beginsWith: 'data:' ]) last
					allButFirst: 5) trimBoth ].
	^ NeoJSONReader fromString: aText
]

{ #category : 'workbench MCP tools' }
GtLWorkbenchImageLiveExamples >> runOrchestratorCheckIn: aWorkbench [
	| anOrchestrator theFiles aPrevious |
	aPrevious := aWorkbench settings maxRunningImages.
	aWorkbench settings at: #maxRunningImages put: 2.
	[ anOrchestrator := GtLWorkerOrchestrator
			workbench: aWorkbench
			profile: GtLWorkbenchLiveExamples workerProfile
			count: 3.
	anOrchestrator launch.
	anOrchestrator waitUntilReady.
	anOrchestrator operations
		do: [ :each | self log: (each workSession name ifNil: [ '(no folder)' ]) , ': ' , each summary ].
	anOrchestrator
		export: (GtLWorkerJsonExport directory: self liveRoot / 'orchestrator-export').
	theFiles := anOrchestrator writeExport.
	theFiles do: [ :each | self log: each basename , ' ' , each contents ].
	self log: anOrchestrator printString.
	anOrchestrator readyWorkers
		do: [ :each | self waitUntilEnded: each shutdown seconds: 120 ] ]
		ensure: [ aWorkbench settings at: #maxRunningImages put: aPrevious ]
]

{ #category : 'workbench MCP tools' }
GtLWorkbenchImageLiveExamples >> runWorkbenchAgentCheckIn: aWorkbench [
	| aLog aProcessService anIdentity |
	aLog := self liveRoot / 'logs' / 'workbench-image-claude.jsonl'.
	aLog ensureDelete.
	aProcessService := aWorkbench system host processes.
	aWorkbench workbenchMcpToolsService startOnPort: self workbenchMcpToolsPort.
	[ anIdentity := aProcessService
			spawnDetached: (self workbenchAgentCommandIn: aWorkbench layout workbenchAgentFolder log: aLog).
	self log: 'claude pid ' , anIdentity pid printString.
	(GtLConditionPoller new
		pollInterval: 1 second;
		yourself)
		waitUntil: [ (anIdentity isAliveIn: aProcessService) not ]
		timeout: 180 seconds.
	(anIdentity isAliveIn: aProcessService)
		ifTrue: [ self log: 'still alive after 180 s: terminating'.
			aProcessService signal: 'TERM' treeOf: anIdentity ].
	self log: 'claude ended' ]
		ensure: [ aWorkbench workbenchMcpToolsService stop.
			self
				log: 'workbench MCP tools service stopped: '
						, aWorkbench workbenchMcpToolsService isRunning not printString ]
]

{ #category : 'workbench MCP tools' }
GtLWorkbenchImageLiveExamples >> runWorkbenchMcpToolsCheckIn: aWorkbench [
	| aJson theNames aResult aWorkSession anId |
	aWorkbench workbenchMcpToolsService startOnPort: self workbenchMcpToolsPort.
	self
		log: 'workbench MCP tools service ' , aWorkbench workbenchMcpToolsService printString.
	aJson := self
			rpc: 'initialize'
			params: (OrderedDictionary new
					at: 'protocolVersion' put: '2025-03-26';
					at: 'capabilities' put: Dictionary new;
					at: 'clientInfo'
						put: (OrderedDictionary new
								at: 'name' put: 'w3-live-check';
								at: 'version' put: '1';
								yourself);
					yourself)
			timeout: 20.
	self
		log: 'initialize: '
				, ((aJson at: 'result' ifAbsent: [ aJson ]) printString first: 200).
	aJson := self
			rpc: 'tools/list'
			params: Dictionary new
			timeout: 20.
	theNames := ((aJson at: 'result') at: 'tools')
			collect: [ :each | each at: 'name' ].
	self log: 'tools/list: ' , (', ' join: theNames).
	self
		assertNoError: (self
				call: 'listProfiles'
				with: Dictionary new
				timeout: 20).
	aResult := self
			assertNoError: (self
					call: 'launchWorkSession'
					with: (OrderedDictionary new
							at: 'profileName' put: 'Worker image (no agent)';
							at: 'releaseTag' put: GtLWorkbenchLiveExamples release jsonValue;
							at: 'title' put: 'Live worker A';
							at: 'prompt' put: 'none (no agent)';
							yourself)
					timeout: 30).
	aWorkSession := aWorkbench workSessions
			detect: [ :each | each title = 'Live worker A' ].
	anId := aWorkSession id.
	self log: 'launched ' , aWorkSession name , ' id ' , anId.
	self
		assertNoError: (self
				call: 'waitUntilWorkSession'
				with: (OrderedDictionary new
						at: 'workSessionId' put: anId;
						at: 'state' put: 'running';
						at: 'timeoutSeconds' put: 900;
						yourself)
				timeout: 960).
	self
		assertNoError: (self
				call: 'listWorkSessions'
				with: Dictionary new
				timeout: 30).
	self
		log: 'operation: '
				, (aWorkSession submissions history collect: [ :each | each summary ]) asArray
						printString.
	self
		log: 'ps: '
				, (aWorkSession latestProbe
						ifNil: [ 'no facts' ]
						ifNotNil: [ :theFacts | theFacts printString ]).
	self
		assertNoError: (self
				call: 'shutdownWorkSessions'
				with: (OrderedDictionary new
						at: 'workSessionId' put: anId;
						at: 'blocking' put: true;
						yourself)
				timeout: 120).
	self log: 'after shutdown: ' , aWorkSession status label.
	aWorkbench workbenchMcpToolsService stop.
	self
		log: 'workbench MCP tools service stopped: '
				, aWorkbench workbenchMcpToolsService isRunning not printString
]

{ #category : 'workbench MCP tools' }
GtLWorkbenchImageLiveExamples >> textOf: aResult [
	^ ((aResult at: 'content')
		collect: [ :each | each at: 'text' ifAbsent: [ '' ] ])
		inject: ''
		into: [ :all :each | all , each ]
]

{ #category : 'transfer' }
GtLWorkbenchImageLiveExamples >> waitUntilEnded: anOperation seconds: aNumber [
	(GtLConditionPoller new
		pollInterval: 500 milliSeconds;
		yourself) waitUntil: [ anOperation isEnded ] timeout: aNumber seconds.
	self log: anOperation summary.
	anOperation steps
		do: [ :each | self log: '   ' , each label , ': ' , (each message ifNil: [ '' ]) asString ].
	^ anOperation
]

{ #category : 'workbench MCP tools' }
GtLWorkbenchImageLiveExamples >> workbenchAgentCommandIn: aFolder log: aLogFile [
	"The exercise's tiny prompt; stream-json reports in its init line which MCP servers the agent connected and which tools it sees. The Bedrock environment as literals, the harness variables unset."

	^ (GtLCommand
		executable: GtLWorkbenchLiveExamples claudeExecutable
		arguments: #('-p' 'Reply with the word READY and nothing else.' '--output-format' 'stream-json' '--verbose'))
		workingDirectory: aFolder;
		environment: (OrderedDictionary new
				at: 'HOME' put: FileLocator home fullName;
				at: 'CLAUDE_CODE_USE_BEDROCK' put: '1';
				at: 'AWS_PROFILE' put: 'claude';
				at: 'AWS_REGION' put: 'eu-central-1';
				at: 'ANTHROPIC_DEFAULT_OPUS_MODEL' put: 'eu.anthropic.claude-opus-5-5';
				yourself);
		removedVariables: GtLCommand harnessVariables;
		logFile: aLogFile;
		yourself
]

{ #category : 'workbench MCP tools' }
GtLWorkbenchImageLiveExamples >> workbenchAgentFolderServesTheTools [
	"Live check A3: one real claude in the workbench agent folder (the tiny prompt), with the workbench MCP tools service on 8439: does the agent connect to the workbench MCP server and see its tools? Forked; progress in scratch/live-a3.log, claude's output in logs/workbench-image-claude.jsonl of my live root."

	<gtExample>
	<noTest>
	<gtLRequirement: 'agent-workbench/client-13.1 agent-workbench/client-2.5 the workbench agent folder is configured with the MCP config of the workbench MCP tools service'>
	| aWorkbench |
	self logTo: 'live-a3.log'.
	aWorkbench := self liveWorkbench.
	^ self
		fork: [ self runWorkbenchAgentCheckIn: aWorkbench ]
		named: 'GtL w3 live check A3'
]

{ #category : 'workbench MCP tools' }
GtLWorkbenchImageLiveExamples >> workbenchMcpToolsOverJsonRpc [
	"Live check A: the workbench MCP tools service of a workbench of its own, called over JSON-RPC as the workbench agent calls it: tools/list, launch a worker image (no agent), wait until Running, list, shut down blocking. Forked; progress in scratch/live-a.log."

	<gtExample>
	<noTest>
	<gtLRequirement: 'agent-workbench/client-13.1 the workbench MCP tools over JSON-RPC against a real worker image'>
	| aWorkbench |
	self logTo: 'live-a.log'.
	aWorkbench := self liveWorkbench.
	^ self
		fork: [ self runWorkbenchMcpToolsCheckIn: aWorkbench ]
		named: 'GtL w3 live check A'
]

{ #category : 'fixtures' }
GtLWorkbenchImageLiveExamples >> workbenchMcpToolsPort [
	^ 8439
]
