"
I test the startup of an agent image as an operation of the agent image, and the status it writes.

The startup is {{gtClass:GtLAgentImageStartup}} on its {{gtClass:GtLAgentImageOperationTarget}}, planned by {{gtClass:GtLStartupPlanner}}, its status written by {{gtClass:GtLStartupStatusWriter}}. All run on a memory file system with a {{gtClass:GtLFakeAgentImageEnvironment}}, the fixtures of {{gtClass:GtLAgentImagePackageExamples}}, and a startup scope of their own, so they never touch the startup of the image they run in. They cover:
- the operation: its id names the agent image, the VM session and the startup, and its cause is the workbench's Start
- VM sessions: a saved image started again takes the ids of its new VM session, and startups of an earlier VM session are not kept
- the status: it is written after every step event with the states the workbench image reads, a refused startup writes a failed status with its reason, and a step of an unknown type fails the startup
- a client's block step keeps its source in the plan and runs after the duties of the start, before the heartbeat
- single steps the workbench image asks for answer plain values and update the status, and the same cause answers its earlier run, also after a restart that cut it; an earlier refusal is no answer
- isolation: the sources the workbench image sends run through the control channel, a run with a scope of its own leaves the image's startup alone, and the agent image keeps its own Beacon log
- the gtWorkSession command line gives each service named in an option `--<service>Port=<port>` that port

