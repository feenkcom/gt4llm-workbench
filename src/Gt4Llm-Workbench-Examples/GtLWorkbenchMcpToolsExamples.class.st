"
I test the workbench MCP tools, called as their MCP server calls them, and the workbench agent's folder.

They run on memory workbenches with fake processes ({{gtMethod:GtLWorkbenchExamples>>#memoryWorkbench}}), and cover:

- launch: the summary comes at once, with the workSessionId, also while the create runs in the background, and arguments change the profile's settings ({{gtMethod:GtLWorkbenchMcpToolsExamples>>#launchAnswersSummaryAtOnce}})
- a refused launch, a bad argument or an unknown profile is an error and creates nothing
- what the agent reads: the profiles launchWorkSession takes, the summaries of the work sessions, and the completion signal, agentState waitingForYou with the last answer ({{gtMethod:GtLWorkbenchMcpToolsExamples>>#profilesNameWhatLaunchTakes}})
- the descriptions name every key of a summary and every argument of a launch ({{gtMethod:GtLWorkbenchMcpToolsExamples>>#toolDescriptionsNameWhatTheyTakeAndAnswer}})
- waiting: a state reached, a timeout, and an error at once when the target can no longer be reached ({{gtMethod:GtLWorkbenchMcpToolsExamples>>#waitUntilEndsAtOnceWhenTheCreateFails}})
- prompts: sendPrompt continues or starts a conversation and refuses an empty prompt ({{gtMethod:GtLWorkbenchMcpToolsExamples>>#sendPromptContinuesOrStartsAConversation}})
- operations of one work session: stopAgent, startImage, stopImage, updateImage and deleteWorkSession answer a summary or the refusal
- shutting down and deleting, one session or all, blocking or not: a plan that would lose work is refused and names the work it would lose, as the Delete plan and the workbench's Delete unused element do ({{gtMethod:GtLWorkbenchMcpToolsExamples>>#mcpShutdownRefusesAPlanThatLosesWorkAndNamesIt}})
- a Stop all that runs in the background is journaled as asked by the tool ({{gtMethod:GtLWorkbenchMcpToolsExamples>>#shutdownAllWithoutBlockingRecordsTheToolAsWhoAsked}})
- the worker orchestrator, which launches workers within the running limit ({{gtMethod:GtLWorkbenchMcpToolsExamples>>#orchestratorLaunchesWorkersWithinTheRunningLimit}})
- the tools server: it serves every tool, on the loopback interface only ({{gtMethod:GtLWorkbenchMcpToolsExamples>>#workbenchMcpToolsServiceServesEveryTool}})
- the workbench agent's folder: Serve writes the instructions and the server's URL, and keeps the user's CLAUDE.md, edits and other servers

{{gtExample:GtLWorkbenchMcpToolsExamples>>#workbenchMcpToolsServiceServesEveryTool|codeExpanded=false|previewExpanded=true|previewHeight=250}}

{{gtExample:GtLWorkbenchMcpToolsExamples>>#orchestratorLaunchesWorkersWithinTheRunningLimit|codeExpanded=false|previewExpanded=true|previewHeight=180}}
"
Class {
	#name : 'GtLWorkbenchMcpToolsExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-McpTools',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'McpTools'
}

{ #category : 'fixtures' }
GtLWorkbenchMcpToolsExamples >> call: aTool with: aDictionary [
	| aCall |
	aCall := GtLFunctionToolCall new.
	aCall rawArguments: aDictionary.
	aTool performToolCall: aCall.
	self assert: aCall tool == aTool.
	^ aCall
]

{ #category : 'examples - delete' }
GtLWorkbenchMcpToolsExamples >> deletePlanShowsTheWholeIntentOfEachStep [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 the Plan view, the first an inspector shows, has one row per step with its whole intent; a step''s Intent view shows a long intent, such as the list of work a Delete loses, one part per line, so the list is never cut'>
	| aWorkSession aPlan aStep theLines aScripter aList theTexts |
	aWorkSession := GtLWorkbenchLifecycleExamples new
			stoppedWorkSessionWithOwnChanges.
	aPlan := (aWorkSession menuItems detect: [ :each | each key = #delete ]) plan.
	aStep := aPlan steps detect: [ :each | each losesWork ].
	self assert: aStep intent size > 120.
	theLines := aStep intentText asString lines.
	self assert: theLines first equals: aStep markerText.
	self
		assert: (theLines reject: [ :each | each isEmpty ]) allButFirst
		equals: (aStep intent splitOn: '; ') asArray.
	self
		assert: (aStep intentText asString
				includesSubstring: 'own Epicea changes (kept only in this image''s Epicea stores)').
	self
		assert: (aStep gtIntentFor: GtPhlowEmptyView new) title asString
		equals: 'Intent'.
	aScripter := GtLWorkbenchScripterExamples new
			scripterOn: (GtInspectorTool forObject: aPlan)
			model: aWorkSession workbench.
	aList := (aScripter element query // GtLPlanStepsElement) anyOne.
	self assert: aList children size equals: aPlan steps size.
	theTexts := (aList query // BrEditor) all
			collect: [ :each | each text asString ].
	self assert: (theTexts anySatisfy: [ :each | each endsWith: aStep intent ]).
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aStep
]

{ #category : 'examples - delete' }
GtLWorkbenchMcpToolsExamples >> deleteRefusesWorkThatAppearedAfterThePlanWasShown [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 the guard of Delete reads the git work and the own Epicea changes again; work the confirmed plan did not show refuses the delete, nothing is moved'>
	| aWorkSession aPlan |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aPlan := (aWorkSession menuItems detect: [ :each | each key = #delete ]) plan.
	self assert: aPlan plan losesWork not.
	(aWorkSession installation directory / 'pharo-local' / 'iceberg' / 'feenkcom'
		/ 'gtoolkit' / '.git') ensureCreateDirectory.
	aWorkSession system host processes shortOutputs
		at: 'stash list'
		put: 'stash@{0}: WIP on main'.
	aWorkSession submissions submit: aPlan confirmed: aPlan plan digest.
	self assert: aPlan isFailed description: [ aPlan summary ].
	self
		assert: (aPlan summary
				includesSubstring: 'it would lose work that the plan did not show: pharo-local/iceberg/feenkcom/gtoolkit has stashed changes').
	self assert: aWorkSession directory exists.
	^ aPlan
]

{ #category : 'examples - delete' }
GtLWorkbenchMcpToolsExamples >> deleteUnusedAnswersAtOnceWhileItsDeletesRun [
	"As the shutdown tool: without blocking the call answers at once with the sessions covered, their Deletes pending, and the operation goes on; with blocking it answers when they ended."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 agent-workbench/client-13.3 cleanup scripts: deleteUnusedWorkSessions deletes the stopped sessions nobody used since the date; a bad date is an error'>
	| aWorkSession aWorkbench aScheduler aJson aStepped |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	aScheduler := aWorkbench system scheduler.
	aStepped := GtLSteppedScheduler new.
	[ aWorkbench system scheduler: aStepped.
	aJson := self
			jsonOf: (self
					call: (GtLDeleteUnusedWorkSessionsTool new workbench: aWorkbench)
					with: {'since' -> (aWorkSession lastUsed + 1 hour) printString} asDictionary).
	self
		assert: ((aJson at: 'summaries') collect: [ :each | each at: 'lastOutcome' ]) asArray
		equals: #('Delete pending').
	self assert: aWorkbench workbenchOperationInFlight notNil.
	self assert: aWorkSession directory exists ]
		ensure: [ aWorkbench system scheduler: aScheduler.
			[ 10 timesRepeat: [ aStepped pending ifNotEmpty: [ aStepped runNext ] ] ]
				on: Error
				do: [ :anError | anError return: nil ] ].
	self assert: aWorkSession directory exists not.
	^ aJson
]

{ #category : 'examples - delete' }
GtLWorkbenchMcpToolsExamples >> deleteUnusedRefusesASessionWithWorkAndAnswersWhatWouldBeLost [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 agent-workbench/client-13.3 agent-workbench/rule-14 Delete and Delete unused check the git work of the session''s repositories and its own Epicea changes; the workbench agent cannot confirm, so the MCP tool refuses and answers what would be lost; the plan in the inspector lists the same work and asks first'>
	| aWorkSession aWorkbench aRepository aJson anOutcome aPlan |
	aWorkSession := GtLWorkbenchLifecycleExamples new
			stoppedWorkSessionWithOwnChanges.
	aWorkbench := aWorkSession workbench.
	aRepository := aWorkSession installation directory / 'pharo-local' / 'iceberg'
			/ 'feenkcom' / 'gtoolkit'.
	(aRepository / '.git') ensureCreateDirectory.
	aWorkSession system host processes shortOutputs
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
	self
		assert: (anOutcome
				includesSubstring: 'own Epicea changes (kept only in this image''s Epicea stores)').
	self assert: aWorkSession directory exists.
	self assert: (aWorkbench workSessions includes: aWorkSession).
	aPlan := (aWorkSession menuItems detect: [ :each | each key = #delete ]) plan.
	self assert: aPlan plan needsConfirmation.
	self
		assert: (aPlan steps detect: [ :each | each losesWork ]) label
		equals: 'Move the folder to trash'.
	self
		assert: ((aPlan steps detect: [ :each | each losesWork ]) intent
				beginsWith: 'loses work that exists nowhere else: pharo-local/iceberg/feenkcom/gtoolkit has uncommitted changes; ').
	self
		assert: (aPlan plan losses collect: [ :each | each targetId ]) asArray
		equals: {aWorkSession operationTarget id}.
	^ aPlan
]

{ #category : 'examples - delete' }
GtLWorkbenchMcpToolsExamples >> deleteUnusedShowsASessionWithWorkAsKept [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 Delete unused sessions… never loses work: a session whose Delete would lose work is shown as kept, with what it would lose, and is not in the set Confirm deletes'>
	| aWorkSession aWorkbench anElement theTexts |
	aWorkSession := GtLWorkbenchLifecycleExamples new
			stoppedWorkSessionWithOwnChanges.
	aWorkbench := aWorkSession workbench.
	aWorkbench system clock advance: 8 days.
	self assert: (aWorkbench unusedForAWeek includes: aWorkSession).
	anElement := GtLDeleteUnusedElement new workbench: aWorkbench.
	theTexts := (anElement children select: [ :each | each isKindOf: BrLabel ])
			collect: [ :each | each text asString ].
	self
		assert: (theTexts
				anySatisfy: [ :each | 
					(each beginsWith: aWorkSession name , ': ')
						and: [ each
								includesSubstring: 'own Epicea changes (kept only in this image''s Epicea stores)' ] ]).
	self assert: anElement previewedPlans isEmpty.
	self
		assert: (anElement children anySatisfy: [ :each | each isKindOf: BrButton ]) not.
	self assert: aWorkSession directory exists.
	^ anElement
]

{ #category : 'examples' }
GtLWorkbenchMcpToolsExamples >> deleteUnusedSinceADate [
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
GtLWorkbenchMcpToolsExamples >> finishedAgentIsWaitingWithItsLastAnswer [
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

{ #category : 'fixtures' }
GtLWorkbenchMcpToolsExamples >> jsonOf: aCall [
	^ NeoJSONReader
		fromString: (aCall result serializeForMCPResponseOutput first at: 'text')
]

{ #category : 'examples' }
GtLWorkbenchMcpToolsExamples >> launchAnswersSummaryAtOnce [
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
	self assert: (aSummary at: 'mcpUrl') equals: 'http://127.0.0.1:8300/'.
	self
		assert: aWorkbench workSessions first agent currentRun prompt
		equals: 'Find why the parser test is flaky'.
	^ aSummary
]

{ #category : 'examples' }
GtLWorkbenchMcpToolsExamples >> launchAnswersTheIdOfABackgroundCreate [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 launch answers the workSessionId even though the create runs in the background, so the workbench image can wait on, list and shut down what it launched (live: the id was null)'>
	| aWorkbench aSummary aWorkSession |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench system
		scheduler: GtLForkingScheduler new;
		poller: (GtLConditionPoller new
				pollInterval: 10 milliSeconds;
				yourself).
	aSummary := self
			jsonOf: (self
					call: (GtLLaunchWorkSessionTool new workbench: aWorkbench)
					with: {'prompt' -> 'Find why the parser test is flaky'} asDictionary).
	aWorkSession := aWorkbench workSessions first.
	self
		assert: (aWorkbench system poller
				waitUntil: [ aWorkSession submissions history first isEnded ]
				timeout: 10 seconds).
	self assert: (aSummary at: 'workSessionId') notNil.
	self assert: (aSummary at: 'workSessionId') equals: aWorkSession id.
	^ aSummary
]

{ #category : 'examples' }
GtLWorkbenchMcpToolsExamples >> launchArgumentErrorIsAnErrorThatNamesTheArgument [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 agent-workbench/rule-5 a launch argument the request cannot take (an installation folder that does not exist, a window that is not offered) is an MCP error with the reason, not a stack dump, and creates nothing; a bad folder is a request problem, so the launch is refused'>
	| aWorkbench theCalls theMessages |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	theCalls := {{'existingInstallation' -> '/nonexistent/dir'}.
			{'window' -> 'nosuch'}}
			collect: [ :theEdits | 
				self
					call: (GtLLaunchWorkSessionTool new workbench: aWorkbench)
					with: ({'prompt' -> 'x'} , theEdits) asDictionary ].
	self
		assert: (theCalls
				allSatisfy: [ :aCall | aCall result targetObject isKindOf: GtLWorkbenchMcpToolProblem ]).
	theMessages := theCalls
			collect: [ :aCall | aCall result targetObject errorMessage ].
	self
		assert: (theMessages first includesSubstring: 'no folder /nonexistent/dir').
	self
		assert: (theMessages second beginsWith: 'launch argument window ''nosuch'': ').
	self assert: aWorkbench workSessions isEmpty.
	^ theMessages
]

{ #category : 'examples' }
GtLWorkbenchMcpToolsExamples >> launchChangesTheSettingsOfTheProfile [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 launch with settings changes as in the request API: headless, an explicit MCP port, no agent'>
	| aWorkbench aWorkSession |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	self
		call: (GtLLaunchWorkSessionTool new workbench: aWorkbench)
		with: {'prompt' -> 'Run the parser tests'.
				'window' -> 'headless'.
				'mcpPort' -> 8333.
				'noAgent' -> true} asDictionary.
	aWorkSession := aWorkbench workSessions first.
	self assert: aWorkSession spec vmMode equals: #headless.
	self assert: aWorkSession mcpService port equals: 8333.
	self assert: aWorkSession spec agentKind isNil.
	self assert: aWorkSession agent conversations isEmpty.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchMcpToolsExamples >> launchChoosesTheWindowAndSaysHowAcpPromptsWait [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.8 the launch tool takes the window choice (gtWindow, windowLater or headless) and refuses an unknown one with the choices; its description says that the prompts of an ACP session without a window wait for a person in the workbench, unless the permission mode never asks'>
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
				'window' -> 'windowLater'.
				'noAgent' -> true} asDictionary.
	aWorkSession := aWorkbench workSessions first.
	self assert: aWorkSession spec vmMode equals: #interactive.
	self assert: aWorkSession spec initialWorlds equals: #none.
	self
		assert: (GtLLaunchWorkSessionTool new description
				includesSubstring: 'they wait until a person answers them in the workbench (Answer the agent)').
	self
		assert: (GtLLaunchWorkSessionTool new windowDescription comment
				includesSubstring: 'unless the agent never asks').
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchMcpToolsExamples >> launchRefusedIsAnError [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 agent-workbench/rule-4 a refused launch (running limit) is an MCP error with the reason, never the summary of a work session that does not exist'>
	| aWorkbench aCall |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench settings at: #maxRunningImages put: 0.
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
GtLWorkbenchMcpToolsExamples >> launchRefusesArgumentsThatExcludeEachOther [
	"An argument that would silently lose to another is refused before anything is created, with both names: releaseTag and existingInstallation each name the image. A launch with an agent needs its prompt; one without an agent (noAgent) needs none, and its title is the folder name."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 launch with settings changes as in the request API: headless, an explicit MCP port, no agent'>
	| aWorkbench aBoth aWithoutPrompt aWorker |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	(aWorkbench layout root fileSystem root / 'gt' / 'existing')
		ensureCreateDirectory.
	aBoth := self
			call: (GtLLaunchWorkSessionTool new workbench: aWorkbench)
			with: {'prompt' -> 'Run the parser tests'.
					'releaseTag' -> 'v1.1.721'.
					'existingInstallation' -> '/gt/existing'} asDictionary.
	self
		assert: ((self jsonOf: aBoth) at: 'errorMessage')
		equals: 'launch arguments releaseTag and existingInstallation exclude each other: each names the image the work session runs'.
	aWithoutPrompt := self
			call: (GtLLaunchWorkSessionTool new workbench: aWorkbench)
			with: Dictionary new.
	self
		assert: ((self jsonOf: aWithoutPrompt) at: 'errorMessage')
		equals: 'launch argument prompt is missing: it is the first message of the agent; only noAgent true starts without one'.
	self assert: aWorkbench workSessions isEmpty.
	aWorker := self
			call: (GtLLaunchWorkSessionTool new workbench: aWorkbench)
			with: {'noAgent' -> true.
					'folderName' -> 'worker1'} asDictionary.
	self assert: ((self jsonOf: aWorker) at: 'title') equals: 'worker1'.
	self assert: aWorkbench workSessions size equals: 1.
	^ aWorker
]

{ #category : 'examples' }
GtLWorkbenchMcpToolsExamples >> launchWithSetupFeedsTheFirstPrompt [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-12.3 setup-then-prompt from launchWorkSession: the setup runs in the ready image, its answer goes into the first prompt only'>
	| aWorkbench aWorkSession |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench system host processes
		answer: 'TICKET-42'
		toEvaluationsIncluding: 'Ticket current'.
	self
		call: (GtLLaunchWorkSessionTool new workbench: aWorkbench)
		with: {'prompt' -> 'Fix {setup} and report'.
				'setup' -> 'Ticket current name'} asDictionary.
	aWorkSession := aWorkbench workSessions first.
	self assert: aWorkSession setupResult equals: 'TICKET-42'.
	self
		assert: aWorkSession agent currentRun prompt
		equals: 'Fix TICKET-42 and report'.
	aWorkSession stopAgent.
	aWorkSession
		launch: (GtLAgentLaunch continueConversationWith: 'And {setup} again?').
	self assert: aWorkSession agent currentRun prompt equals: 'And {setup} again?'.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchMcpToolsExamples >> launchWithUnknownProfileCreatesNothing [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 launch with an unknown profile answers an error and creates nothing'>
	| aWorkbench aCall |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aCall := self
			call: (GtLLaunchWorkSessionTool new workbench: aWorkbench)
			with: {'prompt' -> 'x'.
					'profileName' -> 'No such profile'} asDictionary.
	self assert: aCall result isGtLlmErrorResult.
	self
		assert: (self jsonOf: aCall)
		equals: {'profileName' -> 'No such profile'.
				'workSessionId' -> nil.
				'errorMessage'
					-> 'no profile is named ''No such profile'': listProfiles answers the profile names'}
				asDictionary.
	self assert: aWorkbench workSessions isEmpty.
	^ aCall
]

{ #category : 'examples' }
GtLWorkbenchMcpToolsExamples >> launchWithoutAProfileNameUsesTheQuickStartProfile [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 launchWorkSession without a profileName uses the quick-start profile, as its profileName argument says, also when the first profile is another one; the New session form starts from the same profile'>
	| aWorkbench aWorkSession |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench
		addProfile: (GtLWorkbenchProfile
				name: 'Local build + Claude'
				description: 'For examples'
				template: (GtLWorkbenchProfile
						claudeTemplateFrom: GtLLocalBuildImageSource new)).
	self assert: aWorkbench profiles first name equals: 'Local build + Claude'.
	self
		call: (GtLLaunchWorkSessionTool new workbench: aWorkbench)
		with: {'prompt' -> 'Run the parser tests'} asDictionary.
	aWorkSession := aWorkbench workSessions first.
	self
		assert: aWorkSession spec imageSource formChoice
		equals: aWorkbench quickStartProfile template imageSource formChoice.
	self assert: aWorkbench newRequest profile == aWorkbench quickStartProfile.
	self
		assert: (GtLLaunchWorkSessionTool new profileNameDescription comment
				includesSubstring: 'by default the quick-start profile').
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchMcpToolsExamples >> listAnswersSummaries [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 list answers all summaries: conversation id, status, title, workspace, ports, agent running'>
	| aWorkbench theSummaries |
	aWorkbench := GtLWorkbenchScripterExamples new workbenchWithTwoSessions.
	theSummaries := self summariesOf: aWorkbench.
	self
		assert: (theSummaries collect: [ :each | each at: 'title' ]) asArray
		equals: #('Fix the debugger' 'Review the parser').
	self
		assert: (theSummaries first at: 'conversationId')
		equals: aWorkbench workSessions first agent currentConversation conversationId.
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
GtLWorkbenchMcpToolsExamples >> mcpDeleteRunsOnlyWhenItLosesNoWork [
	"The workbench agent cannot confirm, so the deleteWorkSession tool submits Delete with no digest. Delete is destructive, yet the runner's confirmation rule asks the Delete planner, which allows a Delete that loses no work: it runs, and its journal line says that its plan is destructive. A Delete that would lose work that exists nowhere else is refused by the same rule, with that work."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-22 agent-workbench/rule-14 a caller that cannot confirm runs a Delete that loses no work and is refused, with the work, a Delete that would lose some'>
	| aLossy aWorkSession aWorkbench aRefused aDone aLine |
	aLossy := GtLWorkbenchLifecycleExamples new stoppedWorkSessionWithOwnChanges.
	aRefused := self
			call: (GtLDeleteWorkSessionTool deleteOne workbench: aLossy workbench)
			with: {'workSessionId' -> aLossy id} asDictionary.
	self assert: aRefused result isGtLlmErrorResult.
	self
		assert: (aRefused result targetObject errorMessage
				includesSubstring: 'Delete refused: it would lose work that exists nowhere else: 3 own Epicea changes').
	self
		assert: aLossy submissions lastOperation refusingRuleName
		equals: 'confirmation'.
	self assert: aLossy directory exists.
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	aDone := self
			call: (GtLDeleteWorkSessionTool deleteOne workbench: aWorkbench)
			with: {'workSessionId' -> aWorkSession id} asDictionary.
	self assert: ((self jsonOf: aDone) at: 'lastOutcome') equals: 'Delete done'.
	self assert: ((self jsonOf: aDone) at: 'state') equals: 'deleted'.
	self assert: aWorkSession directory exists not.
	aLine := aWorkbench journalLines
			detect: [ :each | 
				(each value at: 'event') = 'started'
					and: [ (((each value at: 'data') at: 'plan') at: 'kind') = 'delete' ] ].
	self assert: (((aLine value at: 'data') at: 'plan') at: 'destructive').
	self
		assert: ((aLine value at: 'data') at: 'requester')
		equals: 'MCP tool deleteWorkSession'.
	^ aDone
]

{ #category : 'examples' }
GtLWorkbenchMcpToolsExamples >> mcpShutdownOfAllLeavesASessionWhosePlanLosesWorkRunning [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-22 agent-workbench/client-13.1 shutdownWorkSessions without an id never runs a plan that loses work: that session''s image keeps running and its summary says why'>
	| aWorkSession aJson anOutcome |
	aWorkSession := self unresponsiveWorkSessionWhoseUnsavedWorkCannotBeRead.
	aJson := self
			jsonOf: (self
					call: (GtLShutdownWorkSessionsTool new workbench: aWorkSession workbench)
					with: {'blocking' -> true} asDictionary).
	anOutcome := (aJson at: 'summaries') first at: 'lastOutcome'.
	self
		assert: (anOutcome beginsWith: 'Shut down refused: Shut down needs a confirmation').
	self assert: (anOutcome includesSubstring: 'its unsaved work is lost').
	self
		assert: (aWorkSession system host processes processesOfKind: #image) size
		equals: 1.
	^ aJson
]

{ #category : 'examples' }
GtLWorkbenchMcpToolsExamples >> mcpShutdownRefusesAPlanThatLosesWorkAndNamesIt [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-22 agent-workbench/client-13.1 the workbench agent cannot confirm, so shutdownWorkSessions refuses a plan that loses work; the error names the lossy step and what it loses, and the image keeps running'>
	| aWorkSession aCall aMessage |
	aWorkSession := self unresponsiveWorkSessionWhoseUnsavedWorkCannotBeRead.
	aCall := self
			call: (GtLShutdownWorkSessionsTool new workbench: aWorkSession workbench)
			with: {'workSessionId' -> aWorkSession id} asDictionary.
	self assert: aCall result isGtLlmErrorResult.
	aMessage := aCall result targetObject errorMessage.
	self
		assert: (aMessage
				beginsWith: 'Shut down refused: Shut down needs a confirmation: Quit image').
	self assert: (aMessage includesSubstring: 'its unsaved work is lost').
	self assert: aWorkSession status state equals: GtLWorkSessionState unresponsive.
	self
		assert: (aWorkSession system host processes processesOfKind: #image) size
		equals: 1.
	^ aCall
]

{ #category : 'examples' }
GtLWorkbenchMcpToolsExamples >> operationToolDescriptionsNameOnlyToolsAndStatesThatExist [
	"A description is read by the calling agent: every name in it (a word in camel case) is one of the workbench's tools or a state of a work session, and no label of a menu item is in it, since no tool has one."

	<gtExample>
	<return: #Array>
	<gtLRequirement: 'agent-workbench/client-13.1 the description of an MCP tool that runs an operation kind names only tools and states that exist, and no label of a menu item'>
	| aWorkbench theTools theKnownNames theLabels theNames |
	aWorkbench := GtLWorkbenchScriptingExamples new workbench.
	theTools := self operationToolsOf: aWorkbench.
	theKnownNames := ((GtLWorkbenchMcpTool allFor: aWorkbench)
			collect: [ :each | each name ]) asSet.
	theKnownNames
		addAll: (GtLWorkSessionState keys collect: [ :each | each asString ]).
	theLabels := aWorkbench registry kinds collect: [ :each | each label ].
	theNames := theTools
			collect: [ :aTool | 
				| theUnknown |
				theUnknown := (aTool description allRegexMatches: '[a-z]+[A-Z][A-Za-z]*')
						reject: [ :each | theKnownNames includes: each ].
				self
					assert: theUnknown isEmpty
					description: [ aTool name , ' names ' , theUnknown printString ].
				self
					assert: (theLabels select: [ :each | aTool description includesSubstring: each ])
							isEmpty
					description: [ aTool name , ' says a menu label' ].
				aTool name
					-> (aTool description allRegexMatches: '[a-z]+[A-Z][A-Za-z]*') asArray ].
	self
		assert: (theNames detect: [ :each | each key = 'stopImage' ]) value
		equals: #('imageDownAgentAlive' 'shutdownWorkSessions').
	^ theNames
]

{ #category : 'support' }
GtLWorkbenchMcpToolsExamples >> operationToolsOf: aWorkbench [
	^ (GtLWorkbenchMcpTool allFor: aWorkbench)
		select: [ :each | each isKindOf: GtLWorkSessionOperationTool ]
]

{ #category : 'examples' }
GtLWorkbenchMcpToolsExamples >> operationToolsSayWhatTheirKindDoesAsTheMenusDo [
	"An MCP operation tool's description starts with the first sentence of its kind's description, which the menus and their previews start with too, then says what the tool does further and answers. The kind's other sentences speak to a person at a menu and are not in it."

	<gtExample>
	<return: #Array>
	<gtLRequirement: 'agent-workbench/client-13.1 agent-workbench/rule-4 the description of an MCP tool that runs an operation kind starts with the first sentence of the kind''s description, as the menus show it, then says what the tool answers; the sentences written for a person at a menu are not in it'>
	| aWorkbench theTools |
	aWorkbench := GtLWorkbenchScriptingExamples new workbench.
	theTools := self operationToolsOf: aWorkbench.
	theTools
		do: [ :aTool | 
			| aKind |
			aKind := aWorkbench registry kindAt: aTool kindKey.
			self assert: (aTool description beginsWith: aKind leadSentence , ' ').
			self assert: aTool description size > (aKind leadSentence size + 20).
			aKind sentences allButFirst
				do: [ :aSentence | self assert: (aTool description includesSubstring: aSentence) not ] ].
	self
		assert: (theTools collect: [ :each | each kindKey ])
		equals: #(#stopAgent #startImage #updateImage #stopImage #delete).
	^ theTools
]

{ #category : 'examples' }
GtLWorkbenchMcpToolsExamples >> orchestratorLaunchesWorkersWithinTheRunningLimit [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-12.2 orchestrator: N workers within the running limit, ready ones exported as agent-<port>.json with worker_<port> server names; the ones left out are named with why'>
	| aWorkbench aProfile anOrchestrator theFiles aJson |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench settings at: #maxRunningImages put: 2.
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
	self
		assert: anOrchestrator leftOutWorkers asArray
		equals: {anOrchestrator operations last}.
	self
		assert: (anOrchestrator leftOutWorkers first summary includesSubstring: 'refused')
		description: [ anOrchestrator leftOutWorkers first summary ].
	self
		assert: anOrchestrator printString
		equals: 'Orchestrator of 3 workers, 2 ready, 1 left out'.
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
	self assert: (aWorkbench system host processes processesOfKind: #agent) isEmpty.
	^ anOrchestrator
]

{ #category : 'examples' }
GtLWorkbenchMcpToolsExamples >> profilesNameWhatLaunchTakes [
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

{ #category : 'examples' }
GtLWorkbenchMcpToolsExamples >> sendPromptContinuesOrStartsAConversation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 sendPrompt continues the current conversation (a new run) or starts a new one; while the agent runs it is refused with the reason'>
	| aWorkSession aConversation aSummary aCall |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aConversation := aWorkSession agent currentConversation.
	aCall := self
			call: (GtLSendPromptTool new workbench: aWorkSession workbench)
			with: {'workSessionId' -> aWorkSession id.
					'prompt' -> 'Now add a test'} asDictionary.
	self assert: aCall result isGtLlmErrorResult.
	self
		assert: aCall result targetObject errorMessage
		equals: 'Continue the conversation in Terminal refused: an agent run is alive'.
	aWorkSession stopAgent.
	aSummary := self
			jsonOf: (self
					call: (GtLSendPromptTool new workbench: aWorkSession workbench)
					with: {'workSessionId' -> aWorkSession id.
							'prompt' -> 'Now add a test'} asDictionary).
	self
		assert: (aSummary at: 'lastOutcome')
		equals: 'Continue the conversation in Terminal done'.
	self assert: aWorkSession agent currentConversation == aConversation.
	self assert: aConversation runs size equals: 2.
	self assert: aWorkSession agent currentRun prompt equals: 'Now add a test'.
	aWorkSession stopAgent.
	self
		call: (GtLSendPromptTool new workbench: aWorkSession workbench)
		with: {'workSessionId' -> aWorkSession id.
				'prompt' -> 'Review the parser'.
				'newConversation' -> true} asDictionary.
	self assert: aWorkSession agent conversations size equals: 2.
	self assert: aWorkSession agent currentRun prompt equals: 'Review the parser'.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchMcpToolsExamples >> sendPromptRefusesAnEmptyPrompt [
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
	self assert: aWorkSession agent currentConversation runs size equals: 1.
	^ aCall
]

{ #category : 'examples' }
GtLWorkbenchMcpToolsExamples >> sendPromptToAStoppedSessionStartsItAndContinues [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 sendPrompt means what GtLWorkSession>>#sendPrompt: and the Chat''s Send mean: to a stopped work session it starts the image and continues the conversation (Start and continue)'>
	| aWorkSession aConversation aCall |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aConversation := aWorkSession agent currentConversation.
	aCall := self
			call: (GtLSendPromptTool new workbench: aWorkSession workbench)
			with: {'workSessionId' -> aWorkSession id.
					'prompt' -> 'Now add a test'} asDictionary.
	self assert: aCall result isGtLlmErrorResult not.
	self
		assert: ((self jsonOf: aCall) at: 'lastOutcome')
		equals: 'Start and continue in Terminal done'.
	self assert: aWorkSession agent currentConversation == aConversation.
	self assert: aWorkSession agent currentRun prompt equals: 'Now add a test'.
	^ aCall
]

{ #category : 'examples' }
GtLWorkbenchMcpToolsExamples >> sendPromptWithNewConversationToAStoppedSessionIsRefused [
	"A new conversation needs a running image: sendPrompt with newConversation true does not start a stopped one, and its description says so."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 sendPrompt with newConversation true to a stopped work session is refused with the reason: a new conversation needs a running image; the tool''s description says so'>
	| aWorkSession aCall |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aCall := self
			call: (GtLSendPromptTool new workbench: aWorkSession workbench)
			with: {'workSessionId' -> aWorkSession id.
					'prompt' -> 'Start over'.
					'newConversation' -> true} asDictionary.
	self assert: aCall result isGtLlmErrorResult.
	self
		assert: (aCall result targetObject errorMessage
				beginsWith: 'New conversation in Terminal refused: New conversation needs Running').
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	self
		assert: (GtLSendPromptTool new description
				includesSubstring: 'With newConversation true the image must be running: a stopped work session is refused').
	^ aCall
]

{ #category : 'examples' }
GtLWorkbenchMcpToolsExamples >> sendPromptWithNothingToContinueStartsANewConversationOnlyInARunningImage [
	"Without a conversation to continue, sendPrompt starts a new conversation in a running image; a stopped image is not started for it, and the prompt is refused as the continue it asked for: Continue the conversation refused, since it needs a running image. The description says both."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 sendPrompt without a conversation to continue starts a new conversation when the image runs, and is refused as Continue the conversation refused when it is stopped; the tool''s description says both'>
	| aRunning aStopped aCall aRefused |
	aRunning := GtLWorkbenchExamples new createdWorkSession.
	self assert: aRunning stopAgent isDone.
	aRunning agent conversations removeAll.
	self assert: aRunning agent currentConversation isNil.
	aCall := self
			call: (GtLSendPromptTool new workbench: aRunning workbench)
			with: {'workSessionId' -> aRunning id.
					'prompt' -> 'Hello'} asDictionary.
	self assert: aCall result isGtLlmErrorResult not.
	self
		assert: ((self jsonOf: aCall) at: 'lastOutcome')
		equals: 'New conversation in Terminal done'.
	self assert: aRunning agent currentRun prompt equals: 'Hello'.
	aStopped := GtLWorkbenchExamples new stoppedWorkSession.
	aStopped agent conversations removeAll.
	aRefused := self
			call: (GtLSendPromptTool new workbench: aStopped workbench)
			with: {'workSessionId' -> aStopped id.
					'prompt' -> 'Hello'} asDictionary.
	self assert: aRefused result isGtLlmErrorResult.
	self
		assert: (aRefused result targetObject errorMessage
				beginsWith: 'Continue the conversation in Terminal refused: Continue the conversation needs Running').
	self assert: aStopped status state equals: GtLWorkSessionState stopped.
	self
		assert: (GtLSendPromptTool new description
				includesSubstring: 'When there is no conversation to continue it starts a new one if the image runs; a stopped work session is not started for it, and the prompt is refused as Continue the conversation refused (it needs Running)').
	^ aCall
]

{ #category : 'examples - workbench image' }
GtLWorkbenchMcpToolsExamples >> servingOnAnotherPortPointsTheWorkbenchAgentAtIt [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-2.5 the workbench owns mcpServers.workbench in the workbench agent''s .mcp.json and rewrites it at every Serve, so Serve on another port points the workbench agent at the new port; the user''s other servers stay'>
	| aWorkbench aDirectory aMcpFile aJson |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aDirectory := (aWorkbench layout root fileSystem / 'home' / 'gt'
			/ 'Claude-workbench') ensureCreateDirectory.
	aWorkbench layout workbenchAgentFolder: aDirectory.
	aWorkbench workbenchAgent prepareFolderForMcpPort: 8320.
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
	aWorkbench workbenchAgent prepareFolderForMcpPort: 8321.
	aJson := NeoJSONReader fromString: aMcpFile contents.
	self
		assert: (((aJson at: 'mcpServers') at: 'workbench') at: 'url')
		equals: 'http://127.0.0.1:8321/'.
	self
		assert: (((aJson at: 'mcpServers') at: 'other') at: 'url')
		equals: 'http://localhost:9999/'.
	^ aJson
]

{ #category : 'examples - workbench image' }
GtLWorkbenchMcpToolsExamples >> servingTwiceKeepsTheUsersEditsAndTheUsersOwnClaudeMd [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-2.5 the workbench agent folder gets the workbench instructions as .claude/rules/workbench.md; the user''s own CLAUDE.md is kept and reported, and a second Serve keeps the user''s edits of the instructions file'>
	| aWorkbench aDirectory aFolder aRules aMcpJson |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aDirectory := (aWorkbench layout root fileSystem / 'home' / 'gt'
			/ 'Claude-workbench') ensureCreateDirectory.
	aDirectory / 'CLAUDE.md'
		writeStreamDo: [ :aStream | aStream nextPutAll: '# My workbench image notes' ].
	aWorkbench layout workbenchAgentFolder: aDirectory.
	aFolder := aWorkbench workbenchAgent prepareFolderForMcpPort: 8320.
	aRules := aDirectory / '.claude' / 'rules' / 'workbench.md'.
	self assert: (aRules contents includesSubstring: 'listWorkSessions').
	self assert: (aDirectory / 'CLAUDE.md') contents equals: '# My workbench image notes'.
	self
		assert: (aWorkbench workbenchAgent instructionsNoteOf: aFolder)
		equals: 'kept your CLAUDE.md; workbench instructions in .claude/rules/workbench.md'.
	aRules
		writeStreamDo: [ :aStream | 
			aStream
				setToEnd;
				nextPutAll: String lf , 'Always ask before Delete.' ].
	aFolder := aWorkbench workbenchAgent prepareFolderForMcpPort: 8320.
	self assert: (aRules contents includesSubstring: 'Always ask before Delete.').
	self
		assert: ((aWorkbench workbenchAgent instructionsNoteOf: aFolder)
				includesSubstring: 'kept your .claude/rules/workbench.md').
	aMcpJson := NeoJSONReader fromString: (aDirectory / '.mcp.json') contents.
	self
		assert: (((aMcpJson at: 'mcpServers') at: 'workbench') at: 'url')
		equals: 'http://127.0.0.1:8320/'.
	^ aFolder
]

{ #category : 'examples' }
GtLWorkbenchMcpToolsExamples >> shutdownAllBlocking [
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
	self assert: (aWorkbench system host processes processesOfKind: #image) isEmpty.
	self assert: (aWorkbench system host processes processesOfKind: #agent) isEmpty.
	^ aJson
]

{ #category : 'examples' }
GtLWorkbenchMcpToolsExamples >> shutdownAllWithoutBlockingRecordsTheToolAsWhoAsked [
	"Without blocking, Stop all runs in a background process, which does not see the tool's requester: its operation still records the tool as who asked."

	<gtExample>
	<return: #GtLWorkbench>
	<gtLRequirement: 'agent-workbench/client-13.1 shutdown without an id and without blocking answers at once; the Stop all it runs in the background is journaled as asked by the MCP tool'>
	| aWorkbench aScheduler aLine |
	aWorkbench := GtLWorkbenchScripterExamples new workbenchWithTwoSessions.
	aScheduler := GtLDeferringScheduler new.
	aWorkbench system scheduler: aScheduler.
	self
		call: (GtLShutdownWorkSessionsTool new workbench: aWorkbench)
		with: Dictionary new.
	self assert: aScheduler pendingBlocks size equals: 1.
	aScheduler runPending.
	aLine := aWorkbench journalLines
			detect: [ :each | 
				(each value at: 'event') = 'started'
					and: [ (((each value at: 'data') at: 'plan') at: 'kind') = 'stopAll' ] ].
	self
		assert: ((aLine value at: 'data') at: 'requester')
		equals: 'MCP tool shutdownWorkSessions'.
	self
		assert: (aWorkbench workSessions
				allSatisfy: [ :each | each status state = GtLWorkSessionState stopped ]).
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchMcpToolsExamples >> shutdownOneKeepsItsFolders [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 shutdown(sessionId) stops one session and keeps its folders'>
	| aWorkbench theWorkSessions aProcessService |
	aWorkbench := GtLWorkbenchScripterExamples new workbenchWithTwoSessions.
	theWorkSessions := aWorkbench workSessions.
	aProcessService := aWorkbench system host processes.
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
	self assert: (aProcessService processesOfKind: #agent) size equals: 1.
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchMcpToolsExamples >> shutdownRefusedWhileBusyIsAnError [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 agent-workbench/rule-4 shutdown of a busy work session answers an MCP error with the reason (busy with Stop agent)'>
	| aWorkbench aWorkSession aCall |
	aWorkbench := GtLWorkbenchScripterExamples new workbenchWithTwoSessions.
	aWorkSession := aWorkbench workSessions first.
	aWorkbench system scheduler: GtLSteppedScheduler new.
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
GtLWorkbenchMcpToolsExamples >> shutdownWithoutIdStopsAllRunning [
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
	self assert: (aWorkbench system host processes processesOfKind: #image) isEmpty.
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchMcpToolsExamples >> stopAgentThenStartTheImageAgain [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 stopAgent stops only the agent; startImage starts a stopped image, and is refused (an error) on a running one'>
	| aWorkSession aWorkbench aCall |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := aWorkSession workbench.
	self
		call: (GtLWorkSessionOperationTool stopAgent workbench: aWorkbench)
		with: {'workSessionId' -> aWorkSession id} asDictionary.
	self assert: aWorkSession status agentState equals: #ended.
	self assert: aWorkSession status state equals: GtLWorkSessionState running.
	aCall := self
			call: (GtLWorkSessionOperationTool startImage workbench: aWorkbench)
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
						call: (GtLWorkSessionOperationTool startImage workbench: aWorkbench)
						with: {'workSessionId' -> aWorkSession id} asDictionary))
				at: 'lastOutcome')
		equals: 'Start image done'.
	self assert: aWorkSession status state equals: GtLWorkSessionState running.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchMcpToolsExamples >> stopImageAndDeleteToolsAnswerASummaryOrTheRefusal [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 Stop image only and Delete one session are workbench MCP tools through the registry: Delete is refused while the image runs; Stop image stops only the image; then Delete removes the session, each with its summary'>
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
GtLWorkbenchMcpToolsExamples >> summariesOf: aWorkbench [
	^ (self
		jsonOf: (self
				call: (GtLListWorkSessionsTool new workbench: aWorkbench)
				with: Dictionary new)) at: 'summaries'
]

{ #category : 'examples' }
GtLWorkbenchMcpToolsExamples >> toolDescriptionsNameWhatTheyTakeAndAnswer [
	"An agent acts on the descriptions of the tools: listWorkSessions names every key of the summaries it answers, launchWorkSession every argument it takes and the same default title as its title argument, and shutdownWorkSessions what it answers with and without an id."

	<gtExample>
	<return: #GtLWorkbench>
	<gtLRequirement: 'agent-workbench/client-13.1 the descriptions of listWorkSessions, launchWorkSession and shutdownWorkSessions name the keys of the summaries and the arguments the tools take, and what shutdown answers with and without an id'>
	| aWorkbench theWords aSummary aShutdown |
	aWorkbench := GtLWorkbenchScripterExamples new workbenchWithTwoSessions.
	theWords := [ :aTool | (aTool description substrings: ' ,.;:()''') asSet ].
	aSummary := ((self
			jsonOf: (self
					call: (GtLListWorkSessionsTool new workbench: aWorkbench)
					with: Dictionary new)) at: 'summaries') first.
	self
		assert: (aSummary keys
				reject: [ :each | (theWords value: GtLListWorkSessionsTool new) includes: each ])
				asArray
		equals: #().
	self
		assert: ((GtLLaunchWorkSessionTool new magritteDescription children
				collect: [ :each | each accessor selector asString ])
				reject: [ :each | (theWords value: GtLLaunchWorkSessionTool new) includes: each ])
				asArray
		equals: #().
	self
		assert: (GtLLaunchWorkSessionTool new description
				includesSubstring: 'by default the agent''s title, else the first line of the prompt').
	self
		assert: (GtLLaunchWorkSessionTool new titleDescription comment
				includesSubstring: 'by default the agent''s title, else the first line of the prompt').
	aShutdown := GtLShutdownWorkSessionsTool new description.
	self
		assert: (aShutdown
				includesSubstring: 'With a workSessionId it answers the summary of that work session').
	self
		assert: (aShutdown
				includesSubstring: 'Without an id it answers the summaries of the work sessions it covers').
	self
		assert: ((self
				jsonOf: (self
						call: (GtLShutdownWorkSessionsTool new workbench: aWorkbench)
						with: {'workSessionId' -> aWorkbench workSessions first id} asDictionary))
				at: 'workSessionId')
		equals: aWorkbench workSessions first id.
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchMcpToolsExamples >> toolsAddedToAWorkbenchMcpToolsServer [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 the tools are served by the workbench image''s MCP server (not started here); adding them again adds no duplicates'>
	| aServer aWorkbench |
	aServer := GtLMcpServer new.
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench addWorkbenchMcpToolsTo: aServer.
	aWorkbench addWorkbenchMcpToolsTo: aServer.
	self
		assert: ((aServer tools collect: [ :each | each name ])
				select: [ :each | #('launchWorkSession' 'listWorkSessions' 'shutdownWorkSessions') includes: each ])
				asArray
		equals: #('launchWorkSession' 'listWorkSessions' 'shutdownWorkSessions').
	^ aServer
]

{ #category : 'examples' }
GtLWorkbenchMcpToolsExamples >> unknownWorkSessionIsAnError [
	"Like every other error of the tools: with the workSessionId, and a text that says where the known ones come from."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 a tool called with an unknown workSessionId answers an error'>
	| aCall |
	aCall := self
			call: (GtLWorkSessionOperationTool stopAgent
					workbench: GtLWorkbenchExamples new memoryWorkbench)
			with: {'workSessionId' -> 'no-such-id'} asDictionary.
	self assert: aCall result isGtLlmErrorResult.
	self
		assert: (self jsonOf: aCall)
		equals: {'workSessionId' -> 'no-such-id'.
				'errorMessage'
					-> 'no work session has the workSessionId ''no-such-id'': listWorkSessions answers the workSessionId of each'}
				asDictionary.
	^ aCall
]

{ #category : 'fixtures' }
GtLWorkbenchMcpToolsExamples >> unresponsiveWorkSessionWhoseUnsavedWorkCannotBeRead [
	"Its image does not respond, so it cannot save and Stop quits without saving, and the Epicea stores that would keep the unsaved work are not readable: the plan loses work."

	| aWorkSession aStores |
	aWorkSession := GtLWorkbenchExamples new unresponsiveImage.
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
GtLWorkbenchMcpToolsExamples >> updateToolAnswersASummaryOrTheRefusal [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 Update image is a workbench MCP tool through the registry: it answers the summary with the outcome, or an error with the reason when the kind is refused'>
	| aWorkSession anUpdate aRefused |
	aWorkSession := GtLWorkbenchLifecycleExamples new
			stoppedWorkSessionWithOwnChanges.
	anUpdate := self
			call: (GtLWorkSessionOperationTool updateImage workbench: aWorkSession workbench)
			with: {'workSessionId' -> aWorkSession id} asDictionary.
	self
		assert: ((self jsonOf: anUpdate) at: 'lastOutcome')
		equals: 'Update image done'.
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aRefused := self
			call: (GtLWorkSessionOperationTool updateImage workbench: aWorkSession workbench)
			with: {'workSessionId' -> aWorkSession id} asDictionary.
	self assert: aRefused result isGtLlmErrorResult.
	self assert: aWorkSession submissions lastOperation isRefused.
	self assert: aWorkSession status state equals: GtLWorkSessionState running.
	^ anUpdate
]

{ #category : 'examples' }
GtLWorkbenchMcpToolsExamples >> waitUntilEndsAtOnceWhenTheCreateFails [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.2 agent-workbench/rule-9 waitUntilWorkSession ends as soon as its target cannot be reached (here the Create it follows failed) and says why; it never waits out its timeout'>
	| aWorkbench aSummary aWorkSession aCall aMessage |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench system
		scheduler: GtLForkingScheduler new;
		poller: (GtLConditionPoller new
				pollInterval: 10 milliSeconds;
				yourself).
	aWorkbench system host processes imageBehavior: #exitsAtOnce.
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
	self assert: aWorkSession submissions history first isFailed.
	^ aMessage
]

{ #category : 'examples' }
GtLWorkbenchMcpToolsExamples >> waitUntilRefusesAnUnknownStateAndListsTheKeysInItsSchema [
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
	self assert: aWorkSession workbench system poller polls equals: 0.
	^ aSchema
]

{ #category : 'examples' }
GtLWorkbenchMcpToolsExamples >> waitUntilTheAgentWaitsForYou [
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
GtLWorkbenchMcpToolsExamples >> waitUntilTimesOutWithAnError [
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
	self assert: aWorkSession workbench system poller polls equals: 5.
	^ aCall
]

{ #category : 'examples' }
GtLWorkbenchMcpToolsExamples >> workbenchAgentFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-2.5 the workbench agent has its own agent folder, configured like the others, with the workbench MCP tools server'>
	| aWorkbench aDirectory aFolder aMcpJson |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aDirectory := (aWorkbench layout root fileSystem / 'home' / 'gt'
			/ 'Claude-workbench') ensureCreateDirectory.
	aDirectory / '.mcp.json'
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: '{"mcpServers":{"other":{"type":"http","url":"http://localhost:9999/"}}}' ].
	aWorkbench layout workbenchAgentFolder: aDirectory.
	aFolder := aWorkbench workbenchAgent prepareFolderForMcpPort: 8320.
	self
		assert: ((aDirectory / '.claude' / 'rules' / 'workbench.md') contents includesSubstring: 'listWorkSessions').
	aMcpJson := NeoJSONReader fromString: (aDirectory / '.mcp.json') contents.
	self
		assert: (((aMcpJson at: 'mcpServers') at: 'workbench') at: 'url')
		equals: 'http://127.0.0.1:8320/'.
	self assert: ((aMcpJson at: 'mcpServers') includesKey: 'other').
	self assert: aFolder manifestFile exists.
	^ aFolder
]

{ #category : 'examples' }
GtLWorkbenchMcpToolsExamples >> workbenchMcpToolsServerListensOnTheLoopbackInterfaceOnly [
	"The workbench MCP tools control the work sessions: their server takes connections from this machine only."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 the workbench MCP tools server listens on 127.0.0.1 only'>
	| aServer anAddress |
	aServer := GtLWorkbenchExamples new memoryWorkbench workbenchMcpToolsService
			server.
	aServer port: 0.
	[ aServer start.
	anAddress := aServer server serverSocket localAddress ]
		ensure: [ aServer stop ].
	self assert: anAddress equals: #[127 0 0 1].
	^ anAddress
]

{ #category : 'examples' }
GtLWorkbenchMcpToolsExamples >> workbenchMcpToolsServiceServesEveryTool [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 the workbench MCP tools server is the workbench''s own GtLMcpServer with the full tool set, including Update, Stop image and Delete one; the workbench agent folder''s instructions name every tool'>
	| aWorkbench aService theNames aDirectory |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aDirectory := aWorkbench layout root fileSystem / 'home' / 'gt'
			/ 'Claude-workbench'.
	aWorkbench layout workbenchAgentFolder: aDirectory.
	aService := aWorkbench workbenchMcpToolsService.
	self assert: aWorkbench workbenchMcpToolsService == aService.
	theNames := (aService server tools collect: [ :each | each name ]) asArray.
	self
		assert: theNames
		equals: #('listProfiles' 'launchWorkSession' 'listWorkSessions' 'waitUntilWorkSession' 'sendPrompt' 'stopAgent' 'startImage' 'shutdownWorkSessions' 'deleteUnusedWorkSessions' 'updateImage' 'stopImage' 'deleteWorkSession').
	aWorkbench workbenchAgent prepareFolderForMcpPort: 8425.
	self
		assert: (theNames
				allSatisfy: [ :each | 
					(aDirectory / '.claude' / 'rules' / 'workbench.md') contents
						includesSubstring: '`' , each , '`' ]).
	self assert: aService isRunning not.
	^ aService
]
