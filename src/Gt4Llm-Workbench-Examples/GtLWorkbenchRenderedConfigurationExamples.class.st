"
I test how the workbench image renders the agent configuration into agent-configuration.json and how the agent image writes the agent folder from that file.

My examples cover:
- the render ({{gtClass:GtLAgentConfigurationRenderer}}, {{gtClass:GtLRenderAgentConfigurationAction}}): Create renders once, before the image starts, into a file that reads back as written and holds no secret value ({{gtMethod:GtLWorkbenchRenderedConfigurationExamples>>#createRendersOnce}}); a work session without an agent renders nothing;
- the check of the render step: it renders in memory and writes nothing, and it is done while the file holds what it would write ({{gtMethod:GtLWorkbenchRenderedConfigurationExamples>>#theRenderCheckWritesNothingAndAStartRendersOnce}}); the render its check made is the one a start writes, also when a Check now runs meanwhile;
- the write in the agent image ({{gtClass:GtLWorkbenchConfigurationWriter}}): with the agent-image packages alone it writes what was rendered ({{gtMethod:GtLWorkbenchRenderedConfigurationExamples>>#renderedEqualsWritten}}), and with the folder delivery the agent image's MCP server gets the port the image bound;
- Refresh configuration: of a running image it renders, asks the image what it would write, then has it write; of an image that is not running it only renders ({{gtMethod:GtLWorkbenchRenderedConfigurationExamples>>#refreshReRendersBeforeTheDryRun}});
- a failed write is the work session's Agent configuration problem until a write succeeds, and only the built-in writer's step counts ({{gtMethod:GtLWorkbenchRenderedConfigurationExamples>>#failedConfigurationWriteIsAWorkSessionProblem}});
- an image-side strategy in a workbench package that agent images do not load is a problem of the spec.

They run with fakes: a Create in a memory workbench, then the agent image's startup in process on the session folder ({{gtClass:GtLFakeAgentImageEnvironment}}); {{gtClass:GtLExampleCountingPart}} counts the renders.

{{gtExample:GtLWorkbenchRenderedConfigurationExamples>>#renderedConfigurationRoundTrips|codeExpanded=false|previewExpanded=true|previewHeight=250}}
"
Class {
	#name : 'GtLWorkbenchRenderedConfigurationExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Agent',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Agent'
}

{ #category : 'examples' }
GtLWorkbenchRenderedConfigurationExamples >> aCheckNowWhileAStartRunsLeavesTheRenderOfItsStep [
	"A Check now of the render step, made while a start runs, between the check of that step and its perform: it renders in memory on a step of its own, so the start's step writes the render its own check made, not the one of Check now."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 the render step''s check writes nothing, and a start renders the agent configuration once'>
	| aWorkSession aPart aStart aRenderStep aMarker aCheckNow |
	aWorkSession := self createdWorkSession.
	self assert: aWorkSession stopImage isDone.
	aPart := GtLExampleCountingPart new.
	aWorkSession spec configurationParts add: aPart.
	aStart := aWorkSession newOperation: #startImage with: nil.
	aStart buildSteps.
	aRenderStep := aStart plan steps
			detect: [ :each | each label = 'Render the agent configuration' ].
	aMarker := Object new.
	aStart announcer
		when: GtLOperationChanged
		do: [ :anAnnouncement | 
			(aCheckNow isNil
				and: [ aStart events last name = #stepChecked
						and: [ aStart events last step = aRenderStep index ] ])
				ifTrue: [ aCheckNow := (aStart stepRuns detect: [ :each | each planStep == aRenderStep ])
							checkNow ] ]
		for: aMarker.
	[ aWorkSession submissions submit: aStart confirmed: nil ]
		ensure: [ aStart announcer unsubscribe: aMarker ].
	self assert: aStart isDone description: [ aStart summary ].
	self assert: aCheckNow isNeeded.
	self assert: aPart renders equals: 2.
	self
		assert: ((self renderedOf: aWorkSession) records
				anySatisfy: [ :each | (each at: 'contents' ifAbsent: [ nil ]) = 'render 1' ]).
	^ aStart
]

{ #category : 'examples' }
GtLWorkbenchRenderedConfigurationExamples >> aFailedClientWriterStepIsNotTheWorkbenchConfigurationProblem [
	"Only the built-in writer's step, by its exact label, is the work session's problem 'Agent configuration': a client's writer step that failed without being fatal is a failed step of the image, not the workbench's configuration missing."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 the problem "Agent configuration" is the failed step of the built-in writer only, never a client writer''s step'>
	| aWorkSession aStatus |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aStatus := GtLStartupStatus readFromDirectory: aWorkSession directory.
	aStatus
		step: 'Write the agent configuration (Example client configuration)'
		state: #failed
		fatal: false
		message: 'the client wrote nothing'.
	aStatus writeToDirectory: aWorkSession directory.
	aWorkSession workbench monitor probe: aWorkSession.
	self assert: aWorkSession agentConfigurationProblem isNil.
	aStatus
		step: GtLWriteAgentConfigurationAction builtInLabel
		state: #failed
		fatal: false
		message: 'not valid JSON'.
	aStatus writeToDirectory: aWorkSession directory.
	aWorkSession workbench monitor probe: aWorkSession.
	self
		assert: aWorkSession agentConfigurationProblem
		equals: 'Agent configuration: not valid JSON'.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchRenderedConfigurationExamples >> aStepInAWorkbenchPackageIsASpecProblem [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.1 a startup step whose class is in a workbench package that agent images do not load is a problem of the New session form, and its package never becomes a bootstrap package'>
	| aRequest aStep theProblems |
	aRequest := GtLWorkbenchExamples new
			requestIn: GtLWorkbenchExamples new memoryWorkbench.
	aStep := GtLStartupActionInTheWorkbenchPackageExample
			label: 'Turn off outside connections'
			source: '[ :aRun | aRun keep: true as: ''sandboxed'' ]'.
	aRequest draftSpec startupSteps add: aStep.
	theProblems := aRequest validate
			select: [ :each | each source = 'Startup steps' ].
	self
		assert: (theProblems collect: [ :each | each text ]) asArray
		equals: #('GtLStartupActionInTheWorkbenchPackageExample is in Gt4Llm-Workbench-Examples, which agent images do not load: a client step belongs in a package of its own').
	self assert: (aRequest spec bootstrapPackages includes: 'Gt4Llm-Workbench-Examples') not.
	^ theProblems
]

{ #category : 'examples' }
GtLWorkbenchRenderedConfigurationExamples >> agentImagePackagesAloneWriteTheFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 agent-workbench/rule-27 an agent image writes the agent folder with the agent-image packages alone: its bootstrap is Host, Operations, Operations-Beacon and the agent-image package, never Gt4Llm-Workbench; the writer, the rendered file and the scratch folder are classes of the agent-image package, the renderer one of the workbench package; and the folder is written'>
	| aWorkSession |
	aWorkSession := self createdWorkSession.
	self
		assert: aWorkSession spec bootstrapPackages asArray
		equals: GtLWorkbenchPackages agentImagePackageNames.
	self
		assert: (aWorkSession spec bootstrapPackages includes: 'Gt4Llm-Workbench') not.
	self
		assert: ({GtLWorkbenchConfigurationWriter.
				GtLRenderedAgentConfiguration.
				GtLScratchFolderContributions.
				GtLWriteAgentConfigurationAction}
				collect: [ :each | each package name asString ]) asSet asArray
		equals: {GtLWorkbenchPackages agentImagePackageName}.
	self
		assert: GtLAgentConfigurationRenderer package name asString
		equals: 'Gt4Llm-Workbench'.
	self
		assert: (aWorkSession configurationRecord ownedFiles includesKey: 'CLAUDE.md').
	self assert: (aWorkSession agentFolder directory / 'CLAUDE.md') exists.
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkbenchRenderedConfigurationExamples >> assertRecord: aRecord isWrittenIn: aWorkSession [
	| aKind aValue |
	aKind := aRecord at: 'kind'.
	aKind = 'file'
		ifTrue: [ ^ self
				assert: (aWorkSession agentFolder directory resolveString: (aRecord at: 'path'))
						contents
				equals: (aRecord at: 'contents') withUnixLineEndings ].
	aValue := (aRecord at: 'keys')
			inject: (self jsonOf: aWorkSession at: (aRecord at: 'file'))
			into: [ :aDictionary :aKey | aDictionary at: aKey ].
	aKind = 'list'
		ifTrue: [ ^ self
				assert: ((aRecord at: 'value') allSatisfy: [ :each | aValue includes: each ]) ].
	self assert: aValue equals: (aRecord at: 'value')
]

{ #category : 'fixtures' }
GtLWorkbenchRenderedConfigurationExamples >> create: aRequest [
	^ GtLWorkbenchClaudeSettingsExamples new create: aRequest
]

{ #category : 'examples' }
GtLWorkbenchRenderedConfigurationExamples >> createRendersOnce [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 Create renders the agent configuration once, through its start: its plan has one step "Render the agent configuration", before the image starts, and the agent folder Create prepares holds none of the workbench''s configuration until the agent image writes it'>
	| aWorkbench anOperation theLabels |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	anOperation := aWorkbench
			create: (GtLWorkbenchExamples new requestIn: aWorkbench).
	self assert: anOperation isDone description: [ anOperation summary ].
	theLabels := (anOperation steps collect: [ :each | each label ]) asArray.
	self
		assert: (theLabels select: [ :each | each = 'Render the agent configuration' ]) size
		equals: 1.
	self
		assert: (theLabels indexOf: 'Render the agent configuration')
				< (theLabels indexOf: 'Start image').
	self
		assert: ((anOperation steps
				detect: [ :each | each label = 'Render the agent configuration' ]) message
				beginsWith: 'rendered: ').
	^ anOperation
]

{ #category : 'fixtures' }
GtLWorkbenchRenderedConfigurationExamples >> createdWorkSession [
	^ self
		create: (GtLWorkbenchExamples new requestIn: GtLWorkbenchExamples new memoryWorkbench)
]

{ #category : 'examples' }
GtLWorkbenchRenderedConfigurationExamples >> failedConfigurationWriteIsAWorkSessionProblem [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 a failed write of the agent configuration in the agent image does not stop it, and while its status says so it is a problem of the work session, "Agent configuration: <message>", in its row, and a launch says the agent starts without it; a Refresh configuration that writes it, or the next start that writes it, ends the problem, and the next launch says nothing'>
	| aWorkSession aSettings aProblem aLaunch aRun aRefresh |
	aWorkSession := self createdWorkSession.
	self assert: aWorkSession agentConfigurationProblem isNil.
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession stopImage isDone.
	aSettings := GtLAtomicFile
			on: aWorkSession agentFolder directory / '.claude' / 'settings.json'.
	aSettings write: '{ "hooks": { , }'.
	self assert: aWorkSession startImage isDone.
	aWorkSession workbench monitor probe: aWorkSession.
	aProblem := aWorkSession agentConfigurationProblem.
	self assert: (aProblem beginsWith: 'Agent configuration: ').
	self assert: (aProblem includesSubstring: 'not valid JSON').
	self assert: (aWorkSession problems notes includes: aProblem).
	aLaunch := aWorkSession
			launch: (GtLAgentLaunch newConversationWith: 'Next task').
	self assert: aLaunch isDone description: [ aLaunch summary ].
	self
		assert: ((aLaunch steps detect: [ :each | each label = 'Prepare launch' ]) message
				includesSubstring: '; the agent starts without the workbench''s configuration: '
						, (aProblem allButFirst: 'Agent configuration: ' size)
						, '; Refresh configuration writes it again').
	self assert: aWorkSession stopAgent isDone.
	aRun := self startImageOf: aWorkSession failingOn: #().
	aWorkSession workbench monitor probe: aWorkSession.
	self assert: aWorkSession agentConfigurationProblem notNil.
	GtLCanonicalJson write: Dictionary new toFile: aSettings file.
	GtLWorkbenchAgentImageConfigurationExamples new
		answerRefreshesOf: aWorkSession
		by: aRun.
	aRefresh := aWorkSession submitOperation: #refreshConfiguration.
	self assert: aRefresh isDone description: [ aRefresh summary ].
	aWorkSession workbench monitor probe: aWorkSession.
	self assert: aWorkSession agentConfigurationProblem isNil.
	aLaunch := aWorkSession
			launch: (GtLAgentLaunch newConversationWith: 'After the refresh').
	self assert: aLaunch isDone description: [ aLaunch summary ].
	self
		assert: ((aLaunch steps detect: [ :each | each label = 'Prepare launch' ]) message
				includesSubstring: 'without the workbench''s configuration') not.
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession stopImage isDone.
	aSettings write: '{ "hooks": { , }'.
	self assert: aWorkSession startImage isDone.
	aWorkSession workbench monitor probe: aWorkSession.
	self assert: aWorkSession agentConfigurationProblem notNil.
	self assert: aWorkSession stopImage isDone.
	GtLCanonicalJson write: Dictionary new toFile: aSettings file.
	self assert: aWorkSession startImage isDone.
	aWorkSession workbench monitor probe: aWorkSession.
	self assert: aWorkSession agentConfigurationProblem isNil.
	^ aProblem
]

{ #category : 'examples' }
GtLWorkbenchRenderedConfigurationExamples >> imageMcpServerEntryIsResolvedWithTheBoundPort [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 agent-workbench/request-9.3 the agent image fills the imageMcpServer record with the name of its server and the URL of the port it bound: when the allocated port is taken and the service falls back to another, .mcp.json names that port and enabledMcpjsonServers enables the server'>
	| aWorkbench aRequest aWorkSession aPort aRun aBound |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	self assert: (aRequest useMcpDeliveryChoice: #agentFolder) lastRefusal isNil.
	aWorkSession := self create: aRequest.
	aPort := (aWorkSession spec serviceNamed: aWorkSession spec agentMcpServiceName)
			port.
	aRun := self startImageOf: aWorkSession failingOn: {aPort}.
	aBound := aRun status boundPorts at: aWorkSession spec agentMcpServiceName.
	self assert: aBound ~= aPort.
	self
		assert: (((self jsonOf: aWorkSession at: '.mcp.json') at: 'mcpServers') at: 'gtoolkit')
		equals: (GtLAgentImageMcpServer
				claudeEntryAt: 'http://127.0.0.1:' , aBound printString , '/').
	self
		assert: ((self jsonOf: aWorkSession at: '.claude/settings.local.json')
				at: 'enabledMcpjsonServers') asArray
		equals: #('gtoolkit').
	^ aRun
]

{ #category : 'fixtures' }
GtLWorkbenchRenderedConfigurationExamples >> imageMcpServerRecordsOf: aWorkSession [
	^ (self renderedOf: aWorkSession) records
		select: [ :each | (each at: 'kind') = 'imageMcpServer' ]
]

{ #category : 'examples' }
GtLWorkbenchRenderedConfigurationExamples >> imageSideStrategiesOfTheBaselineAreInAgentImagePackages [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.1 every image-side strategy class of the workbench''s baseline (startup steps and writers of the agent configuration) is in an agent-image package, and the example client step in a client package of its own (Gt4Llm-Workbench-ExampleClient, the baseline''s group ExampleClient); a strategy in a workbench package that agent images do not load, such as Gt4Llm-Workbench, is a problem of the spec, not a bootstrap package'>
	| theClasses theOutside aSpec |
	theClasses := GtLStartupAction withAllSubclasses
			, GtLImageAgentConfigurationWriter withAllSubclasses
			select: [ :each | 
				each ~~ GtLStartupActionInTheWorkbenchPackageExample
					and: [ GtLWorkbenchPackages packageNames includes: each package name asString ] ].
	theOutside := theClasses
			reject: [ :each | GtLWorkbenchPackages agentImagePackageNames includes: each package name asString ].
	self
		assert: theOutside isEmpty
		description: [ 'image-side strategies outside the agent-image packages: '
				, (', ' join: (theOutside collect: [ :each | each name ])) ].
	self
		assert: GtLExampleClientStartupAction package name asString
		equals: 'Gt4Llm-Workbench-ExampleClient'.
	self
		assert: (GtLWorkbenchPackages packageNames includes: 'Gt4Llm-Workbench-ExampleClient')
				not.
	aSpec := GtLWorkbenchExamples new request spec.
	self
		assert: (aSpec image isWorkbenchPackageAgentImagesDoNotLoad: 'Gt4Llm-Workbench').
	self
		assert: (aSpec image
				isWorkbenchPackageAgentImagesDoNotLoad: 'Gt4Llm-Workbench-ExampleClient')
				not.
	self
		assert: (aSpec image
				isWorkbenchPackageAgentImagesDoNotLoad: GtLWorkbenchPackages agentImagePackageName)
				not.
	self assert: aSpec imageSideStrategyProblems isEmpty.
	^ theClasses
]

{ #category : 'fixtures' }
GtLWorkbenchRenderedConfigurationExamples >> jsonOf: aWorkSession at: aRelativePath [
	^ GtLWorkbenchAgentImageConfigurationExamples new
		jsonOf: aWorkSession
		at: aRelativePath
]

{ #category : 'examples' }
GtLWorkbenchRenderedConfigurationExamples >> noAgentSpecHasNoConfigurationStep [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 a work session without an agent has no step that writes the agent configuration and its start renders nothing; a spec with an agent has the built-in writer''s step once, however often the request is validated'>
	| aWorkbench aRequest anOperation |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest validate.
	aRequest validate.
	self
		assert: (aRequest spec startupSteps select: [ :each | each writesBuiltInConfiguration ])
				size
		equals: 1.
	aRequest useNoAgent.
	aRequest validate.
	self
		assert: (aRequest spec startupSteps
				anySatisfy: [ :each | each isAgentConfigurationStep ]) not.
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: (anOperation steps
				anySatisfy: [ :each | each label = 'Render the agent configuration' ]) not.
	self
		assert: (anOperation workSession directory / GtLRenderedAgentConfiguration fileName)
				exists not.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchRenderedConfigurationExamples >> onlyFolderDeliveryRendersTheImageMcpServer [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 agent-workbench/request-9.3 only the delivery of MCP servers by the agent folder''s .mcp.json renders the agent image''s MCP server, one record of the service the agents use with {name} and {url} where the agent image puts them; the other deliveries carry it in the run''s files at launch and render none'>
	| aWorkbench aRequest aWorkSession theRecords aRecord |
	self assert: (self imageMcpServerRecordsOf: self createdWorkSession) isEmpty.
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	self assert: (aRequest useMcpDeliveryChoice: #agentFolder) lastRefusal isNil.
	aWorkSession := self create: aRequest.
	theRecords := self imageMcpServerRecordsOf: aWorkSession.
	self assert: theRecords size equals: 1.
	aRecord := theRecords first.
	self
		assert: (aRecord at: 'service')
		equals: aWorkSession spec agentMcpServiceName.
	self
		assert: ((aRecord at: 'entry') at: 'keys') asArray
		equals: #('mcpServers' '{name}').
	self assert: (((aRecord at: 'entry') at: 'value') at: 'url') equals: '{url}'.
	self assert: ((aRecord at: 'enabling') at: 'element') equals: '{name}'.
	^ aRecord
]

{ #category : 'examples' }
GtLWorkbenchRenderedConfigurationExamples >> refreshOfAnImageNotRunningRendersOnly [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 Refresh configuration of a work session whose agent image is not running (Stopped, Startup failed, Image down) renders only, so a render failure shows at once, and writes nothing in the agent folder: its step says the agent image writes it at its next start; one whose image does not answer is refused'>
	| theWorkSessions thePlans anUnresponsive aRefused |
	theWorkSessions := {GtLWorkbenchExamples new stoppedWorkSession.
			self startupFailedWorkSession.
			GtLWorkbenchExamples new crashedImageWithLiveAgent}.
	thePlans := theWorkSessions
			collect: [ :aWorkSession | 
				| aSettings aBefore anAction aPlan |
				aSettings := aWorkSession agentFolder directory / '.claude'
						/ 'settings.json'.
				aBefore := aSettings exists ifTrue: [ aSettings contents ].
				anAction := GtLWorkbenchExamples new refreshActionOf: aWorkSession.
				aPlan := anAction plan.
				self
					assert: (aPlan steps collect: [ :each | each label ]) asArray
					equals: #('Render the agent configuration').
				anAction confirm: aPlan.
				self assert: aPlan isDone description: [ aPlan summary ].
				self
					assert: (aPlan stepRuns first message
							beginsWith: GtLRefreshConfigurationPlanner notRunningNote).
				self
					assert: (aSettings exists ifTrue: [ aSettings contents ])
					equals: aBefore.
				self
					assert: (aWorkSession directory / GtLRenderedAgentConfiguration fileName) exists.
				aPlan ].
	anUnresponsive := GtLWorkbenchExamples new unresponsiveImage.
	aRefused := anUnresponsive submitOperation: #refreshConfiguration.
	self assert: aRefused isRefused description: [ aRefused summary ].
	self assert: (aRefused summary includesSubstring: 'does not answer').
	^ thePlans
]

{ #category : 'examples' }
GtLWorkbenchRenderedConfigurationExamples >> refreshReRendersBeforeTheDryRun [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 Refresh configuration of a running work session renders first, then asks the agent image what it would write from the file just rendered, then has it write: with nothing changed the render leaves the file as it is; after an edit of the instructions page it renders the page''s text, which the dry run then names'>
	| aWorkbench aRequest aPage aWorkSession anAction aPlan aDigest |
	aWorkbench := GtLWorkbenchInstructionsExamples new workbenchWithARulesPage.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aPage := aRequest createInstructionsPage.
	aWorkSession := GtLWorkbenchAgentImageConfigurationExamples new
			answeringRefreshes: (aWorkbench create: aRequest) workSession.
	aDigest := (self renderedOf: aWorkSession) digest.
	anAction := GtLWorkbenchExamples new refreshActionOf: aWorkSession.
	aPlan := anAction plan.
	anAction confirm: aPlan.
	self assert: aPlan isDone description: [ aPlan summary ].
	self assert: (aPlan stepRuns first message beginsWith: 'unchanged: ').
	self assert: (self renderedOf: aWorkSession) digest equals: aDigest.
	aPage page addSnippet: (LeTextSnippet string: 'Explain each change.').
	anAction := GtLWorkbenchExamples new refreshActionOf: aWorkSession.
	aPlan := anAction plan.
	self
		assert: (aPlan steps collect: [ :each | each label ]) asArray
		equals: #('Render the agent configuration' 'Ask the agent image what it would write' 'Rewrite in the agent image').
	anAction confirm: aPlan.
	self assert: aPlan isDone description: [ aPlan summary ].
	self assert: (aPlan steps first message beginsWith: 'rendered: ').
	self assert: (self renderedOf: aWorkSession) digest ~= aDigest.
	self assert: (aPlan steps second message includesSubstring: 'CLAUDE.md').
	^ aPlan
]

{ #category : 'examples' }
GtLWorkbenchRenderedConfigurationExamples >> renderedConfigurationRoundTrips [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 the workbench image renders the agent configuration into agent-configuration.json in the session folder, a declared record format of version 1 (part agentConfigurationRead of the image contract): the work session, the agent kind''s type, when and by which code it was rendered, the digest of its contributions and the contributions themselves, read back as they were written'>
	| aWorkSession aRendered aJson aReadBack |
	aWorkSession := self createdWorkSession.
	aRendered := self renderedOf: aWorkSession.
	self assert: aRendered workSessionName equals: aWorkSession name.
	self
		assert: aRendered agentKind
		equals: aWorkSession spec agentKind class jsonType.
	self
		assert: (aRendered records collect: [ :each | each at: 'kind' ]) asSet
		equals: #('file' 'key' 'list') asSet.
	aJson := GtLCanonicalJson
			readFile: aWorkSession directory / GtLRenderedAgentConfiguration fileName.
	self assert: (aJson at: 'formatVersion') equals: 1.
	self
		assert: (aJson keys asSet
				includesAll: #('workSession' 'agentKind' 'renderedAt' 'renderedBy' 'digest' 'contributions')).
	self
		assert: (aJson at: 'renderedBy') associations asArray
		equals: {'codeVersion' -> GtLAgentImageStartup codeVersion}.
	aReadBack := GtLRenderedAgentConfiguration fromDictionary: aJson.
	self assert: aReadBack digest equals: aRendered digest.
	self assert: aReadBack digest equals: (aJson at: 'digest').
	self assert: aReadBack asDictionary equals: aRendered asDictionary.
	self
		assert: (GtLImageContract parts
				anySatisfy: [ :each | each key = 'agentConfigurationRead' ]).
	^ aReadBack
]

{ #category : 'examples' }
GtLWorkbenchRenderedConfigurationExamples >> renderedEqualsWritten [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 what the agent image writes in the agent folder is what the workbench image rendered, for the Claude agent with a settings part of its own and for the script agent: every file of the rendered configuration has its contents in the folder, and every key and list element its value there'>
	| theFolders |
	theFolders := {nil.
			GtLScriptAgentKind new}
			collect: [ :aKind | 
				| aWorkSession aRendered |
				aWorkSession := GtLWorkbenchAgentImageConfigurationExamples new
						folderOfKind: aKind.
				aRendered := self renderedOf: aWorkSession.
				self assert: aRendered records notEmpty.
				aRendered records
					do: [ :aRecord | self assertRecord: aRecord isWrittenIn: aWorkSession ].
				aWorkSession agentFolder directory ].
	^ theFolders
]

{ #category : 'examples' }
GtLWorkbenchRenderedConfigurationExamples >> renderedFileHoldsNoSecretValues [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 agent-workbench/request-6.12 the rendered agent configuration holds no secret: the value of a variable the agent inherits from the workbench image reaches the agent at launch, through the private env file, never agent-configuration.json'>
	| aWorkbench aRequest aWorkSession aText |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench system inheritedEnvironment at: 'DOCS_TOKEN' put: 'token-value-1'.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest inheritAgentEnvironmentVariable: 'DOCS_TOKEN'.
	self assert: aRequest lastRefusal isNil.
	aWorkSession := self create: aRequest.
	aText := (aWorkSession directory / GtLRenderedAgentConfiguration fileName)
			contents.
	self assert: aText notEmpty.
	self assert: (aText includesSubstring: 'token-value-1') not.
	self
		assert: (aWorkSession resolvedAgentEnvironment at: 'DOCS_TOKEN')
		equals: 'token-value-1'.
	^ aText
]

{ #category : 'fixtures' }
GtLWorkbenchRenderedConfigurationExamples >> renderedOf: aWorkSession [
	^ GtLRenderedAgentConfiguration readFromDirectory: aWorkSession directory
]

{ #category : 'fixtures' }
GtLWorkbenchRenderedConfigurationExamples >> startImageOf: aWorkSession failingOn: thePorts [
	^ GtLWorkbenchAgentImageConfigurationExamples new
		startImageOf: aWorkSession
		failingOn: thePorts
		vmSession: 'vm-session-2'
]

{ #category : 'fixtures' }
GtLWorkbenchRenderedConfigurationExamples >> startupFailedWorkSession [
	| aWorkSession aStatus |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aStatus := GtLStartupStatus readFromDirectory: aWorkSession directory.
	aStatus
		step: 'Start MCP server (mcp)'
			state: #failed
			fatal: true
			message: 'port 8300 is taken';
		state: #failed.
	aStatus writeToDirectory: aWorkSession directory.
	aWorkSession workbench monitor probe: aWorkSession.
	self
		assert: aWorkSession status state
		equals: GtLWorkSessionState startupFailed.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchRenderedConfigurationExamples >> theRenderCheckWritesNothingAndAStartRendersOnce [
	"The check of the render step renders in memory: Check now writes nothing in the session folder, not even in its scratch folder, and agent-configuration.json stays as it was. When a start runs the step, the render its check made is the one the step writes, so the start renders once."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 the render step''s check writes nothing, and a start renders the agent configuration once'>
	| aWorkSession aPart aMarker aBefore aCheck aStart |
	aWorkSession := self createdWorkSession.
	self assert: aWorkSession stopImage isDone.
	aPart := GtLExampleCountingPart new.
	aWorkSession spec configurationParts add: aPart.
	aMarker := aWorkSession directory / 'tmp' / 'agent-configuration' / 'marker'.
	aMarker ensureCreateFile.
	aBefore := (aWorkSession directory / GtLRenderedAgentConfiguration fileName) contents.
	aCheck := ((GtLWorkbenchPlanExamples new planOf: #startImage in: aWorkSession) stepRuns
			detect: [ :each | each label = 'Render the agent configuration' ]) checkNow.
	self assert: aCheck isNeeded.
	self assert: aPart renders equals: 1.
	self assert: aMarker exists.
	self
		assert: (aWorkSession directory / GtLRenderedAgentConfiguration fileName) contents
		equals: aBefore.
	aStart := aWorkSession startImage.
	self assert: aStart isDone description: [ aStart summary ].
	self assert: aPart renders equals: 2.
	self
		assert: ((self renderedOf: aWorkSession) records
				anySatisfy: [ :each | (each at: 'contents' ifAbsent: [ nil ]) = 'render 2' ]).
	^ aStart
]

{ #category : 'examples' }
GtLWorkbenchRenderedConfigurationExamples >> theRenderIsDoneWhileTheFileHoldsWhatItWouldWrite [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 the render step''s Check now answers done while agent-configuration.json holds what this render would write, with that digest as its output, and needed once an instructions page changed; the dry run and the run of the agent image are told apart by their dryRun parameter'>
	| aWorkbench aRequest aPage aWorkSession aPlan aCheck theActions |
	aWorkbench := GtLWorkbenchInstructionsExamples new workbenchWithARulesPage.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aPage := aRequest createInstructionsPage.
	aWorkSession := GtLWorkbenchAgentImageConfigurationExamples new
			answeringRefreshes: (aWorkbench create: aRequest) workSession.
	aPlan := (GtLWorkbenchExamples new refreshActionOf: aWorkSession) plan.
	aCheck := aPlan stepRuns first checkNow.
	self assert: aCheck isSatisfied.
	self assert: (aCheck reason beginsWith: 'unchanged: ').
	self
		assert: (aCheck outputs at: 'digest')
		equals: (self renderedOf: aWorkSession) digest.
	aPage page addSnippet: (LeTextSnippet string: 'Explain each change.').
	aCheck := aPlan stepRuns first checkNow.
	self assert: aCheck isNeeded.
	self assert: (aCheck reason includesSubstring: 'this render differs').
	theActions := aPlan stepRuns allButFirst
			collect: [ :each | each planStep action ].
	self
		assert: (theActions collect: [ :each | each at: #dryRun ]) asArray
		equals: #(true false).
	self
		assert: (theActions collect: [ :each | each isDryRun ]) asArray
		equals: #(true false).
	^ aCheck
]