{{gtExample:GtLAgentImageStartupExamples>>#theStartupIsAnOperationThatKeepsTheStatusContract|codeExpanded=false|previewExpanded=true}}

{{gtExample:GtLAgentImageStartupExamples>>#anUnknownStartupStepTypeFailsTheStartup|codeExpanded=false|previewExpanded=true}}
"
Class {
	#name : 'GtLAgentImageStartupExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-AgentImage-Examples-Image',
	#package : 'Gt4Llm-Workbench-AgentImage-Examples',
	#tag : 'Image'
}

{ #category : 'examples' }
GtLAgentImageStartupExamples >> aBlockStepKeepsItsSourceAndRunsAfterTheDuties [
	"A client's block step is plain data, its source kept in the plan the journal records; it runs with the startup after the duties of the start (the restored processes noted, the pending status, the socket guard), and the heartbeat starts only once the startup ended: a block step that looks finds none yet (runOnceThenBeat, the entry of the startup script)."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.6 the startup keeps its order of duties: a client block step runs after the duties and before the heartbeat, with its source kept in the plan'>
	| aDescriptor aDirectory aRun anOperation aBlockStep theLog aGuard aStep |
	aDescriptor := self fixtures descriptor.
	aDescriptor spec startupSteps
		add: (GtLBlockStartupAction
				label: 'Look for the heartbeat'
				source: '[ :aRun | aRun keep: aRun heartbeatProcess isNil as: ''noHeartbeatYet'' ]').
	aDirectory := self fixtures descriptorDirectoryOf: aDescriptor.
	aRun := self agentImageStartupOn: aDirectory.
	[ aRun runOnceThenBeat.
	self assert: aRun heartbeatProcess notNil ]
		ensure: [ aRun
				stopHeartbeat;
				stopWatchdog ].
	anOperation := aRun operation.
	self assert: (aRun keptObjects at: 'noHeartbeatYet').
	aBlockStep := anOperation plan steps
			detect: [ :each | each action jsonType = 'block' ].
	self
		assert: (aBlockStep action asRecord at: 'source')
		equals: '[ :aRun | aRun keep: true as: ''sandboxed'' ]'.
	self
		assert: (((self journalOf: aRun) detect: [ :each | (each at: 'event') = 'started' ])
				printString includesSubstring: 'sandboxed').
	theLog := aRun logLines asArray.
	aGuard := theLog
			findFirst: [ :each | each includesSubstring: 'external semaphore table' ].
	aStep := theLog
			findFirst: [ :each | each includesSubstring: 'Turn off outside connections: done' ].
	self assert: (aGuard between: 1 and: aStep - 1).
	self assert: (aRun keptObjects at: 'sandboxed').
	^ anOperation
]

{ #category : 'examples' }
GtLAgentImageStartupExamples >> aJournalPathThatIsAFolderOnDiskRefusesTheStartup [
	"On a real disk too, a folder where the agent image's journal belongs refuses the startup with its reason, in a moment: a read stream on a folder never reaches its end, so the journal refuses the folder before it reads."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.1 a refused startup is not sticky: its status says why, it starts no heartbeat, and a later startup of the same VM session runs'>
	| aDirectory aRun aStatus |
	aDirectory := (FileLocator temp / ('gtl-startup-folder-' , UUID new asString36))
			asFileReference ensureCreateDirectory.
	[ GtLCanonicalJson
		write: self fixtures descriptor asDictionary
		toFile: aDirectory / GtLWorkSessionDescriptor fileName.
	(aDirectory / 'logs' / 'agent-image-journal.jsonl') ensureCreateDirectory.
	aRun := self agentImageStartupOn: aDirectory.
	GtLOperationJournalExamples new within: 30 seconds value: [ aRun runOnce ].
	self assert: aRun operation isRefused.
	aStatus := GtLStartupStatus readFromDirectory: aDirectory.
	self assert: aStatus isFailed.
	self
		assert: ((aStatus steps first at: 'message')
				includesSubstring: 'it is a folder, not a file')
		description: [ aStatus steps first at: 'message' ] ]
		ensure: [ aDirectory ensureDeleteAll ].
	^ aStatus
]

{ #category : 'examples' }
GtLAgentImageStartupExamples >> aRefusedStartupWritesAFailedStatusWithItsReason [
	"A startup the runner refuses (here its journal cannot be read: a folder stands where the file belongs) writes a failed status with one failed row, Plan the startup, that says why, and the rows of its plan skipped. It starts no heartbeat, and it is not kept as the startup of its VM session: once the journal can be read again, the next startup of the same VM session runs."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.1 a refused startup is not sticky: its status says why, it starts no heartbeat, and a later startup of the same VM session runs'>
	| aDirectory aScope aRun aStatus aRetry |
	aDirectory := self fixtures descriptorDirectory.
	(aDirectory / 'logs' / 'agent-image-journal.jsonl') ensureCreateDirectory.
	aScope := GtLStartupScope new.
	aRun := (self agentImageStartupOn: aDirectory)
			scope: aScope;
			yourself.
	aRun runOnce.
	self assert: aRun operation isRefused.
	aStatus := GtLStartupStatus readFromDirectory: aDirectory.
	self assert: aStatus isFailed.
	self assert: (aStatus steps first at: 'label') equals: 'Plan the startup'.
	self assert: (aStatus steps first at: 'state') equals: 'failed'.
	self
		assert: ((aStatus steps first at: 'message') includesSubstring: 'cannot be read')
		description: [ aStatus steps first at: 'message' ].
	self
		assert: (aStatus steps allButFirst collect: [ :each | each at: 'state' ]) asSet asArray
		equals: #('skipped').
	self
		assert: (aStatus steps allButFirst collect: [ :each | each at: 'message' ]) asSet
				asArray
		equals: #('an earlier fatal step failed').
	self assert: aStatus operation equals: aRun operation id.
	aRun startHeartbeat.
	self assert: aRun heartbeatProcess isNil.
	self assert: aScope startups isEmpty.
	self assert: aScope current isNil.
	(aDirectory / 'logs' / 'agent-image-journal.jsonl') deleteAll.
	aRetry := (self agentImageStartupOn: aDirectory)
			scope: aScope;
			yourself.
	aRetry runOnce.
	self assert: aRetry operation isDone description: [ aRetry operation summary ].
	self assert: aRetry operation id equals: aRun operation id.
	self assert: (GtLStartupStatus readFromDirectory: aDirectory) isReady.
	^ aRetry operation
]

{ #category : 'examples' }
GtLAgentImageStartupExamples >> aSavedImageStartsWithTheIdsOfItsNewVmSession [
	"Each start makes a new operation environment from the image's VM session id: an agent image saved and started again names its startup after the new VM session, and the journal it shares with the earlier start holds both."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.6 each start takes the ids of its VM session: an agent image saved and started again names its startup after its new VM session'>
	| aDirectory aFirst aSecond theIds |
	aDirectory := self fixtures descriptorDirectory.
	aFirst := (self agentImageStartupOn: aDirectory) runOnce.
	aSecond := ((self agentImageStartupOn: aDirectory)
			vmSessionId: 'vm-session-2';
			yourself) runOnce.
	self assert: aFirst isDone.
	self assert: aSecond isDone description: [ aSecond summary ].
	self assert: aSecond id equals: 'agent-fix-parser-k3x9-vm-session-2-t1-startup'.
	theIds := ((self journalOf: aSecond target agentImageStartup)
			select: [ :each | (each at: 'event') = 'started' ])
			collect: [ :each | each at: 'operation' ].
	self
		assert: theIds asArray
		equals: {aFirst id.
				aSecond id}.
	self
		assert: (aSecond target operations collect: [ :each | each id -> each state ]) asArray
		equals: {aFirst id -> #done.
				aSecond id -> #done}.
	^ aSecond
]

{ #category : 'examples' }
GtLAgentImageStartupExamples >> aSingleStepAskedAgainAfterARestartAnswersItsPort [
	"A single step asked again with the same cause after the agent image started again (a new VM session, the same folder) answers the earlier run of the earlier VM session as its journal holds it, with its outputs: the port it bound."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.6 a single-step run of a running agent image answers a plain value, updates the status, and answers the earlier run to a request with the same cause'>
	| aDirectory aFirst anEnvironment aSecond anAnswer aPort |
	aDirectory := self fixtures descriptorDirectory.
	aFirst := self agentImageStartupOn: aDirectory.
	aFirst runOnce.
	self
		addService: 'mcp-2'
		port: 8311
		toDescriptorIn: aDirectory.
	self
		assert: (aFirst startAddedServiceNamed: 'mcp-2' causedBy: 'workbench-vm-7-4#3')
		equals: 8311.
	anEnvironment := GtLFakeAgentImageEnvironment new.
	aSecond := (self fixtures agentImageStartupOn: aDirectory environment: anEnvironment)
			vmSessionId: 'vm-session-2';
			yourself.
	aSecond runOnce.
	anAnswer := GtLCanonicalJson
			read: (aSecond
					runSingle: (GtLStartMcpServerAction service: 'mcp-2') asSpecDictionary
					causedBy: 'workbench-vm-7-4#3').
	self assert: (anAnswer at: 'state') equals: 'done'.
	self
		assert: (((anAnswer at: 'outputs') at: '1') at: 'boundPorts') asDictionary
		equals: (Dictionary new
				at: 'mcp-2' put: 8311;
				yourself).
	aPort := aSecond startAddedServiceNamed: 'mcp-2' causedBy: 'workbench-vm-7-4#3'.
	self assert: aPort equals: 8311.
	self
		assert: (anAnswer at: 'operation')
		equals: 'agent-fix-parser-k3x9-vm-session-1-t1-2'.
	^ anAnswer
]

{ #category : 'examples' }
GtLAgentImageStartupExamples >> aSingleStepCutByARestartIsAnsweredInterrupted [
	"A single step whose image stopped during it (its journal has its start, not its end) and that is asked again with the same cause after the agent image started again answers that earlier run as it reads back, interrupted, at once: it never ends in this image, and the step does not run twice."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.6 a single-step run cut by a restart is answered interrupted to a request with the same cause'>
	| aDirectory aFirst aJournal theLines anId aCut aSecond anAnswer |
	aDirectory := self fixtures descriptorDirectory.
	aFirst := self agentImageStartupOn: aDirectory.
	aFirst runOnce.
	self
		addService: 'mcp-2'
		port: 8311
		toDescriptorIn: aDirectory.
	self
		assert: (aFirst startAddedServiceNamed: 'mcp-2' causedBy: 'workbench-vm-7-4#3')
		equals: 8311.
	anId := 'agent-fix-parser-k3x9-vm-session-1-t1-2'.
	aJournal := aDirectory / 'logs' / 'agent-image-journal.jsonl'.
	theLines := aJournal contents lines.
	aCut := theLines
			detectIndex: [ :each | 
				| aLine |
				aLine := GtLCanonicalJson read: each.
				(aLine at: 'event') = 'stepEnded'
					and: [ (aLine at: 'operation' ifAbsent: [ nil ]) = anId ] ].
	aJournal
		writeStreamDo: [ :aStream | 
			aStream truncate.
			(theLines first: aCut - 1)
				do: [ :each | 
					aStream
						nextPutAll: each;
						lf ] ].
	aSecond := (self fixtures
			agentImageStartupOn: aDirectory
			environment: GtLFakeAgentImageEnvironment new)
			vmSessionId: 'vm-session-2';
			yourself.
	aSecond runOnce.
	anAnswer := GtLCanonicalJson
			read: (aSecond
					runSingle: (GtLStartMcpServerAction service: 'mcp-2') asSpecDictionary
					causedBy: 'workbench-vm-7-4#3').
	self assert: (anAnswer at: 'operation') equals: anId.
	self assert: (anAnswer at: 'state') equals: 'interrupted'.
	^ anAnswer
]

{ #category : 'examples' }
GtLAgentImageStartupExamples >> aSingleStepRunAnswersPlainDataAndUpdatesTheStatus [
	"Start MCP server on a running image is a single-step run: one startup step as an operation of the agent image, with the next id of its environment, caused by the workbench step that asks. It answers the bound port, a plain value, and the status gets the step's row and the port beside the others. Asked again with the same cause (a retried workbench step), it answers the earlier run as it ended and starts nothing."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.6 a single-step run of a running agent image answers a plain value, updates the status, and answers the earlier run to a request with the same cause'>
	| aDirectory anEnvironment aRun aPort anAnswer aStatus aSecondPort theRuns |
	aDirectory := self fixtures descriptorDirectory.
	anEnvironment := GtLFakeAgentImageEnvironment new.
	aRun := self fixtures agentImageStartupOn: aDirectory environment: anEnvironment.
	aRun runOnce.
	self
		addService: 'mcp-2'
		port: 8311
		toDescriptorIn: aDirectory.
	aPort := aRun startAddedServiceNamed: 'mcp-2' causedBy: 'workbench-vm-7-4#3'.
	self assert: aPort equals: 8311.
	aStatus := GtLStartupStatus readFromDirectory: aDirectory.
	self assert: aStatus isReady.
	self
		assert: (aStatus steps
				detect: [ :each | (each at: 'label') = 'Start MCP server (mcp-2)' ])
				asDictionary
		equals: (Dictionary new
				at: 'label' put: 'Start MCP server (mcp-2)';
				at: 'state' put: 'done';
				at: 'fatal' put: true;
				at: 'message' put: nil;
				yourself).
	self assert: (aStatus boundPorts at: 'mcp') equals: 8301.
	self assert: (aStatus boundPorts at: 'mcp-2') equals: 8311.
	self assert: aStatus operation equals: aRun operation id.
	theRuns := aRun target operations
			select: [ :each | each causeId = 'workbench-vm-7-4#3' ].
	self assert: theRuns size equals: 1.
	self assert: theRuns first id equals: 'agent-fix-parser-k3x9-vm-session-1-t1-2'.
	anAnswer := GtLCanonicalJson
			read: (aRun
					runSingle: (GtLStartMcpServerAction service: 'mcp-2') asSpecDictionary
					causedBy: 'workbench-vm-7-4#3').
	self assert: (anAnswer at: 'operation') equals: theRuns first id.
	self assert: (anAnswer at: 'state') equals: 'done'.
	self
		assert: (((anAnswer at: 'outputs') at: '1') at: 'boundPorts') asDictionary
		equals: (Dictionary new
				at: 'mcp-2' put: 8311;
				yourself).
	aSecondPort := aRun
			startAddedServiceNamed: 'mcp-2'
			causedBy: 'workbench-vm-7-4#3'.
	self assert: aSecondPort equals: 8311.
	self
		assert: (anEnvironment startedServers select: [ :each | each = 'mcp:8311' ]) size
		equals: 1.
	^ aStatus
]

{ #category : 'examples' }
GtLAgentImageStartupExamples >> aStartupWithStartupsOfItsOwnLeavesTheImagesStartupAlone [
	"A startup given a scope of its own (GtLStartupScope), as an example's or the fake processes service's images are, becomes the current one of that scope only: the image's own current startup, which the workbench image's sources reach and whose heartbeat beats, is neither replaced nor stopped, so the examples can run in an agent image."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-16 a startup given a scope of its own, as an example''s is, never replaces or stops the startup of the image it runs in'>
	| theImagesOwn aScope aRun |
	theImagesOwn := GtLAgentImageStartup current.
	aScope := GtLStartupScope new.
	aRun := (self agentImageStartupOn: self fixtures descriptorDirectory)
			scope: aScope;
			yourself.
	aRun runOnce.
	self assert: aRun operation isDone.
	self assert: GtLAgentImageStartup current == theImagesOwn.
	self assert: aRun currentRun == aRun.
	self assert: aScope current == aRun.
	^ aRun
]

{ #category : 'fixtures' }
GtLAgentImageStartupExamples >> addService: aName port: aPort toDescriptorIn: aDirectory [
	"What the workbench image does before it asks a running image to start a service: the service and its startup step go into session.json."

	| aDescriptor |
	aDescriptor := GtLWorkSessionDescriptor readFromDirectory: aDirectory.
	aDescriptor spec services
		add: (GtLServiceSpec mcp
				name: aName;
				port: aPort;
				yourself).
	aDescriptor spec startupSteps add: (GtLStartMcpServerAction service: aName).
	GtLCanonicalJson
		write: aDescriptor asDictionary
		toFile: aDirectory / GtLWorkSessionDescriptor fileName.
	^ aDescriptor
]

{ #category : 'fixtures' }
GtLAgentImageStartupExamples >> agentImageStartupOn: aDirectory [
	^ self fixtures
		agentImageStartupOn: aDirectory
		environment: GtLFakeAgentImageEnvironment new
]

{ #category : 'examples' }
GtLAgentImageStartupExamples >> anEarlierRefusalIsNoAnswerSoTheSingleStepRunsWhenAskedAgain [
	"A single step whose first attempt was refused (here its plan was refused) and that is asked again with the same cause runs: a refusal is no answer of an earlier run, so it never sticks."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.1 a refusal is not sticky: a single step asked again with the cause of a refused attempt runs'>
	| aDirectory aRun aPlan aRefused aPort theRuns |
	aDirectory := self fixtures descriptorDirectory.
	aRun := self agentImageStartupOn: aDirectory.
	aRun runOnce.
	self
		addService: 'mcp-2'
		port: 8311
		toDescriptorIn: aDirectory.
	aPlan := GtLStartupPlanner new
			planFor: (Dictionary new
					at: 'single'
						put: (GtLStartMcpServerAction service: 'mcp-2') asSpecDictionary;
					yourself)
			on: aRun target.
	aPlan refusal: 'refused for the example'.
	aRefused := aRun environment runner
			submit: aPlan
			confirmed: nil
			requester: 'workbench image'
			cause: 'workbench-vm-7-4#3'
			parent: nil.
	self assert: aRefused isRefused.
	aPort := aRun startAddedServiceNamed: 'mcp-2' causedBy: 'workbench-vm-7-4#3'.
	self assert: aPort equals: 8311.
	theRuns := aRun target operations
			select: [ :each | each causeId = 'workbench-vm-7-4#3' ].
	self
		assert: (theRuns collect: [ :each | each state ]) asArray
		equals: #(#refused #done).
	^ theRuns
]

{ #category : 'examples' }
GtLAgentImageStartupExamples >> anMcpServerStepMadeWithoutANameStartsTheMcpService [
	"A startup step that starts a service answers for its service by the name it uses: a step made without a name starts the default one (mcp, control), and the undo of an added MCP service removes the steps that start it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 a startup step names the service it starts'>
	self assert: (GtLStartMcpServerAction new startsService: 'mcp').
	self assert: (GtLStartPharoLinkAction new startsService: 'control').
	self assert: (GtLStartMcpServerAction new startsService: 'control') not.
	^ GtLStartMcpServerAction new
]

{ #category : 'examples' }
GtLAgentImageStartupExamples >> anUnknownStartupStepStartsNoService [
	"A startup step of a type this image does not read starts no service, so asking the steps which one starts a service passes over it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 a startup step names the service it starts'>
	| aDirectory aDictionary aSpec theStarting |
	aDirectory := self fixtures descriptorDirectory.
	aDictionary := GtLCanonicalJson
			read: (aDirectory / GtLWorkSessionDescriptor fileName) contents.
	((aDictionary at: 'spec') at: 'image')
		at: 'startupSteps'
		put: {Dictionary new
					at: 'type' put: 'vendorThing';
					at: 'label' put: 'A vendor step';
					yourself}
				, (((aDictionary at: 'spec') at: 'image') at: 'startupSteps') asArray.
	GtLCanonicalJson
		write: aDictionary
		toFile: aDirectory / GtLWorkSessionDescriptor fileName.
	aSpec := (GtLWorkSessionDescriptor readFromDirectory: aDirectory) spec.
	self assert: aSpec startupSteps first isResolved not.
	theStarting := aSpec startupSteps select: [ :each | each startsService: 'mcp' ].
	self assert: theStarting size equals: 1.
	self assert: theStarting first class equals: GtLStartMcpServerAction.
	^ aSpec
]

{ #category : 'examples' }
GtLAgentImageStartupExamples >> anUnknownStartupStepTypeFailsTheStartup [
	"A startup step of a type this image does not read is unresolved: its step is impossible and fatal, so it fails the startup, its row names the type and says why, and the later rows are skipped."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.6 a startup step of a type the agent image does not read fails the startup with its reason'>
	| aDirectory aDictionary theSteps aRun aStatus aRow |
	aDirectory := self fixtures descriptorDirectory.
	aDictionary := GtLCanonicalJson
			read: (aDirectory / GtLWorkSessionDescriptor fileName) contents.
	theSteps := ((aDictionary at: 'spec') at: 'image') at: 'startupSteps'.
	((aDictionary at: 'spec') at: 'image')
		at: 'startupSteps'
		put: {Dictionary new
					at: 'type' put: 'vendorThing';
					at: 'label' put: 'A vendor step';
					yourself} , theSteps asArray.
	GtLCanonicalJson
		write: aDictionary
		toFile: aDirectory / GtLWorkSessionDescriptor fileName.
	aRun := self agentImageStartupOn: aDirectory.
	aRun runOnce.
	self assert: aRun operation state equals: #failed.
	aStatus := GtLStartupStatus readFromDirectory: aDirectory.
	self assert: aStatus isFailed.
	aRow := aStatus steps first.
	self
		assert: (aRow at: 'label')
		equals: 'Unknown startupStep type ''vendorThing'''.
	self assert: (aRow at: 'state') equals: 'failed'.
	self assert: (aRow at: 'fatal').
	self
		assert: ((aRow at: 'message') includesSubstring: 'vendorThing')
		description: [ aRow at: 'message' ].
	self
		assert: (aStatus steps allButFirst collect: [ :each | each at: 'state' ]) asSet asArray
		equals: #('skipped').
	^ aStatus
]

{ #category : 'examples' }
GtLAgentImageStartupExamples >> commandLinePortOptionsNameTheirServices [
	"The gtWorkSession command line gives a service its port with --<service>Port=<port>: the service is what comes before Port=, also when its name has a capital P of its own."

	<gtExample>
	<return: #Dictionary>
	<gtLRequirement: 'agent-workbench/request-17.6 the gtWorkSession command line gives each service named in an option --<service>Port=<port> that port'>
	| aHandler thePorts |
	aHandler := GtLWorkSessionCommandLineHandler
			commandLine: (CommandLineArguments
					withArguments: #('gtWorkSession' '--descriptor=/sessions/a/session.json' '--mcpPort=8301' '--gtPharoLinkPort=7000')).
	thePorts := aHandler portOverrides.
	self
		assert: thePorts
		equals: (Dictionary new
				at: 'mcp' put: 8301;
				at: 'gtPharoLink' put: 7000;
				yourself).
	^ thePorts
]

{ #category : 'fixtures' }
GtLAgentImageStartupExamples >> evaluate: aSource on: anAgentImageStartup [
	"A source the workbench image sends through the control channel, evaluated on anAgentImageStartup in place of the image's own current startup."

	self assert: (aSource beginsWith: 'GtLAgentImageStartup current ').
	^ (OpalCompiler new
		source: '[ :anAgentImageStartup | '
				, (aSource copyReplaceAll: 'GtLAgentImageStartup current' with: 'anAgentImageStartup')
				, ' ]';
		evaluate) value: anAgentImageStartup
]

{ #category : 'fixtures' }
GtLAgentImageStartupExamples >> fixtures [
	^ GtLAgentImagePackageExamples new
]

{ #category : 'fixtures' }
GtLAgentImageStartupExamples >> journalOf: anAgentImageStartup [
	^ (GtLJournal file: anAgentImageStartup journalFile) read lines
]

{ #category : 'examples' }
GtLAgentImageStartupExamples >> theAgentImageWritesItsOwnBeaconLog [
	"An agent image with Beacon (Gt4Llm-Operations-Beacon loaded) writes the events of its operations to logs/beacon-agent-<VM session>.jsonl beside its journal; the class is named through the image environment, so an image without Beacon starts the same way, without the file."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.5 the agent image writes its own Beacon file when it has Beacon, and starts the same without it'>
	| aDirectory aRun aFile theLines aWithout |
	aDirectory := self fixtures descriptorDirectory.
	aRun := self fixtures
			agentImageStartupOn: aDirectory
			environment: (GtLFakeAgentImageEnvironment new
					beaconEmitterClass: (Smalltalk globals at: #GtLBeaconEmitter ifAbsent: [ nil ]);
					yourself).
	[ aRun runOnce ] ensure: [ aRun stopBeaconLog ].
	aFile := aDirectory / 'logs' / 'beacon-agent-vm-session-1.jsonl'.
	(Smalltalk globals includesKey: #GtLBeaconEmitter)
		ifTrue: [ self assert: aFile exists.
			theLines := aFile contents lines.
			self
				assert: (theLines anySatisfy: [ :each | each includesSubstring: aRun operation id ])
				description: [ aFile contents ] ].
	aWithout := self fixtures descriptorDirectory.
	(self agentImageStartupOn: aWithout) runOnce.
	self assert: (aWithout / 'logs' / 'beacon-agent-vm-session-1.jsonl') exists not.
	self assert: (GtLStartupStatus readFromDirectory: aWithout) isReady.
	^ aFile
]

{ #category : 'examples' }
GtLAgentImageStartupExamples >> theFacadeAnswersTodaysWorkbenchSources [
	"The sources the workbench image sends through the control channel, with the cause and without it (a workbench image of another version), evaluated on a startup in place of the image's own one, answer plain values: the bound port, and the rows of Refresh configuration as JSON text."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.6 the remote selectors of GtLAgentImageStartup answer plain values to the sources the workbench image sends'>
	| aDirectory aRun theAnswers |
	aDirectory := self fixtures descriptorDirectory.
	aRun := self agentImageStartupOn: aDirectory.
	aRun runOnce.
	self
		addService: 'mcp-2'
		port: 8311
		toDescriptorIn: aDirectory.
	self
		addService: 'mcp-3'
		port: 8312
		toDescriptorIn: aDirectory.
	theAnswers := {GtLAgentImageStartup
				startAddedServiceNamedSource: 'mcp-2'
				causedBy: 'workbench-vm-7-4#3'.
			'GtLAgentImageStartup current startAddedServiceNamed: ''mcp-3'''.
			GtLAgentImageStartup
				rewriteAgentConfigurationDryRunSource: true
				causedBy: 'workbench-vm-7-5#2'.
			'GtLAgentImageStartup current rewriteAgentConfigurationDryRun: false'}
			collect: [ :each | self evaluate: each on: aRun ].
	self assert: (theAnswers first: 2) equals: #(8311 8312).
	self
		assert: ((theAnswers last: 2) collect: [ :each | GtLCanonicalJson read: each ])
		equals: #(#() #()).
	^ theAnswers
]

{ #category : 'examples' }
GtLAgentImageStartupExamples >> theStartupIsAnOperationThatKeepsTheStatusContract [
	"The startup of an agent image is an operation of the agent image on its target, journaled in logs/agent-image-journal.jsonl: its id names the agent image, the VM session and the startup; its cause is the Start that started the image. The status it writes is the one the workbench image has always read, with the operation as one more key."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.6 the startup is an operation of the agent image, journaled, whose status keeps its contract and names the operation and its cause'>
	| aDescriptor aDirectory aRun anOperation aStatus theLines |
	aDescriptor := self fixtures descriptor.
	aDescriptor startOperation: 'workbench-vm-7-1'.
	aDirectory := self fixtures descriptorDirectoryOf: aDescriptor.
	aRun := self agentImageStartupOn: aDirectory.
	anOperation := aRun runOnce.
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: anOperation id
		equals: 'agent-fix-parser-k3x9-vm-session-1-t1-startup'.
	self assert: anOperation causeId equals: 'workbench-vm-7-1'.
	self assert: anOperation target class equals: GtLAgentImageOperationTarget.
	self
		assert: (anOperation plan steps collect: [ :each | each action jsonType ]) asArray
		equals: #('stopDuplicateServers' 'startMcpServer' 'startPharoLink' 'block' 'markWorlds').
	self
		assert: (anOperation plan steps collect: [ :each | each isBestEffort ]) asArray
		equals: #(true false false false true).
	aStatus := GtLStartupStatus readFromDirectory: aDirectory.
	self assert: aStatus isReady.
	self assert: aStatus operation equals: anOperation id.
	self assert: aStatus cause equals: 'workbench-vm-7-1'.
	self assert: aStatus codeVersion equals: GtLAgentImageStartup codeVersion.
	self
		assert: (aStatus steps collect: [ :each | (each at: 'label') -> (each at: 'state') ])
				asArray
		equals: {'Stop servers that must not run twice' -> 'done'.
				'Start MCP server (mcp)' -> 'done'.
				'Start PharoLink server (control)' -> 'done'.
				'Turn off outside connections' -> 'done'.
				'Mark worlds' -> 'done'}.
	self
		assert: (aStatus steps collect: [ :each | each at: 'fatal' ]) asArray
		equals: #(false true true true false).
	self assert: (aStatus boundPorts at: 'mcp') equals: 8301.
	theLines := ((self journalOf: aRun)
			select: [ :each | (each at: 'operation' ifAbsent: [ nil ]) = anOperation id ])
			collect: [ :each | each at: 'event' ].
	self assert: theLines first equals: 'started'.
	self assert: theLines last equals: 'ended'.
	self assert: (theLines select: [ :each | each = 'stepEnded' ]) size equals: 5.
	^ anOperation
]

{ #category : 'examples' }
GtLAgentImageStartupExamples >> theStartupsOfAnEarlierVmSessionAreNotKept [
	"The image keeps the startup of each session folder of its VM session as the id of its operation, and forgets those of earlier VM sessions: an agent image saved and started again does not carry the startups of all its earlier VM sessions."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-6 the startup DoIt evaluated twice runs the steps once per VM session'>
	| aDirectory aScope aFirst aSecond |
	aDirectory := self fixtures descriptorDirectory.
	aScope := GtLStartupScope new.
	aFirst := (self agentImageStartupOn: aDirectory)
			scope: aScope;
			yourself.
	aFirst runOnce.
	self
		assert: aScope startups associations asArray
		equals: {('vm-session-1|' , aDirectory fullName) -> aFirst operation id}.
	aSecond := (self agentImageStartupOn: aDirectory)
			scope: aScope;
			vmSessionId: 'vm-session-2';
			yourself.
	aSecond runOnce.
	self
		assert: aScope startups associations asArray
		equals: {('vm-session-2|' , aDirectory fullName) -> aSecond operation id}.
	self assert: aScope current == aSecond.
	^ aScope
]

{ #category : 'examples' }
GtLAgentImageStartupExamples >> theStatusIsWrittenAfterEveryStepEvent [
	"The status is written after every step event, not only at the end, so the workbench image's wait sees the step that runs: a block step that reads startup-status.json while it runs finds the startup starting, its own row running, the rows before it done, and the operation named."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.6 the startup writes its status after every step event, so the step that runs is seen while it runs'>
	| aDescriptor aDirectory aRun aSeen theRows |
	aDescriptor := self fixtures descriptor.
	aDescriptor spec startupSteps
		add: (GtLBlockStartupAction
				label: 'Look at the status'
				source: '[ :aRun | aRun keep: (aRun sessionDirectory / ''startup-status.json'') contents as: ''seen'' ]').
	aDirectory := self fixtures descriptorDirectoryOf: aDescriptor.
	aRun := self agentImageStartupOn: aDirectory.
	aRun runOnce.
	self assert: aRun operation isDone description: [ aRun operation summary ].
	aSeen := GtLCanonicalJson read: (aRun keptObjects at: 'seen').
	self assert: (aSeen at: 'state') equals: 'starting'.
	self assert: (aSeen at: 'operation') equals: aRun operation id.
	theRows := (aSeen at: 'steps')
			collect: [ :each | (each at: 'label') -> (each at: 'state') ].
	self assert: theRows last equals: 'Look at the status' -> 'running'.
	self
		assert: (theRows allButLast collect: [ :each | each value ]) asSet asArray
		equals: #('done').
	^ aSeen
]

{ #category : 'examples' }
GtLAgentImageStartupExamples >> theStatusKeepsTodaysStatesOfTheSteps [
	"The rows of the status keep the states the workbench image has always read: a step skipped because its check was satisfied is done, a cancelled or interrupted one failed, one checking or pending is pending, and one that never ran was skipped."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.6 the status rows keep the states of the steps'>
	| aWriter theStates |
	aWriter := GtLStartupStatusWriter new.
	theStates := #(#skipped #cancelled #interrupted #checking #pending #notRun #running #done #failed)
			collect: [ :each | each -> (aWriter statusStateOf: each) ].
	self
		assert: theStates
		equals: {#skipped -> #done.
				#cancelled -> #failed.
				#interrupted -> #failed.
				#checking -> #pending.
				#pending -> #pending.
				#notRun -> #skipped.
				#running -> #running.
				#done -> #done.
				#failed -> #failed}.
	^ theStates
]
