"
I am the live checks of the workbench. I am not run by default (<noTest>) and never on CI: I download GT releases, start session images on ports 8300-8349 under liveRoot, open Terminal.app and launch real Claude Code agents. All live check classes put their roots under one folder, GtLWorkbenchLiveExamples root (by default gtl-live in the temporary folder); a developer sets it with GtLWorkbenchLiveExamples root: '/path/to/live' and the claude to start with claudeExecutable:. Operations run in background processes; an example answers at once with the operation or work session to watch.
"
Class {
	#name : 'GtLWorkbenchLiveExamples',
	#superclass : 'Object',
	#classInstVars : [
		'root',
		'claudeExecutable'
	],
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'settings' }
GtLWorkbenchLiveExamples class >> claudeExecutable [
	"The claude the live checks start; a developer sets it with claudeExecutable:, by default where Claude Code's installer puts it."

	^ claudeExecutable
		ifNil: [ (FileLocator home / '.local' / 'bin' / 'claude') fullName ]
]

{ #category : 'settings' }
GtLWorkbenchLiveExamples class >> claudeExecutable: aPathStringOrNil [
	claudeExecutable := aPathStringOrNil
]

{ #category : 'settings' }
GtLWorkbenchLiveExamples class >> root [
	"The folder under which the live checks make their workbench roots; a developer sets it with root:, by default a folder of the temporary directory."

	^ (root ifNil: [ FileLocator temp / 'gtl-live' ]) asFileReference
]

{ #category : 'settings' }
GtLWorkbenchLiveExamples class >> root: aDirectoryOrNil [
	root := aDirectoryOrNil ifNotNil: [ :aDirectory | aDirectory asFileReference ]
]

{ #category : 'fixtures' }
GtLWorkbenchLiveExamples >> bedrockAgentEnvironment [
	"The literal values of the exercise: Terminal.app does not inherit the image's environment."

	^ GtLAgentEnvironment new
		at: 'HOME' literal: FileLocator home fullName;
		at: 'CLAUDE_CODE_USE_BEDROCK' literal: '1';
		at: 'AWS_PROFILE' literal: 'claude';
		at: 'AWS_REGION' literal: 'eu-central-1';
		at: 'ANTHROPIC_DEFAULT_OPUS_MODEL' literal: 'eu.anthropic.claude-opus-5-5';
		yourself
]

{ #category : 'manager' }
GtLWorkbenchLiveExamples >> callTool: aName arguments: aDictionary [
	^ self
		rpc: 'tools/call'
		params: (OrderedDictionary new
				at: 'name' put: aName;
				at: 'arguments' put: aDictionary;
				yourself)
]

{ #category : 'work sessions' }
GtLWorkbenchLiveExamples >> createClaudeSessionIn: aWorkbench [
	"Answers at once: the operation runs in a background process. One real Claude launch."

	^ aWorkbench
		create: ((GtLWorkSessionRequest
				workbench: aWorkbench
				profile: (aWorkbench profileNamed: 'Live: GT release + Claude (Bedrock) in Terminal'))
				title: 'Live Claude';
				prompt: 'Reply with the word READY and nothing else.';
				yourself)
]

{ #category : 'work sessions' }
GtLWorkbenchLiveExamples >> createWorkerIn: aWorkbench [
	"Answers at once: the operation runs in a background process."

	^ aWorkbench
		create: ((GtLWorkSessionRequest
				workbench: aWorkbench
				profile: GtLWorkbenchProfile worker)
				title: 'Live worker';
				yourself)
]

{ #category : 'fixtures' }
GtLWorkbenchLiveExamples >> liveClaudeProfile [
	| aSpec |
	aSpec := GtLWorkbenchProfile releaseWithClaudeInTerminal template snapshot.
	aSpec agentEnvironment: self bedrockAgentEnvironment.
	aSpec agentKind setup: GtLBedrockClaudeSetup new.
	aSpec agentKind executable: self class claudeExecutable.
	^ GtLWorkbenchProfile
		name: 'Live: GT release + Claude (Bedrock) in Terminal'
		description: 'The exercise''s Bedrock environment, written as literals'
		template: aSpec
]

{ #category : 'fixtures' }
GtLWorkbenchLiveExamples >> liveRoot [
	^ self class root / 'workbench'
]

{ #category : 'workbench' }
GtLWorkbenchLiveExamples >> liveWorkbench [
	<gtExample>
	<noTest>
	| aWorkbench |
	aWorkbench := GtLWorkbench
			root: self liveRoot
			environment: GtLWorkbenchEnvironment new.
	aWorkbench addProfile: self liveClaudeProfile.
	aWorkbench refresh.
	self
		assert: aWorkbench environment scheduler class
		equals: GtLBackgroundScheduler.
	^ aWorkbench
]

{ #category : 'manager' }
GtLWorkbenchLiveExamples >> managerServerPort [
	^ 8310
]

{ #category : 'manager' }
GtLWorkbenchLiveExamples >> primitiveRpc: aMethod params: aDictionary [
	| aBody aClient |
	aBody := NeoJSONWriter
			toString: (OrderedDictionary new
					at: 'jsonrpc' put: '2.0';
					at: 'id' put: 1;
					at: 'method' put: aMethod;
					at: 'params' put: aDictionary;
					yourself).
	aClient := ZnClient new
			url: 'http://localhost:' , self managerServerPort printString , '/';
			headerAt: 'Accept' put: 'application/json, text/event-stream';
			entity: (ZnEntity with: aBody type: ZnMimeType applicationJson);
			timeout: 20;
			yourself.
	^ [ aClient post ] ensure: [ aClient close ]
]

{ #category : 'manager' }
GtLWorkbenchLiveExamples >> rpc: aMethod params: aDictionary [
	"A JSON-RPC call to the manager server, in a background process with a timeout, as every remote call."

	| aResult aSemaphore aProcess |
	aSemaphore := Semaphore new.
	aProcess := [ [ aResult := self primitiveRpc: aMethod params: aDictionary ]
			on: Error
			do: [ :anError | aResult := anError ].
		aSemaphore signal ]
			forkAt: Processor userBackgroundPriority
			named: 'GtL live manager MCP call'.
	(aSemaphore waitTimeoutSeconds: 30)
		ifTrue: [ aProcess terminate.
			^ 'timed out' ].
	^ aResult
]

{ #category : 'script agent' }
GtLWorkbenchLiveExamples >> scriptAgentEndToEnd [
	"The whole agent path with a real /bin/sh agent: wrapper, pid file, hook records in registry/, monitor, transcript activity, run end. Images stay fake; the files are on disk under the exercise's scratch folder and deleted at the end."

	<gtExample>
	<noTest>
	<gtLRequirement: 'agent-workbench/request-1.16 the script agent kind end to end'>
	| aRoot aWorkbench aProfile anOperation aWorkSession aRegistry aWaiter |
	aRoot := (self liveRoot / 'scratch'
			/ ('script-agent-' , UUID new asString36 asLowercase)) ensureCreateDirectory.
	aWaiter := GtLWaiter new
			pollInterval: 100 milliSeconds;
			yourself.
	[ aWorkbench := GtLWorkbench
			root: aRoot / 'workbench'
			environment: ((GtLWorkbenchExamples new
					fakeEnvironmentWithHome: (aRoot / 'home') ensureCreateDirectory)
					waiter: aWaiter;
					yourself).
	aWorkbench settings
		agentLaunchTimeout: 10 seconds;
		imageStartTimeout: 5 seconds;
		channelTimeout: 1 second.
	aWorkbench environment processRunner agentBehavior: #real.
	aProfile := GtLWorkbenchExamples new fakeProfile.
	aProfile template
		agentKind: (GtLScriptAgentKind new
				executable: '/bin/sh';
				yourself);
		launchMode: GtLDetachedLaunchMode new.
	aWorkbench addProfile: aProfile.
	anOperation := aWorkbench
			create: ((GtLWorkSessionRequest workbench: aWorkbench profile: aProfile)
					title: 'Script agent';
					prompt: 'Say READY';
					yourself).
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	aRegistry := aWorkbench layout registryDirectory.
	self
		assert: (aWaiter
				waitUntil: [ aRegistry exists
						and: [ aRegistry files
								anySatisfy: [ :each | each basename includesSubstring: '.stop.' ] ] ]
				timeout: 10 seconds).
	aWorkbench monitor
		consumeRegistry;
		readTranscripts.
	self assert: aWorkSession status agentState equals: #waitingForYou.
	self assert: aWorkSession activity contextSize equals: 115.
	self assert: aWorkSession activity firstPrompt equals: 'Say READY'.
	self
		assert: (aWaiter
				waitUntil: [ aRegistry files
						anySatisfy: [ :each | each basename includesSubstring: '.sessionend.' ] ]
				timeout: 10 seconds).
	self
		assert: (aWaiter
				waitUntil: [ (aWorkSession spec launchMode
						isRunning: aWorkSession currentRun
						in: aWorkSession) not ]
				timeout: 10 seconds).
	aWorkbench monitor
		consumeRegistry;
		probeAll.
	self assert: aWorkSession currentRun endReason equals: 'exit'.
	self assert: aWorkSession status agentState equals: #ended ]
		ensure: [ GtLSafeDeletion new delete: aRoot ].
	^ aWorkSession
]

{ #category : 'manager' }
GtLWorkbenchLiveExamples >> startManagerServerFor: aWorkbench [
	"A manager MCP server with only the workbench tools, on a port of the exercise's range; stop it with #stop."

	| aServer |
	aServer := GtLMcpServer new.
	aServer port: self managerServerPort.
	aWorkbench addManagerToolsTo: aServer.
	aServer start.
	^ aServer
]
