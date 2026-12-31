"
I am the live checks of the workbench model: a workbench on the real environment of this machine, and the agent path run with a real process.

My examples are marked `<noTest>` and never run on CI or in an example run; a developer runs them by hand:
- {{gtMethod:GtLWorkbenchLiveExamples>>#liveWorkbench}}: a workbench with the real environment, in the background, under the live root, with a profile that launches Claude Code (through Bedrock) in Terminal
- {{gtMethod:GtLWorkbenchLiveExamples>>#scriptAgentEndToEnd}}: the whole agent path with /bin/sh as the agent (its wrapper, pid file, hook records in `registry/`, the monitor, the transcript's activity, the run's end), while the images stay fake; its files are deleted at the end

For trying more by hand I give a real Claude launch ({{gtMethod:GtLWorkbenchLiveExamples>>#createClaudeSessionIn:}}), a worker ({{gtMethod:GtLWorkbenchLiveExamples>>#createWorkerIn:}}) and calls of the workbench MCP tools over JSON-RPC ({{gtMethod:GtLWorkbenchLiveExamples>>#startWorkbenchMcpToolsServerFor:}}, {{gtMethod:GtLWorkbenchLiveExamples>>#callTool:arguments:}}); each operation runs in a background process and answers at once.

My class side holds the settings of all live check classes: {{gtMethod:GtLWorkbenchLiveExamples class>>#root}}, the folder under which they make their roots (by default gtl-live in the temporary folder; set it with root:), and {{gtMethod:GtLWorkbenchLiveExamples class>>#claudeExecutable}}, the claude they start. The checks that start a GT release image run on the release of {{gtMethod:GtLWorkbenchLiveExamples class>>#release}}: by default the release of this image, the one the work runs in; a developer chooses the one the task needs, such as the latest, which the checks look up first ({{gtMethod:GtLWorkbenchLiveExamples class>>#lookUpTheLatestReleaseIn:}}). No live check names a tag ({{gtMethod:GtLWorkbenchExamples>>#liveChecksRunOnTheReleaseADeveloperChooses}}) or a developer's folder ({{gtMethod:GtLWorkbenchExamples>>#liveChecksPutTheirRootsUnderOneFolderADeveloperSets}}).
"
Class {
	#name : 'GtLWorkbenchLiveExamples',
	#superclass : 'Object',
	#classInstVars : [
		'root',
		'claudeExecutable',
		'release'
	],
	#category : 'Gt4Llm-Workbench-Examples-Model',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Model'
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
GtLWorkbenchLiveExamples class >> lookUpTheLatestReleaseIn: aWorkbench [
	"When the live checks run on the latest GT release, looks it up in aWorkbench and waits for the answer, up to a minute: a new workbench system knows no latest tag, and the choice would take this image's release. A look-up that finds none fails the check."

	| aLatest aDeadline |
	(self release effectiveIn: aWorkbench) isLatest ifFalse: [ ^ aWorkbench ].
	aLatest := aWorkbench system latestGtRelease.
	aLatest refreshIfDue.
	aDeadline := DateAndTime now + 1 minute.
	[ aLatest isRefreshing and: [ DateAndTime now < aDeadline ] ]
		whileTrue: [ (Delay forMilliseconds: 200) wait ].
	aLatest tag
		ifNil: [ self
				error: 'the live checks run on the latest GT release, but its look-up found none: '
						, (aLatest failure ifNil: [ 'it did not end within a minute' ]) ].
	^ aWorkbench
]

{ #category : 'settings' }
GtLWorkbenchLiveExamples class >> release [
	"The GT release of the live checks that start a release image, a GtLReleaseChoice. By default the release of this image, the one the work runs in (in a development build, the release it was built after, whose code may differ). A developer chooses another for the task with release:, for example GtLReleaseChoice latest when the change is about what new agent images get; the checks then look the latest release up first (lookUpTheLatestReleaseIn:)."

	^ release ifNil: [ GtLReleaseChoice workbenchImage ]
]

{ #category : 'settings' }
GtLWorkbenchLiveExamples class >> release: aReleaseChoiceOrNil [
	release := aReleaseChoiceOrNil
]

{ #category : 'settings' }
GtLWorkbenchLiveExamples class >> releaseSource [
	"The image source of the live checks: their release, resolved to a tag at Create."

	^ GtLReleaseImageSource choice: self release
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

{ #category : 'settings' }
GtLWorkbenchLiveExamples class >> workerProfile [
	"As the built-in worker profile, on the release of the live checks."

	^ GtLWorkbenchProfile
		name: 'Live: worker image'
		description: 'A worker image of the live checks, on their release'
		template: (GtLWorkbenchProfile workerTemplateFrom: self releaseSource)
]

{ #category : 'fixtures' }
GtLWorkbenchLiveExamples >> bedrockAgentEnvironment [
	"The literal values of the exercise: Terminal.app does not inherit the image's environment."

	^ GtLAgentEnvironmentVariables new
		at: 'HOME' literal: FileLocator home fullName;
		at: 'CLAUDE_CODE_USE_BEDROCK' literal: '1';
		at: 'AWS_PROFILE' literal: 'claude';
		at: 'AWS_REGION' literal: 'eu-central-1';
		at: 'ANTHROPIC_DEFAULT_OPUS_MODEL' literal: 'eu.anthropic.claude-opus-5-5';
		yourself
]

{ #category : 'workbench MCP tools' }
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
	"One real Claude launch. Answers once the operation is created, which then runs in a background process; on the latest release it first waits for the look-up of the latest tag, up to a minute."

	self class lookUpTheLatestReleaseIn: aWorkbench.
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
	"Answers once the operation is created, which then runs in a background process; on the latest release it first waits for the look-up of the latest tag, up to a minute."

	self class lookUpTheLatestReleaseIn: aWorkbench.
	^ aWorkbench
		create: ((GtLWorkSessionRequest workbench: aWorkbench profile: self class workerProfile)
				title: 'Live worker';
				yourself)
]

{ #category : 'fixtures' }
GtLWorkbenchLiveExamples >> liveClaudeProfile [
	| aSpec |
	aSpec := GtLWorkbenchProfile releaseWithClaudeInTerminal template snapshot.
	aSpec image source: self class releaseSource.
	aSpec agent environment: self bedrockAgentEnvironment.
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
	aWorkbench := GtLWorkbench root: self liveRoot system: GtLWorkbenchSystem new.
	aWorkbench addProfile: self liveClaudeProfile.
	aWorkbench refresh.
	self assert: aWorkbench system scheduler class equals: GtLForkingScheduler.
	^ aWorkbench
]

{ #category : 'workbench MCP tools' }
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
			url: (GtLHost loopbackUrlOfPort: self workbenchMcpToolsServerPort);
			headerAt: 'Accept' put: 'application/json, text/event-stream';
			entity: (ZnEntity with: aBody type: ZnMimeType applicationJson);
			timeout: 20;
			yourself.
	^ [ aClient post ] ensure: [ aClient close ]
]

{ #category : 'workbench MCP tools' }
GtLWorkbenchLiveExamples >> rpc: aMethod params: aDictionary [
	"A JSON-RPC call to the workbench MCP tools server, in a background process with a timeout, as every remote call."

	| aResult aSemaphore aProcess |
	aSemaphore := Semaphore new.
	aProcess := [ [ aResult := self primitiveRpc: aMethod params: aDictionary ]
			on: Error
			do: [ :anError | aResult := anError ].
		aSemaphore signal ]
			forkAt: Processor userBackgroundPriority
			named: 'GtL live workbench MCP tools call'.
	(aSemaphore waitTimeoutSeconds: 30)
		ifTrue: [ GtLProcessTerminator terminate: aProcess.
			^ 'timed out' ].
	^ aResult
]

{ #category : 'script agent' }
GtLWorkbenchLiveExamples >> scriptAgentEndToEnd [
	"The whole agent path with a real /bin/sh agent: wrapper, pid file, hook records in registry/, monitor, transcript activity, run end. Images stay fake; the files are on disk under the exercise's scratch folder and deleted at the end."

	<gtExample>
	<noTest>
	<gtLRequirement: 'agent-workbench/request-1.16 the script agent kind end to end'>
	| aRoot aWorkbench aProfile anOperation aWorkSession aRegistry aPoller |
	aRoot := (self liveRoot / 'scratch'
			/ ('script-agent-' , UUID new asString36 asLowercase)) ensureCreateDirectory.
	aPoller := GtLConditionPoller new
			pollInterval: 100 milliSeconds;
			yourself.
	[ aWorkbench := GtLWorkbench
			root: aRoot / 'workbench'
			system: ((GtLWorkbenchExamples new
					fakeEnvironmentWithHome: (aRoot / 'home') ensureCreateDirectory)
					poller: aPoller;
					yourself).
	aWorkbench settings
		at: #agentLaunchTimeout put: 10 seconds;
		at: #imageStartTimeout put: 5 seconds;
		at: #channelTimeout put: 1 second.
	aWorkbench system host processes agentBehavior: #real.
	aProfile := GtLWorkbenchExamples new fakeProfile.
	aProfile template agent
		kind: (GtLScriptAgentKind new
				executable: '/bin/sh';
				yourself);
		runMode: GtLDetachedRunMode new.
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
		assert: (aPoller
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
		assert: (aPoller
				waitUntil: [ aRegistry files
						anySatisfy: [ :each | each basename includesSubstring: '.sessionend.' ] ]
				timeout: 10 seconds).
	self
		assert: (aPoller
				waitUntil: [ (aWorkSession spec runMode
						isRunning: aWorkSession agent currentRun
						in: aWorkSession) not ]
				timeout: 10 seconds).
	aWorkbench monitor
		consumeRegistry;
		probeAll.
	self assert: aWorkSession agent currentRun endReason equals: 'exit'.
	self assert: aWorkSession status agentState equals: #ended ]
		ensure: [ GtLSafeDeletion new delete: aRoot ].
	^ aWorkSession
]

{ #category : 'workbench MCP tools' }
GtLWorkbenchLiveExamples >> startWorkbenchMcpToolsServerFor: aWorkbench [
	"A workbench MCP tools server with only the workbench MCP tools, on a port of the exercise's range; stop it with #stop."

	| aServer |
	aServer := GtLMcpServer new.
	aServer port: self workbenchMcpToolsServerPort.
	aWorkbench addWorkbenchMcpToolsTo: aServer.
	aServer start.
	^ aServer
]

{ #category : 'workbench MCP tools' }
GtLWorkbenchLiveExamples >> workbenchMcpToolsServerPort [
	^ 8310
]
