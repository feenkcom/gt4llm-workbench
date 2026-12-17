"
I am the examples of the manager's MCP tools (launch, list, shutdown) and its agent folder on fake workbenches, through tool calls as the MCP server makes them.
"
Class {
	#name : 'GtLWorkbenchManagerToolsExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'fixtures' }
GtLWorkbenchManagerToolsExamples >> call: aTool with: aDictionary [
	| aCall |
	aCall := GtLFunctionToolCall new.
	aCall rawArguments: aDictionary.
	aTool performToolCall: aCall.
	self assert: aCall tool == aTool.
	^ aCall
]

{ #category : 'examples - delete' }
GtLWorkbenchManagerToolsExamples >> deletePlanShowsTheWholeIntentOfEachStep [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 the Plan view has one row per step with its whole intent; a step''s Intent view shows a long intent, such as the list of work a Delete loses, one part per line, so the list is never cut'>
	| aWorkSession aPlan aStep theLines aScripter aList theTexts |
	aWorkSession := GtLWorkbenchTransferExamples new
			stoppedWorkSessionWithGatherableChanges.
	aPlan := (aWorkSession actions detect: [ :each | each key = #delete ]) plan.
	aStep := aPlan steps detect: [ :each | each losesWork ].
	self assert: aStep intent size > 120.
	theLines := aStep intentText asString lines.
	self assert: theLines first equals: aStep markerText.
	self
		assert: (theLines reject: [ :each | each isEmpty ]) allButFirst
		equals: (aStep intent splitOn: '; ') asArray.
	self assert: (aStep intentText asString includesSubstring: 'own Epicea changes never gathered').
	self assert: (aStep gtIntentFor: GtPhlowEmptyView new) title asString equals: 'Intent'.
	aScripter := GtLWorkbenchScripterExamples new
			scripterOn: (GtInspectorTool forObject: aPlan)
			model: aWorkSession workbench.
	aList := (aScripter element query // BrColumnedList) anyOne.
	self assert: aList viewModel itemCount equals: aPlan steps size.
	theTexts := (aList query // BlTextElement) all collect: [ :each | each text asString ].
	self assert: (theTexts includes: aStep intent).
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aStep

]

{ #category : 'examples - delete' }
GtLWorkbenchManagerToolsExamples >> deleteRefusesWorkThatAppearedAfterThePlanWasShown [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 the guard of Delete reads the git work and the never gathered changes again; work the confirmed plan did not show refuses the delete, nothing is moved'>
	| aWorkSession aPlan |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aPlan := (aWorkSession actions detect: [ :each | each key = #delete ]) plan.
	self assert: aPlan losesWork not.
	(aWorkSession installation directory / 'pharo-local' / 'iceberg' / 'feenkcom'
		/ 'gtoolkit' / '.git') ensureCreateDirectory.
	aWorkSession environment processRunner shortOutputs
		at: 'stash list'
		put: 'stash@{0}: WIP on main'.
	aWorkSession submit: aPlan.
	self assert: aPlan isFailed description: [ aPlan summary ].
	self
		assert: (aPlan summary
				includesSubstring: 'it would lose work that the plan did not show: pharo-local/iceberg/feenkcom/gtoolkit has stashed changes').
	self assert: aWorkSession directory exists.
	^ aPlan
]

{ #category : 'examples - delete' }
GtLWorkbenchManagerToolsExamples >> deleteUnusedRefusesASessionWithWorkAndAnswersWhatWouldBeLost [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 agent-workbench/client-13.3 agent-workbench/rule-14 Delete and Delete unused check the git work of the session''s repositories and its Epicea changes never gathered; the manager agent cannot confirm, so the MCP tool refuses and answers what would be lost; the plan in the inspector lists the same work and asks first'>
	| aWorkSession aWorkbench aRepository aJson anOutcome aPlan |
	aWorkSession := GtLWorkbenchTransferExamples new
			stoppedWorkSessionWithGatherableChanges.
	aWorkbench := aWorkSession workbench.
	aRepository := aWorkSession installation directory / 'pharo-local' / 'iceberg'
			/ 'feenkcom' / 'gtoolkit'.
	(aRepository / '.git') ensureCreateDirectory.
	aWorkSession environment processRunner shortOutputs
		at: 'status --porcelain'
		put: ' M src/GtLExample.class.st'.
	aJson := self
			jsonOf: (self
					call: (GtLDeleteUnusedWorkSessionsTool new workbench: aWorkbench)
					with: {'since' -> (aWorkSession lastUsed + 1 hour) printString} asDictionary).
	anOutcome := (aJson at: 'summaries') first at: 'lastOutcome'.
	self assert: (anOutcome beginsWith: 'Delete refused: it would lose work').
	self
		assert: (anOutcome
				includesSubstring: 'pharo-local/iceberg/feenkcom/gtoolkit has uncommitted changes').
	self assert: (anOutcome includesSubstring: 'own Epicea changes never gathered').
	self assert: aWorkSession directory exists.
	self assert: (aWorkbench workSessions includes: aWorkSession).
	aPlan := (aWorkSession actions detect: [ :each | each key = #delete ]) plan.
	self assert: aPlan needsConfirmation.
	self
		assert: (aPlan steps detect: [ :each | each losesWork ]) label
		equals: 'Move the folder to trash'.
	self
		assert: ((aPlan steps detect: [ :each | each losesWork ]) intent
				beginsWith: 'loses work that exists nowhere else: pharo-local/iceberg/feenkcom/gtoolkit has uncommitted changes; ').
	^ aPlan
]

{ #category : 'examples - delete' }
GtLWorkbenchManagerToolsExamples >> deleteUnusedShowsASessionWithWorkAsKept [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 Delete unused sessions… never loses work: a session whose Delete would lose work is shown as kept, with what it would lose, and is not in the set Confirm deletes'>
	| aWorkSession aWorkbench anElement theTexts |
	aWorkSession := GtLWorkbenchTransferExamples new
			stoppedWorkSessionWithGatherableChanges.
	aWorkbench := aWorkSession workbench.
	aWorkbench environment clock advance: 8 days.
	self assert: (aWorkbench unusedForAWeek includes: aWorkSession).
	anElement := GtLDeleteUnusedElement new workbench: aWorkbench.
	theTexts := (anElement children select: [ :each | each isKindOf: BrLabel ])
			collect: [ :each | each text asString ].
	self
		assert: (theTexts
				anySatisfy: [ :each | 
					(each beginsWith: aWorkSession name , ': ')
						and: [ each includesSubstring: 'own Epicea changes never gathered' ] ]).
	self assert: anElement previewedPlans isEmpty.
	self
		assert: (anElement children anySatisfy: [ :each | each isKindOf: BrButton ]) not.
	self assert: aWorkSession directory exists.
	^ anElement
]

{ #category : 'examples' }
GtLWorkbenchManagerToolsExamples >> deleteUnusedSinceADate [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 agent-workbench/client-13.3 cleanup scripts: deleteUnusedWorkSessions deletes the stopped sessions nobody used since the date; a bad date is an error'>
	| aWorkSession aWorkbench aJson aCall |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	aCall := self
			call: (GtLDeleteUnusedWorkSessionsTool new workbench: aWorkbench)
			with: {'since' -> 'last tuesday'} asDictionary.
	self assert: aCall result isGtLlmErrorResult.
	aJson := self
			jsonOf: (self
					call: (GtLDeleteUnusedWorkSessionsTool new workbench: aWorkbench)
					with: {'since' -> (aWorkSession lastUsed + 1 hour) printString} asDictionary).
	self assert: (aJson at: 'summaries') size equals: 1.
	self
		assert: ((aJson at: 'summaries') first at: 'lastOutcome')
		equals: 'Delete done'.
	self assert: aWorkbench workSessions isEmpty.
	self assert: aWorkSession directory exists not.
	^ aJson
]

{ #category : 'examples' }
GtLWorkbenchManagerToolsExamples >> finishedAgentIsWaitingWithItsLastAnswer [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.2 completion signal: the Stop hook gives agentState waitingForYou and the last answer'>
	| aWorkSession aSummary |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	GtLWorkbenchExamples new
		writeHookRecord: 'stop'
		of: aWorkSession
		data: {'last_assistant_message' -> 'The test depends on the hash order.'}
				asDictionary.
	aWorkSession workbench monitor consumeRegistry.
	aSummary := (self summariesOf: aWorkSession workbench) first.
	self assert: (aSummary at: 'agentState') equals: 'waitingForYou'.
	self
		assert: (aSummary at: 'lastAnswer')
		equals: 'The test depends on the hash order.'.
	^ aSummary
]

{ #category : 'examples' }
GtLWorkbenchManagerToolsExamples >> gatherSyncAndUpdateToolsAnswerASummaryOrTheRefusal [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 Gather, Sync and Update are manager tools through the registry: each answers the summary with the outcome, or an error with the reason when the kind is refused'>
	| aWorkSession aWorkbench aGather aSync anUpdate theNames |
	aWorkSession := GtLWorkbenchTransferExamples new
			stoppedWorkSessionWithGatherableChanges.
	aWorkbench := aWorkSession workbench.
	theNames := (GtLWorkbenchTool allFor: aWorkbench)
			collect: [ :each | each name ].
	self
		assert: (#('gatherChanges' 'syncChanges' 'updateImage' 'stopImage' 'deleteWorkSession')
				allSatisfy: [ :each | theNames includes: each ]).
	aGather := self
			call: (GtLWorkSessionOperationTool gatherChanges workbench: aWorkbench)
			with: {'workSessionId' -> aWorkSession id} asDictionary.
	self
		assert: ((self jsonOf: aGather) at: 'lastOutcome')
		equals: 'Gather changes done'.
	aSync := self
			call: (GtLWorkSessionOperationTool syncChanges workbench: aWorkbench)
			with: {'workSessionId' -> aWorkSession id} asDictionary.
	self assert: aSync result isGtLlmErrorResult.
	self assert: aWorkSession queue lastOperation isRefused.
	self assert: aWorkSession queue lastOperation kindKey equals: #syncChanges.
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	anUpdate := self
			call: (GtLWorkSessionOperationTool updateImage workbench: aWorkSession workbench)
			with: {'workSessionId' -> aWorkSession id} asDictionary.
	self assert: anUpdate result isGtLlmErrorResult.
	self assert: aWorkSession status state equals: GtLWorkSessionState running.
	^ aGather
]

{ #category : 'fixtures' }
GtLWorkbenchManagerToolsExamples >> jsonOf: aCall [
	^ NeoJSONReader
		fromString: (aCall result serializeForMCPResponseOutput first at: 'text')
]

{ #category : 'examples' }
GtLWorkbenchManagerToolsExamples >> launchAnswersSummaryAtOnce [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 launch(prompt, title?) answers a summary right away'>
	| aWorkbench aSummary |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aSummary := self
			jsonOf: (self
					call: (GtLLaunchWorkSessionTool new workbench: aWorkbench)
					with: {'prompt' -> 'Find why the parser test is flaky'} asDictionary).
	self assert: aWorkbench workSessions size equals: 1.
	self assert: (aSummary at: 'title') equals: 'Find why the parser test is flaky'.
	self
		assert: (aSummary at: 'workSessionId')
		equals: aWorkbench workSessions first id.
	self assert: (aSummary at: 'lastOutcome') equals: 'Create done'.
	self assert: (aSummary at: 'mcpUrl') equals: 'http://localhost:8300/'.
	self
		assert: aWorkbench workSessions first currentRun prompt
		equals: 'Find why the parser test is flaky'.
	^ aSummary
]

{ #category : 'examples' }
GtLWorkbenchManagerToolsExamples >> launchAnswersTheIdOfABackgroundCreate [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 launch answers the workSessionId even though the create runs in the background, so the manager can wait on, list and shut down what it launched (live: the id was null)'>
	| aWorkbench aSummary aWorkSession |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench environment
		scheduler: GtLBackgroundScheduler new;
		waiter: (GtLWaiter new
				pollInterval: 10 milliSeconds;
				yourself).
	aSummary := self
			jsonOf: (self
					call: (GtLLaunchWorkSessionTool new workbench: aWorkbench)
					with: {'prompt' -> 'Find why the parser test is flaky'} asDictionary).
	aWorkSession := aWorkbench workSessions first.
	self
		assert: (aWorkbench environment waiter
				waitUntil: [ aWorkSession queue history first isEnded ]
				timeout: 10 seconds).
	self assert: (aSummary at: 'workSessionId') notNil.
	self assert: (aSummary at: 'workSessionId') equals: aWorkSession id.
	^ aSummary
]

{ #category : 'examples' }
GtLWorkbenchManagerToolsExamples >> launchArgumentErrorIsAnErrorThatNamesTheArgument [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 agent-workbench/rule-5 a launch argument the request cannot take (an installation folder that does not exist, an unknown checkpoint) is an MCP error with the reason, not a stack dump, and creates nothing; a bad folder is a request problem, so the launch is refused'>
	| aWorkbench theCalls theMessages |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	theCalls := {{'existingInstallation' -> '/nonexistent/dir'}.
			{'sendChangesAtStart' -> 'no such checkpoint'}}
			collect: [ :theEdits | 
				self
					call: (GtLLaunchWorkSessionTool new workbench: aWorkbench)
					with: ({'prompt' -> 'x'} , theEdits) asDictionary ].
	self
		assert: (theCalls
				allSatisfy: [ :aCall | aCall result targetObject isKindOf: GtLWorkbenchToolProblem ]).
	theMessages := theCalls
			collect: [ :aCall | aCall result targetObject errorMessage ].
	self
		assert: (theMessages first includesSubstring: 'no folder /nonexistent/dir').
	self
		assert: (theMessages second
				beginsWith: 'launch argument sendChangesAtStart ''no such checkpoint'': ').
	self assert: aWorkbench workSessions isEmpty.
	^ theMessages
]

{ #category : 'examples' }
GtLWorkbenchManagerToolsExamples >> launchChangesTheSettingsOfTheProfile [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 launch with settings changes as in the request API: headless, an explicit MCP port, no agent'>
	| aWorkbench aWorkSession |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	self
		call: (GtLLaunchWorkSessionTool new workbench: aWorkbench)
		with: {'prompt' -> 'Run the parser tests'.
				'withGtWindow' -> false.
				'mcpPort' -> 8333.
				'noAgent' -> true} asDictionary.
	aWorkSession := aWorkbench workSessions first.
	self assert: aWorkSession spec vmMode equals: #headless.
	self assert: aWorkSession mcpService port equals: 8333.
	self assert: aWorkSession spec agentKind isNil.
	self assert: aWorkSession conversations isEmpty.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchManagerToolsExamples >> launchChoosesTheWindowAndSaysHowAcpPromptsWait [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.8 the launch tool takes the window choice (gtWindow, windowLater or headless; withGtWindow stays as its older form) and refuses an unknown one with the choices; its description says that the prompts of an ACP session without a window wait for a person in the workbench, unless the permission mode never asks'>
	| aWorkbench aCall aWorkSession |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aCall := self
			call: (GtLLaunchWorkSessionTool new workbench: aWorkbench)
			with: {'prompt' -> 'Run the parser tests'.
					'window' -> 'sometimes'} asDictionary.
	self assert: aCall result isGtLlmErrorResult.
	self
		assert: (aCall result targetObject errorMessage
				includesSubstring: 'launch argument window ''sometimes'': no window is offered as ''sometimes'': choose one of gtWindow, windowLater, headless').
	self
		call: (GtLLaunchWorkSessionTool new workbench: aWorkbench)
		with: {'prompt' -> 'Run the parser tests'.
				'withGtWindow' -> false.
				'window' -> 'windowLater'.
				'noAgent' -> true} asDictionary.
	aWorkSession := aWorkbench workSessions first.
	self assert: aWorkSession spec vmMode equals: #interactive.
	self assert: aWorkSession spec initialWorlds equals: #none.
	self
		assert: (GtLLaunchWorkSessionTool new description
				includesSubstring: 'they wait until a person answers them in the workbench (Answer permission)').
	self
		assert: (GtLLaunchWorkSessionTool new windowDescription comment
				includesSubstring: 'unless the agent never asks').
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchManagerToolsExamples >> launchRefusedIsAnError [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 agent-workbench/rule-4 a refused launch (capacity) is an MCP error with the reason, never the summary of a work session that does not exist'>
	| aWorkbench aCall |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench settings maxRunningImages: 0.
	aCall := self
			call: (GtLLaunchWorkSessionTool new workbench: aWorkbench)
			with: {'prompt' -> 'Find why the parser test is flaky'} asDictionary.
	self assert: aCall result isGtLlmErrorResult.
	self
		assert: (aCall result targetObject errorMessage includesSubstring: 'Create refused').
	self assert: aWorkbench workSessions isEmpty.
	^ aCall
]

{ #category : 'examples' }
GtLWorkbenchManagerToolsExamples >> launchWithSetupFeedsTheFirstPrompt [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-12.3 setup-then-prompt from launchWorkSession: the setup runs in the ready image, its answer goes into the first prompt only'>
	| aWorkbench aWorkSession |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench environment processRunner
		answer: 'TICKET-42'
		toEvaluationsIncluding: 'Ticket current'.
	self
		call: (GtLLaunchWorkSessionTool new workbench: aWorkbench)
		with: {'prompt' -> 'Fix {setup} and report'.
				'setup' -> 'Ticket current name'} asDictionary.
	aWorkSession := aWorkbench workSessions first.
	self assert: aWorkSession setupResult equals: 'TICKET-42'.
	self assert: aWorkSession currentRun prompt equals: 'Fix TICKET-42 and report'.
	aWorkSession stopAgent.
	aWorkSession continueConversationWith: 'And {setup} again?'.
	self assert: aWorkSession currentRun prompt equals: 'And {setup} again?'.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchManagerToolsExamples >> launchWithUnknownProfileCreatesNothing [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 launch with an unknown profile answers an error and creates nothing'>
	| aWorkbench aCall |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aCall := self
			call: (GtLLaunchWorkSessionTool new workbench: aWorkbench)
			with: {'prompt' -> 'x'.
					'profileName' -> 'No such profile'} asDictionary.
	self assert: (aCall result targetObject isKindOf: GtLMissingDomainObject).
	self assert: aWorkbench workSessions isEmpty.
	^ aCall
]

{ #category : 'examples' }
GtLWorkbenchManagerToolsExamples >> launchWithoutAProfileNameUsesTheQuickStartProfile [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 launchWorkSession without a profileName uses the quick-start profile, as its profileName argument says, also when the default profile of the New session form is another one'>
	| aWorkbench aWorkSession |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench
		addProfile: (GtLWorkbenchProfile
				name: 'Local build + Claude in Terminal'
				description: 'For examples'
				template: (GtLWorkbenchProfile
						claudeInTerminalTemplateFrom: GtLLocalBuildImageSource new)).
	self
		assert: aWorkbench defaultProfile name
		equals: 'Local build + Claude in Terminal'.
	self
		call: (GtLLaunchWorkSessionTool new workbench: aWorkbench)
		with: {'prompt' -> 'Run the parser tests'} asDictionary.
	aWorkSession := aWorkbench workSessions first.
	self
		assert: aWorkSession spec profileName
		equals: aWorkbench quickStartProfile name.
	self
		assert: (GtLLaunchWorkSessionTool new profileNameDescription comment
				includesSubstring: 'by default the quick-start profile').
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchManagerToolsExamples >> listAnswersSummaries [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 list answers all summaries: agent session id, status, title, workspace, ports, agent running'>
	| aWorkbench theSummaries |
	aWorkbench := GtLWorkbenchScripterExamples new workbenchWithTwoSessions.
	theSummaries := self summariesOf: aWorkbench.
	self
		assert: (theSummaries collect: [ :each | each at: 'title' ]) asArray
		equals: #('Fix the debugger' 'Review the parser').
	self
		assert: (theSummaries first at: 'agentSessionId')
		equals: aWorkbench workSessions first currentConversation conversationId.
	self
		assert: (theSummaries first at: 'status')
		equals: 'Running · agent working'.
	self assert: (theSummaries first at: 'agentRunning').
	self
		assert: (theSummaries first at: 'ports') asArray
		equals: #('mcp:8300' 'control:9300').
	self
		assert: (theSummaries first at: 'workspace')
		equals: aWorkbench workSessions first directory fullName.
	^ theSummaries
]

{ #category : 'examples' }
GtLWorkbenchManagerToolsExamples >> managerAgentFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-2.5 the manager has its own agent folder, configured like the others, with the manager MCP server'>
	| aWorkbench aDirectory aFolder aMcpJson |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aDirectory := (aWorkbench layout root fileSystem / 'home' / 'gt'
			/ 'Claude-manager') ensureCreateDirectory.
	aDirectory / '.mcp.json'
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: '{"mcpServers":{"other":{"type":"http","url":"http://localhost:9999/"}}}' ].
	aWorkbench layout managerAgentFolder: aDirectory.
	aFolder := aWorkbench managerAgent prepareFolderForMcpPort: 8320.
	self
		assert: ((aDirectory / '.claude' / 'rules' / 'workbench.md') contents includesSubstring: 'listWorkSessions').
	aMcpJson := NeoJSONReader fromString: (aDirectory / '.mcp.json') contents.
	self
		assert: (((aMcpJson at: 'mcpServers') at: 'workbench') at: 'url')
		equals: 'http://localhost:8320/'.
	self assert: ((aMcpJson at: 'mcpServers') includesKey: 'other').
	self assert: aFolder manifestFile exists.
	^ aFolder
]

{ #category : 'examples' }
GtLWorkbenchManagerToolsExamples >> managerServiceServesEveryTool [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 the manager MCP server is the workbench''s own GtLMcpServer with the full tool set, including Gather, Sync, Update, Stop image and Delete one; the manager agent folder''s instructions name every tool'>
	| aWorkbench aService theNames aDirectory |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aDirectory := aWorkbench layout root fileSystem / 'home' / 'gt'
			/ 'Claude-manager'.
	aWorkbench layout managerAgentFolder: aDirectory.
	aService := aWorkbench managerService.
	self assert: aWorkbench managerService == aService.
	theNames := (aService server tools collect: [ :each | each name ]) asArray.
	self
		assert: theNames
		equals: #('listProfiles' 'launchWorkSession' 'listWorkSessions' 'waitUntilWorkSession' 'sendPrompt' 'stopAgent' 'startWorkSession' 'shutdownWorkSessions' 'deleteUnusedWorkSessions' 'gatherChanges' 'syncChanges' 'updateImage' 'stopImage' 'deleteWorkSession').
	aWorkbench managerAgent prepareFolderForMcpPort: 8425.
	self
		assert: (theNames
				allSatisfy: [ :each | 
					(aDirectory / '.claude' / 'rules' / 'workbench.md') contents
						includesSubstring: '`' , each , '`' ]).
	self assert: aService isRunning not.
	^ aService
]

{ #category : 'examples' }
GtLWorkbenchManagerToolsExamples >> mcpShutdownOfAllLeavesASessionWhosePlanLosesWorkRunning [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-22 agent-workbench/client-13.1 shutdownWorkSessions without an id never runs a plan that loses work: that session keeps running and its summary says why'>
	| aWorkSession aJson anOutcome |
	aWorkSession := self runningWorkSessionWhoseUnsavedWorkCannotBeRead.
	aJson := self
			jsonOf: (self
					call: (GtLShutdownWorkSessionsTool new workbench: aWorkSession workbench)
					with: {'blocking' -> true} asDictionary).
	anOutcome := (aJson at: 'summaries') first at: 'lastOutcome'.
	self
		assert: (anOutcome
				beginsWith: 'Shut down refused: Shut down needs a confirmation in the workbench').
	self assert: (anOutcome includesSubstring: 'its unsaved work is lost').
	self
		assert: (aWorkSession environment processRunner processesOfKind: #image) size
		equals: 1.
	^ aJson
]

{ #category : 'examples' }
GtLWorkbenchManagerToolsExamples >> mcpShutdownRefusesAPlanThatLosesWorkAndNamesIt [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-22 agent-workbench/client-13.1 the manager agent cannot confirm, so shutdownWorkSessions refuses a plan that loses work; the error names the lossy step and what it loses, and the image keeps running'>
	| aWorkSession aCall aMessage |
	aWorkSession := self runningWorkSessionWhoseUnsavedWorkCannotBeRead.
	aCall := self
			call: (GtLShutdownWorkSessionsTool new workbench: aWorkSession workbench)
			with: {'workSessionId' -> aWorkSession id} asDictionary.
	self assert: aCall result isGtLlmErrorResult.
	aMessage := aCall result targetObject errorMessage.
	self
		assert: (aMessage
				beginsWith: 'Shut down refused: Shut down needs a confirmation in the workbench: Quit image').
	self assert: (aMessage includesSubstring: 'its unsaved work is lost').
	self assert: aWorkSession status state equals: GtLWorkSessionState running.
	self
		assert: (aWorkSession environment processRunner processesOfKind: #image) size
		equals: 1.
	^ aCall
]

{ #category : 'examples' }
GtLWorkbenchManagerToolsExamples >> orchestratorLaunchesWorkersWithinCapacity [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-12.2 orchestrator: N workers within the capacity, ready ones exported as agent-<port>.json with worker_<port> server names'>
	| aWorkbench aProfile anOrchestrator theFiles aJson |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench settings maxRunningImages: 2.
	aProfile := GtLWorkbenchProfile
			name: 'Fake worker'
			description: 'For examples'
			template: (GtLWorkbenchProfile
					workerTemplateFrom: GtLWorkbenchExamples new fakeInstallationSource).
	anOrchestrator := GtLWorkerOrchestrator
			workbench: aWorkbench
			profile: aProfile
			count: 3.
	anOrchestrator launch.
	self assert: anOrchestrator waitUntilReady.
	self assert: anOrchestrator readyWorkers size equals: 2.
	self assert: anOrchestrator operations last isRefused.
	anOrchestrator
		export: (GtLWorkerJsonExport directory: aWorkbench layout root / 'orchestrator').
	theFiles := anOrchestrator writeExport.
	self
		assert: (theFiles collect: [ :each | each basename ]) asArray
		equals: #('agent-8300.json' 'agent-8301.json').
	aJson := NeoJSONReader fromString: theFiles first contents.
	self
		assert: ((aJson at: 'services') first at: 'serverName')
		equals: 'worker_8300'.
	self
		assert: (aWorkbench environment processRunner processesOfKind: #agent) isEmpty.
	^ anOrchestrator
]

{ #category : 'examples' }
GtLWorkbenchManagerToolsExamples >> profilesNameWhatLaunchTakes [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 the controlling agent learns the profile names launchWorkSession expects, and which one it uses without a name'>
	| aWorkbench theProfiles |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	theProfiles := (self
			jsonOf: (self call: (GtLListProfilesTool new workbench: aWorkbench) with: Dictionary new))
			at: 'profiles'.
	self
		assert: (theProfiles collect: [ :each | each at: 'name' ]) asArray
		equals: (aWorkbench profiles collect: [ :each | each name ]) asArray.
	self
		assert: ((theProfiles detect: [ :each | each at: 'isQuickStart' ]) at: 'name')
		equals: aWorkbench quickStartProfile name.
	self
		assert: ((theProfiles detect: [ :each | (each at: 'name') = 'Worker image (no agent)' ])
				at: 'agent')
		equals: 'none'.
	^ theProfiles
]

{ #category : 'fixtures' }
GtLWorkbenchManagerToolsExamples >> runningWorkSessionWhoseUnsavedWorkCannotBeRead [
	"Its Stop quits without saving, and the Epicea stores that would keep the unsaved work are not readable: the plan loses work."

	| aWorkSession aStores |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkSession spec saveOnStop: false.
	(GtLEpiceaBaseline
		vmSessionId: 'vm-3'
		head: 'Pharo-vm3:''1'''
		at: aWorkSession now) writeIn: aWorkSession directory.
	aStores := aWorkSession installation directory / 'pharo-local'
			/ 'ombu-sessions'.
	aStores parent ensureCreateDirectory.
	aStores ensureDeleteAll.
	aStores
		writeStreamDo: [ :aStream | aStream nextPutAll: 'a file where the Epicea stores should be' ].
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchManagerToolsExamples >> sendPromptContinuesOrStartsAConversation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 sendPrompt continues the current conversation (a new run) or starts a new one; while the agent runs it is refused with the reason'>
	| aWorkSession aConversation aSummary aCall |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aConversation := aWorkSession currentConversation.
	aCall := self
			call: (GtLSendPromptTool new workbench: aWorkSession workbench)
			with: {'workSessionId' -> aWorkSession id.
					'prompt' -> 'Now add a test'} asDictionary.
	self assert: aCall result isGtLlmErrorResult.
	self
		assert: aCall result targetObject errorMessage
		equals: 'Continue the conversation refused: an agent run is alive'.
	aWorkSession stopAgent.
	aSummary := self
			jsonOf: (self
					call: (GtLSendPromptTool new workbench: aWorkSession workbench)
					with: {'workSessionId' -> aWorkSession id.
							'prompt' -> 'Now add a test'} asDictionary).
	self
		assert: (aSummary at: 'lastOutcome')
		equals: 'Continue the conversation done'.
	self assert: aWorkSession currentConversation == aConversation.
	self assert: aConversation runs size equals: 2.
	self assert: aWorkSession currentRun prompt equals: 'Now add a test'.
	aWorkSession stopAgent.
	self
		call: (GtLSendPromptTool new workbench: aWorkSession workbench)
		with: {'workSessionId' -> aWorkSession id.
				'prompt' -> 'Review the parser'.
				'newConversation' -> true} asDictionary.
	self assert: aWorkSession conversations size equals: 2.
	self assert: aWorkSession currentRun prompt equals: 'Review the parser'.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchManagerToolsExamples >> sendPromptRefusesAnEmptyPrompt [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 sendPrompt refuses an empty prompt with the reason, and nothing is launched: it would only continue the conversation, and lastAnswer would still answer the previous turn'>
	| aWorkSession aCall |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkSession stopAgent.
	aCall := self
			call: (GtLSendPromptTool new workbench: aWorkSession workbench)
			with: {'workSessionId' -> aWorkSession id.
					'prompt' -> '  '} asDictionary.
	self assert: aCall result isGtLlmErrorResult.
	self
		assert: aCall result targetObject errorMessage
		equals: 'sendPrompt refused: the prompt is empty; give the message to the agent'.
	self assert: aWorkSession currentConversation runs size equals: 1.
	^ aCall
]

{ #category : 'examples' }
GtLWorkbenchManagerToolsExamples >> sendPromptToAStoppedSessionIsAnError [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 agent-workbench/rule-4 a prompt the gate refuses (the image is stopped) is an MCP error with the reason'>
	| aWorkSession aCall |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aCall := self
			call: (GtLSendPromptTool new workbench: aWorkSession workbench)
			with: {'workSessionId' -> aWorkSession id.
					'prompt' -> 'Now add a test'} asDictionary.
	self assert: aCall result isGtLlmErrorResult.
	self
		assert: (aCall result targetObject errorMessage
				beginsWith: 'Continue the conversation refused')
		description: [ aCall result targetObject errorMessage ].
	^ aCall
]

{ #category : 'examples - manager' }
GtLWorkbenchManagerToolsExamples >> servingOnAnotherPortPointsTheManagerAgentAtIt [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-2.5 the workbench owns mcpServers.workbench in the manager agent''s .mcp.json and rewrites it at every Serve, so Serve on another port points the manager agent at the new port; the user''s other servers stay'>
	| aWorkbench aDirectory aMcpFile aJson |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aDirectory := (aWorkbench layout root fileSystem / 'home' / 'gt'
			/ 'Claude-manager') ensureCreateDirectory.
	aWorkbench layout managerAgentFolder: aDirectory.
	aWorkbench managerAgent prepareFolderForMcpPort: 8320.
	aMcpFile := aDirectory / '.mcp.json'.
	aJson := NeoJSONReader fromString: aMcpFile contents.
	(aJson at: 'mcpServers')
		at: 'other'
		put: (Dictionary new
				at: 'type' put: 'http';
				at: 'url' put: 'http://localhost:9999/';
				yourself).
	aMcpFile ensureDelete.
	aMcpFile writeStreamDo: [ :aStream | aStream nextPutAll: (NeoJSONWriter toString: aJson) ].
	aWorkbench managerAgent prepareFolderForMcpPort: 8321.
	aJson := NeoJSONReader fromString: aMcpFile contents.
	self
		assert: (((aJson at: 'mcpServers') at: 'workbench') at: 'url')
		equals: 'http://localhost:8321/'.
	self
		assert: (((aJson at: 'mcpServers') at: 'other') at: 'url')
		equals: 'http://localhost:9999/'.
	^ aJson
]

{ #category : 'examples - manager' }
GtLWorkbenchManagerToolsExamples >> servingTwiceKeepsTheUsersEditsAndTheUsersOwnClaudeMd [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-2.5 the manager agent folder gets the workbench instructions as .claude/rules/workbench.md; the user''s own CLAUDE.md is kept and reported, and a second Serve keeps the user''s edits of the instructions file'>
	| aWorkbench aDirectory aFolder aRules aMcpJson |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aDirectory := (aWorkbench layout root fileSystem / 'home' / 'gt'
			/ 'Claude-manager') ensureCreateDirectory.
	aDirectory / 'CLAUDE.md'
		writeStreamDo: [ :aStream | aStream nextPutAll: '# My manager notes' ].
	aWorkbench layout managerAgentFolder: aDirectory.
	aFolder := aWorkbench managerAgent prepareFolderForMcpPort: 8320.
	aRules := aDirectory / '.claude' / 'rules' / 'workbench.md'.
	self assert: (aRules contents includesSubstring: 'listWorkSessions').
	self assert: (aDirectory / 'CLAUDE.md') contents equals: '# My manager notes'.
	self
		assert: (aWorkbench managerAgent instructionsNoteOf: aFolder)
		equals: 'kept your CLAUDE.md; workbench instructions in .claude/rules/workbench.md'.
	aRules
		writeStreamDo: [ :aStream | 
			aStream
				setToEnd;
				nextPutAll: String lf , 'Always ask before Delete.' ].
	aFolder := aWorkbench managerAgent prepareFolderForMcpPort: 8320.
	self assert: (aRules contents includesSubstring: 'Always ask before Delete.').
	self
		assert: ((aWorkbench managerAgent instructionsNoteOf: aFolder)
				includesSubstring: 'kept your .claude/rules/workbench.md').
	aMcpJson := NeoJSONReader fromString: (aDirectory / '.mcp.json') contents.
	self
		assert: (((aMcpJson at: 'mcpServers') at: 'workbench') at: 'url')
		equals: 'http://localhost:8320/'.
	^ aFolder
]

{ #category : 'examples' }
GtLWorkbenchManagerToolsExamples >> shutdownAllBlocking [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 agent-workbench/client-10.6 shutdown without an id, blocking, answers when every image and agent stopped'>
	| aWorkbench aJson |
	aWorkbench := GtLWorkbenchScripterExamples new workbenchWithTwoSessions.
	aJson := self
			jsonOf: (self
					call: (GtLShutdownWorkSessionsTool new workbench: aWorkbench)
					with: {'blocking' -> true} asDictionary).
	self
		assert: ((aJson at: 'summaries') collect: [ :each | each at: 'state' ]) asArray
		equals: #('stopped' 'stopped').
	self
		assert: ((aJson at: 'summaries') collect: [ :each | each at: 'lastOutcome' ]) asArray
		equals: #('Shut down done' 'Shut down done').
	self
		assert: (aWorkbench environment processRunner processesOfKind: #image) isEmpty.
	self
		assert: (aWorkbench environment processRunner processesOfKind: #agent) isEmpty.
	^ aJson
]

{ #category : 'examples' }
GtLWorkbenchManagerToolsExamples >> shutdownOneKeepsItsFolders [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 shutdown(sessionId) stops one session and keeps its folders'>
	| aWorkbench theWorkSessions aRunner |
	aWorkbench := GtLWorkbenchScripterExamples new workbenchWithTwoSessions.
	theWorkSessions := aWorkbench workSessions.
	aRunner := aWorkbench environment processRunner.
	self
		call: (GtLShutdownWorkSessionsTool new workbench: aWorkbench)
		with: {'workSessionId' -> theWorkSessions first id} asDictionary.
	self
		assert: theWorkSessions first status state
		equals: GtLWorkSessionState stopped.
	self assert: theWorkSessions first status agentState equals: #ended.
	self
		assert: theWorkSessions second status state
		equals: GtLWorkSessionState running.
	self assert: theWorkSessions first directory exists.
	self assert: theWorkSessions first agentFolder directory exists.
	self assert: (aRunner processesOfKind: #agent) size equals: 1.
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchManagerToolsExamples >> shutdownRefusedWhileBusyIsAnError [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 agent-workbench/rule-4 shutdown of a busy work session answers an MCP error with the reason (busy with Stop agent)'>
	| aWorkbench aWorkSession aCall |
	aWorkbench := GtLWorkbenchScripterExamples new workbenchWithTwoSessions.
	aWorkSession := aWorkbench workSessions first.
	aWorkbench environment scheduler: GtLSteppedScheduler new.
	aWorkSession stopAgent.
	aCall := self
			call: (GtLShutdownWorkSessionsTool new workbench: aWorkbench)
			with: {'workSessionId' -> aWorkSession id} asDictionary.
	self assert: aCall result isGtLlmErrorResult.
	self
		assert: aCall result targetObject errorMessage
		equals: 'Shut down refused: busy with Stop agent'.
	self assert: aCall result targetObject workSessionId equals: aWorkSession id.
	^ aCall
]

{ #category : 'examples' }
GtLWorkbenchManagerToolsExamples >> shutdownWithoutIdStopsAllRunning [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 shutdown stops all running sessions'>
	| aWorkbench aJson |
	aWorkbench := GtLWorkbenchScripterExamples new workbenchWithTwoSessions.
	aJson := self
			jsonOf: (self
					call: (GtLShutdownWorkSessionsTool new workbench: aWorkbench)
					with: Dictionary new).
	self assert: (aJson at: 'summaries') size equals: 2.
	self
		assert: (aWorkbench workSessions
				allSatisfy: [ :each | each status state = GtLWorkSessionState stopped ]).
	self
		assert: (aWorkbench environment processRunner processesOfKind: #image) isEmpty.
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchManagerToolsExamples >> stopAgentThenStartTheImageAgain [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 stopAgent stops only the agent; startWorkSession starts a stopped image, and is refused (an error) on a running one'>
	| aWorkSession aWorkbench aCall |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := aWorkSession workbench.
	self
		call: (GtLWorkSessionOperationTool stopAgent workbench: aWorkbench)
		with: {'workSessionId' -> aWorkSession id} asDictionary.
	self assert: aWorkSession status agentState equals: #ended.
	self assert: aWorkSession status state equals: GtLWorkSessionState running.
	aCall := self
			call: (GtLWorkSessionOperationTool startWorkSession workbench: aWorkbench)
			with: {'workSessionId' -> aWorkSession id} asDictionary.
	self assert: aCall result isGtLlmErrorResult.
	self
		call: (GtLShutdownWorkSessionsTool new workbench: aWorkbench)
		with: {'workSessionId' -> aWorkSession id.
				'blocking' -> true} asDictionary.
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	self
		assert: ((self
				jsonOf: (self
						call: (GtLWorkSessionOperationTool startWorkSession workbench: aWorkbench)
						with: {'workSessionId' -> aWorkSession id} asDictionary))
				at: 'lastOutcome')
		equals: 'Start image done'.
	self assert: aWorkSession status state equals: GtLWorkSessionState running.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchManagerToolsExamples >> stopImageAndDeleteToolsAnswerASummaryOrTheRefusal [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 Stop image only and Delete one session are manager tools through the registry: Delete is refused while the image runs; Stop image stops only the image; then Delete removes the session, each with its summary'>
	| aWorkSession aWorkbench aDelete aStop aDirectory |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := aWorkSession workbench.
	aDirectory := aWorkSession directory.
	aDelete := self
			call: (GtLDeleteWorkSessionTool deleteOne workbench: aWorkbench)
			with: {'workSessionId' -> aWorkSession id} asDictionary.
	self assert: aDelete result isGtLlmErrorResult.
	self assert: aDirectory exists.
	self assert: aWorkSession stopAgent isDone.
	aStop := self
			call: (GtLWorkSessionOperationTool stopImage workbench: aWorkbench)
			with: {'workSessionId' -> aWorkSession id} asDictionary.
	self assert: ((self jsonOf: aStop) at: 'lastOutcome') equals: 'Stop image done'.
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	aDelete := self
			call: (GtLDeleteWorkSessionTool deleteOne workbench: aWorkbench)
			with: {'workSessionId' -> aWorkSession id} asDictionary.
	self assert: ((self jsonOf: aDelete) at: 'lastOutcome') equals: 'Delete done'.
	self assert: aDirectory exists not.
	^ aDelete
]

{ #category : 'fixtures' }
GtLWorkbenchManagerToolsExamples >> summariesOf: aWorkbench [
	^ (self
		jsonOf: (self
				call: (GtLListWorkSessionsTool new workbench: aWorkbench)
				with: Dictionary new)) at: 'summaries'
]

{ #category : 'examples' }
GtLWorkbenchManagerToolsExamples >> toolsAddedToAManagerServer [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 the tools are served by the manager image''s MCP server (not started here); adding them again adds no duplicates'>
	| aServer aWorkbench |
	aServer := GtLMcpServer new.
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench addManagerToolsTo: aServer.
	aWorkbench addManagerToolsTo: aServer.
	self
		assert: ((aServer tools collect: [ :each | each name ])
				select: [ :each | #('launchWorkSession' 'listWorkSessions' 'shutdownWorkSessions') includes: each ])
				asArray
		equals: #('launchWorkSession' 'listWorkSessions' 'shutdownWorkSessions').
	^ aServer
]

{ #category : 'examples' }
GtLWorkbenchManagerToolsExamples >> unknownWorkSessionIsAnError [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 a tool called with an unknown workSessionId answers an error'>
	| aCall |
	aCall := self
			call: (GtLWorkSessionOperationTool stopAgent workbench: GtLWorkbenchExamples new memoryWorkbench)
			with: {'workSessionId' -> 'no-such-id'} asDictionary.
	self assert: aCall result isGtLlmErrorResult.
	^ aCall
]

{ #category : 'examples' }
GtLWorkbenchManagerToolsExamples >> waitUntilEndsAtOnceWhenTheCreateFails [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.2 agent-workbench/rule-9 waitUntilWorkSession ends as soon as its target cannot be reached (here the Create it follows failed) and says why; it never waits out its timeout'>
	| aWorkbench aSummary aWorkSession aCall aMessage |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench environment
		scheduler: GtLBackgroundScheduler new;
		waiter: (GtLWaiter new
				pollInterval: 10 milliSeconds;
				yourself).
	aWorkbench environment processRunner imageBehavior: #exitsAtOnce.
	aSummary := self
			jsonOf: (self
					call: (GtLLaunchWorkSessionTool new workbench: aWorkbench)
					with: {'prompt' -> 'Find why the parser test is flaky'} asDictionary).
	aWorkSession := aWorkbench workSessions first.
	aCall := self
			call: (GtLWaitUntilWorkSessionTool new workbench: aWorkbench)
			with: {'workSessionId' -> (aSummary at: 'workSessionId').
					'state' -> 'running'.
					'timeoutSeconds' -> 60} asDictionary.
	self assert: aCall result isGtLlmErrorResult.
	aMessage := aCall result targetObject errorMessage.
	self
		assert: (aMessage beginsWith: 'the work session cannot reach running: ')
		description: [ aMessage ].
	self
		assert: (aMessage includesSubstring: 'Create failed at')
		description: [ aMessage ].
	self assert: (aMessage includesSubstring: 'timed out') not.
	self assert: aWorkSession queue history first isFailed.
	^ aMessage
]

{ #category : 'examples' }
GtLWorkbenchManagerToolsExamples >> waitUntilRefusesAnUnknownStateAndListsTheKeysInItsSchema [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.2 the state keys are enums in the schema; an unknown key (Running) is an error at once, not a wait'>
	| aWorkSession aTool aSchema aCall |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aTool := GtLWaitUntilWorkSessionTool new workbench: aWorkSession workbench.
	aSchema := aTool parametersJsonSchemaDictionary at: 'properties'.
	self
		assert: ((aSchema at: 'state') at: 'enum')
		equals: GtLWaitUntilWorkSessionTool stateKeys.
	self
		assert: (((aSchema at: 'agentState') at: 'enum') includes: 'waitingForYou').
	aCall := self
			call: aTool
			with: {'workSessionId' -> aWorkSession id.
					'state' -> 'Running'.
					'timeoutSeconds' -> 3} asDictionary.
	self assert: aCall result isGtLlmErrorResult.
	self
		assert: (aCall result targetObject errorMessage beginsWith: 'unknown state ''Running''').
	self assert: aWorkSession workbench environment waiter polls equals: 0.
	^ aSchema
]

{ #category : 'examples' }
GtLWorkbenchManagerToolsExamples >> waitUntilTheAgentWaitsForYou [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 agent-workbench/client-13.2 waitUntilWorkSession agentState waitingForYou answers the summary with the last answer'>
	| aWorkSession aSummary |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	GtLWorkbenchExamples new
		writeHookRecord: 'stop'
		of: aWorkSession
		data: {'last_assistant_message' -> 'The test depends on the hash order.'}
				asDictionary.
	aWorkSession workbench monitor consumeRegistry.
	aSummary := self
			jsonOf: (self
					call: (GtLWaitUntilWorkSessionTool new workbench: aWorkSession workbench)
					with: {'workSessionId' -> aWorkSession id.
							'state' -> 'running'.
							'agentState' -> 'waitingForYou'} asDictionary).
	self assert: (aSummary at: 'state') equals: 'running'.
	self
		assert: (aSummary at: 'lastAnswer')
		equals: 'The test depends on the hash order.'.
	^ aSummary
]

{ #category : 'examples' }
GtLWorkbenchManagerToolsExamples >> waitUntilTimesOutWithAnError [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 agent-workbench/rule-17 a wait that is not reached within its timeout is an MCP error with the state the session is in and its last outcome'>
	| aWorkSession aCall |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aCall := self
			call: (GtLWaitUntilWorkSessionTool new workbench: aWorkSession workbench)
			with: {'workSessionId' -> aWorkSession id.
					'agentState' -> 'waitingForYou'.
					'timeoutSeconds' -> 3} asDictionary.
	self assert: aCall result isGtLlmErrorResult.
	self
		assert: aCall result targetObject errorMessage
		equals: 'timed out after 3 s; the work session is Running · agent working; last outcome: Create done'.
	self assert: aWorkSession workbench environment waiter polls equals: 5.
	^ aCall
]
