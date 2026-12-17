"
I am the live checks of the manager tools, and the worker orchestrator in real images. I am not run by default (<noTest>) and never on CI: I download a GT release into liveRoot, the folder manager of GtLWorkbenchLiveExamples root (set it with GtLWorkbenchLiveExamples root: before running me), start worker images on ports 8420-8437 and serve the manager tools on 8439. Each check forks its work and writes its progress to scratch/live-*.log of that root; the workbench stays on my class side (live) for inspection until forgetLive.
"
Class {
	#name : 'GtLWorkbenchManagerLiveExamples',
	#superclass : 'Object',
	#instVars : [
		'logFile',
		'mcpSessionId'
	],
	#classInstVars : [
		'live'
	],
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'accessing' }
GtLWorkbenchManagerLiveExamples class >> forgetLive [
	live := nil
]

{ #category : 'accessing' }
GtLWorkbenchManagerLiveExamples class >> live [
	^ live
]

{ #category : 'accessing' }
GtLWorkbenchManagerLiveExamples class >> live: aWorkbench [
	live := aWorkbench
]

{ #category : 'manager' }
GtLWorkbenchManagerLiveExamples >> assertNoError: aResult [
	(aResult at: 'isError' ifAbsent: [ false ]) = true
		ifTrue: [ self error: 'tool error: ' , (self textOf: aResult) ].
	^ aResult
]

{ #category : 'manager' }
GtLWorkbenchManagerLiveExamples >> call: aToolName with: aDictionary timeout: aSeconds [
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
GtLWorkbenchManagerLiveExamples >> evaluateIn: aWorkSession source: aString [
	| aResult |
	aResult := aWorkSession controlChannel evaluate: aString.
	aResult isSuccess
		ifFalse: [ self error: aWorkSession name , ': ' , aResult errorText ].
	self
		log: aWorkSession name , ' evaluated ' , aString printString , ' -> '
				, aResult value printString.
	^ aResult value
]

{ #category : 'progress' }
GtLWorkbenchManagerLiveExamples >> fork: aBlock named: aName [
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
GtLWorkbenchManagerLiveExamples >> liveRoot [
	^ GtLWorkbenchLiveExamples root / 'manager'
]

{ #category : 'fixtures' }
GtLWorkbenchManagerLiveExamples >> liveWorkbench [
	"One workbench on my live root for all live checks, kept on my class side; sessions get ports 8420-8437, the manager service 8439."

	<gtExample>
	<noTest>
	| aWorkbench |
	self class live ifNotNil: [ :aLive | ^ aLive ].
	aWorkbench := GtLWorkbench
			root: self liveRoot
			environment: GtLWorkbenchEnvironment new.
	aWorkbench settings
		mcpPortRange: #(8420 8429);
		controlPortRange: #(8430 8434);
		otherPortRange: #(8435 8437).
	aWorkbench saveSettings.
	aWorkbench layout managerAgentFolder: self liveRoot / 'manager-agent'.
	aWorkbench refresh.
	self class live: aWorkbench.
	^ aWorkbench
]

{ #category : 'progress' }
GtLWorkbenchManagerLiveExamples >> log: aString [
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
GtLWorkbenchManagerLiveExamples >> logTo: aName [
	logFile := (self liveRoot / 'scratch') ensureCreateDirectory / aName.
	logFile ensureDelete
]

{ #category : 'manager' }
GtLWorkbenchManagerLiveExamples >> managerAgentCommandIn: aFolder log: aLogFile [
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

{ #category : 'manager' }
GtLWorkbenchManagerLiveExamples >> managerAgentFolderServesTheTools [
	"Live check A3: one real claude in the manager agent folder (the tiny prompt), with the manager service on 8439: does the agent connect to the workbench MCP server and see its tools? Forked; progress in scratch/live-a3.log, claude's output in logs/manager-claude.jsonl of my live root."

	<gtExample>
	<noTest>
	<gtLRequirement: 'agent-workbench/client-13.1 agent-workbench/client-2.5 the manager agent folder is configured with the MCP config of the manager service'>
	| aWorkbench |
	self logTo: 'live-a3.log'.
	aWorkbench := self liveWorkbench.
	^ self
		fork: [ self runManagerAgentCheckIn: aWorkbench ]
		named: 'GtL w3 live check A3'
]

{ #category : 'fixtures' }
GtLWorkbenchManagerLiveExamples >> managerPort [
	^ 8439
]

{ #category : 'manager' }
GtLWorkbenchManagerLiveExamples >> managerToolsOverJsonRpc [
	"Live check A: the manager service of a workbench of its own, called over JSON-RPC as the manager agent calls it: tools/list, launch a worker image (no agent), wait until Running, list, shut down blocking. Forked; progress in scratch/live-a.log."

	<gtExample>
	<noTest>
	<gtLRequirement: 'agent-workbench/client-13.1 the manager tools over JSON-RPC against a real worker image'>
	| aWorkbench |
	self logTo: 'live-a.log'.
	aWorkbench := self liveWorkbench.
	^ self
		fork: [ self runManagerCheckIn: aWorkbench ]
		named: 'GtL w3 live check A'
]

{ #category : 'manager' }
GtLWorkbenchManagerLiveExamples >> orchestratorWithinCapacity [
	"Live check A2: three workers with a capacity of two: two ready with agent-<port>.json, one refused; then shut down. Forked; progress in scratch/live-a2.log."

	<gtExample>
	<noTest>
	<gtLRequirement: 'agent-workbench/client-12.2 the orchestrator launches workers within the capacity, waits for readiness and exports agent-<port>.json'>
	| aWorkbench |
	self logTo: 'live-a2.log'.
	aWorkbench := self liveWorkbench.
	^ self
		fork: [ self runOrchestratorCheckIn: aWorkbench ]
		named: 'GtL w3 live check A2'
]

{ #category : 'manager' }
GtLWorkbenchManagerLiveExamples >> rpc: aMethod params: aDictionary timeout: aSeconds [
	"A JSON-RPC call to the manager service, as an MCP client does; answers the parsed JSON body (plain JSON or the data line of an event stream)."

	| aBody aClient aResponse aText |
	aBody := NeoJSONWriter
			toString: (OrderedDictionary new
					at: 'jsonrpc' put: '2.0';
					at: 'id' put: 1;
					at: 'method' put: aMethod;
					at: 'params' put: aDictionary;
					yourself).
	aClient := ZnClient new
			url: 'http://localhost:' , self managerPort printString , '/';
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

{ #category : 'manager' }
GtLWorkbenchManagerLiveExamples >> runManagerAgentCheckIn: aWorkbench [
	| aLog aRunner anIdentity |
	aLog := self liveRoot / 'logs' / 'manager-claude.jsonl'.
	aLog ensureDelete.
	aRunner := aWorkbench environment processRunner.
	aWorkbench managerService startOnPort: self managerPort.
	[ anIdentity := aRunner
			spawnDetached: (self managerAgentCommandIn: aWorkbench layout managerAgentFolder log: aLog).
	self log: 'claude pid ' , anIdentity pid printString.
	(GtLWaiter new
		pollInterval: 1 second;
		yourself)
		waitUntil: [ (anIdentity isAliveIn: aRunner) not ]
		timeout: 180 seconds.
	(anIdentity isAliveIn: aRunner)
		ifTrue: [ self log: 'still alive after 180 s: terminating'.
			aRunner signal: 'TERM' treeOf: anIdentity ].
	self log: 'claude ended' ]
		ensure: [ aWorkbench managerService stop.
			self
				log: 'manager service stopped: '
						, aWorkbench managerService isRunning not printString ]
]

{ #category : 'manager' }
GtLWorkbenchManagerLiveExamples >> runManagerCheckIn: aWorkbench [
	| aJson theNames aResult aWorkSession anId |
	aWorkbench managerService startOnPort: self managerPort.
	self log: 'manager service ' , aWorkbench managerService printString.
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
				, (aWorkSession queue history collect: [ :each | each summary ]) asArray
						printString.
	self
		log: 'ps: '
				, (aWorkSession facts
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
	aWorkbench managerService stop.
	self
		log: 'manager service stopped: '
				, aWorkbench managerService isRunning not printString
]

{ #category : 'manager' }
GtLWorkbenchManagerLiveExamples >> runOrchestratorCheckIn: aWorkbench [
	| anOrchestrator theFiles aPrevious |
	aPrevious := aWorkbench settings maxRunningImages.
	aWorkbench settings maxRunningImages: 2.
	[ anOrchestrator := GtLWorkerOrchestrator
			workbench: aWorkbench
			profile: (aWorkbench profileNamed: 'Worker image (no agent)')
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
		ensure: [ aWorkbench settings maxRunningImages: aPrevious ]
]

{ #category : 'manager' }
GtLWorkbenchManagerLiveExamples >> textOf: aResult [
	^ ((aResult at: 'content')
		collect: [ :each | each at: 'text' ifAbsent: [ '' ] ])
		inject: ''
		into: [ :all :each | all , each ]
]

{ #category : 'transfer' }
GtLWorkbenchManagerLiveExamples >> waitUntilEnded: anOperation seconds: aNumber [
	(GtLWaiter new
		pollInterval: 500 milliSeconds;
		yourself) waitUntil: [ anOperation isEnded ] timeout: aNumber seconds.
	self log: anOperation summary.
	anOperation steps
		do: [ :each | self log: '   ' , each label , ': ' , (each message ifNil: [ '' ]) asString ].
	^ anOperation
]
