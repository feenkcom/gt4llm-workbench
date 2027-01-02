"
The view check of the workbench: every `<gtView>` and `<gtClassView>` of the workbench packages opens without an error, and its rows, children, columns, texts, what a click sends and the announcers it updates on read without an error, on every object that a fixed list of examples answers ({{gtMethod:GtLViewCheckExamples>>#fixtures}}) and on a few objects made directly ({{gtMethod:GtLViewCheckExamples>>#seeds}}).

It is a development check, not an example: it takes about a minute, so the full run leaves it out. Run it after a change of a view, a fixture or an object with views, with the tool `tools/viewcheck.st` of the documents, which runs {{gtMethod:GtLViewCheckExamples>>#checkEveryView}} in a protected fork and writes what {{gtMethod:GtLViewCheckExamples>>#problemsOf:}} found; before a release with every view rendered on every object ({{gtMethod:GtLViewCheckExamples>>#checkEveryViewRenderingEverything}}, {{gtMethod:GtLViewCheck>>#renderEverything}}).

Two exact lists say what the check cannot prove, and the check reports each entry either gains or loses: the views that are empty on every object the fixtures give ({{gtMethod:GtLViewCheckExamples>>#viewsEmptyOnEveryFixture}}), and the classes no fixture reaches ({{gtMethod:GtLViewCheckExamples>>#classesNoFixtureReaches}}). To check such a view, add an example that answers its object, in the state that fills it, to the fixtures, and take its entry out. The views of the requirements package are checked by that package's own examples ({{gtClass:GtLRequirementCoverageExamples}}), since no other workbench package may name it.
"
Class {
	#name : 'GtLViewCheckExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-UI',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'UI'
}

{ #category : 'checking' }
GtLViewCheckExamples >> checkEveryView [
	"The view check, a development check and not an example: it takes about a minute, so the full run leaves it out. doc/tools/viewcheck.st runs it in a protected fork; problemsOf: says what it found wrong."

	^ self newCheck
		check;
		yourself
]

{ #category : 'checking' }
GtLViewCheckExamples >> checkEveryViewRenderingEverything [
	"As checkEveryView, with every view rendered on every object (about a quarter of an hour): before a release."

	^ self newCheck
		renderEverything;
		check;
		yourself
]

{ #category : 'accessing' }
GtLViewCheckExamples >> classesNoFixtureReaches [
	"The classes with views whose objects no fixture or seed reaches, so that their views are never opened; each is a gap until an example answers such an object. The view check's own views open on the check checkEveryView answers."

	^ #('GtLAgentConfigurationContext' 'GtLAgentConfigurationPlan' 'GtLAgentEnvironmentFile' 'GtLAgentWrapperScript' 'GtLClaudeLogin' 'GtLCodexLogin' 'GtLExecutedToolCalls' 'GtLImageAgentFolderRecord' 'GtLImageOsState' 'GtLInstructionsPage' 'GtLPendingQuestion' 'GtLQuestionAnswer' 'GtLResolvedClaudeSetup' 'GtLStartupFailure' 'GtLViewCheck' 'GtLWorkSessionLiveChatElement' 'GtLWorkbenchRootChoice')
]

{ #category : 'checking' }
GtLViewCheckExamples >> differenceOf: theFound from: theDeclared named: aString [
	"A declared list says exactly what the check found: a new entry is a gap to close or declare, a stale one a gap that closed. Nil when they agree."

	| theNew theStale |
	theNew := theFound copyWithoutAll: theDeclared.
	theStale := theDeclared copyWithoutAll: theFound.
	(theNew isEmpty and: [ theStale isEmpty ]) ifTrue: [ ^ nil ].
	^ aString , ', not declared: ' , (', ' join: theNew)
		, '; declared, no longer found: ' , (', ' join: theStale)
]

{ #category : 'accessing' }
GtLViewCheckExamples >> fixtures [
	"The examples whose answers the check walks, each class with its selectors; each answers objects in a state of their own (stopped, crashed, failed, refused, broken), which the check keeps apart."

	^ {GtLWorkbenchExamples
			-> #(#stoppedWorkSession #workSessionWithConversation #crashedImageWithLiveAgent #failedLaunch #unresponsiveImage #startedSecondMcpServer #brokenDescriptorIsAProblemRow).
		GtLWorkbenchTrashExamples
			-> #(#trashSweepLeavesWhatItsOwnOperationMovesAndNamesWhatItCannotFinish #trashEntryOfANewerWorkbenchImageIsLeftWithAProblem).
		GtLWorkbenchDeleteExamples
			-> #(#deleteGoesThroughTrash #deleteOfASessionWithOwnChangesListsThem #deletePlansAreMadeOfTypedActions).
		GtLWorkbenchCodexExamples
			-> #(#codexDeliveryThatKeepsItsOwnServers #codexIsAnAgentKindWithItsOwnSignInTypes).
		GtLWorkbenchCodexSessionExamples
			-> #(#continuingACodexConversationResumesItById).
		GtLWorkbenchContinueConversationExamples
			-> #(#claudeFolderNamesProjectsAsTheSessionStoreDoes #conversationsListedAreThoseOfTheSetupsClaudeFolder).
		GtLWorkbenchActivationExamples
			-> #(#existingInstallationKnowsItIsAnAgentImage #quitReleasesTheLease).
		GtLOperationCancelExamples
			-> #(#aCancelStopsTheWholeTreeAndKillsAChildThatIgnoresTerm #theOwnedProcessesAreOneListThatSeveralProcessesChange #anEndRunsItsEndActionsWhenItsProcessesCannotBeStopped).
		GtLOperationRunnerExamples
			-> #(#aStepRunsItsCommandsThroughTheHostAndTracesThem #aRunningLimitCountsAdmittedStartsAndRunningImages #aSatisfiedCheckAnswersTheOutputsOfASkippedStep).
		GtLHostExamples -> #(#aFakeHostShowsItsCallsItsMemoryFilesAndItsProcesses).
		GtLWorkSessionStatusExamples
			-> #(#workObjectsHaveViewsWithQuestions #workViewSaysWhatEachStopWouldLose).
		GtLAgentImagePackageExamples
			-> #(#agentImageStartupRecordsStepTimesAndWritesItsTrace #worldMarkingTitlesTheWindowWithTheTitleAndTheId #pulseGoesOnAfterAFailedWriteAndSaysWhatFailed #watchdogSuspendsTheProcessItInterruptsAndTerminatesItOnRequest #executedToolCallFailureShowsItsError).
		GtLInstallReleaseExamples
			-> #(#aParentRunsEachChildOnItsOwnTargetAndTheirJournalsLink).
		GtLBeaconExamples
			-> #(#theTolerantReaderReadsPastATornLineAndAnUnknownClass #aKindWithItsOwnSignalClassStartsAndEndsWithIt).
		GtLConversationTranscriptExamples -> #(#chatOfAWorkSession).
		GtLOperationJournalExamples -> #(#aLineOfANewerFormatIsLeftOutAsAProblem).
		GtLWorkSessionAgentExamples -> #(#opusplanHasItsOwnContextWindow).
		GtLAcpSessionDriverExamples -> #(#startWithoutAWorldDefersTheTab).
		GtLCodePolicyExamples -> #(#statusTellsTheCodeVersionTheImageRuns).
		GtLOwnWorkReplaySessionExamples
			-> #(#anEntryThatCannotBeCheckedIsAFailedRow #sentChangesAreNotAppliedTwiceAfterASavedStop).
		GtLWorkSessionGlanceExamples -> #(#anEvaluationWhoseEndBlockFailsEndsOnce).
		GtLWorkbenchSkillPartExamples
			-> #(#invalidSkillNameIsAProblem #workbenchAgentFolderGetsTheWorkbenchSkillByDefault).
		GtLWorkbenchAcpExamples
			-> #(#anAnswerReachesOnlyTheRunThatAskedWithAnOfferedOption).
		GtLWorkbenchRenderedConfigurationExamples
			-> #(#theRenderCheckWritesNothingAndAStartRendersOnce).
		GtLWorkSessionViewsExamples
			-> #(#timelineDenseLaneIsDrawnWithoutGaps #timelineTwoTurnsStartingInOneColumnAreAnsweredTogether).
		GtLWorkbenchEnablementExamples -> #(#disableIsRefusedWhileOperationsRun).
		GtLWorkbenchRepositoryExamples
			-> #(#registrationCreatesTheFolderOfTheRegisteredUrls #aFlatPageNamesEachMisplacedSnippetAndWhy).
		GtLWorkbenchMcpToolsExamples
			-> #(#orchestratorLaunchesWorkersWithinTheRunningLimit).
		GtLImageToolCallExamples
			-> #(#toolNamesWithUnderscoresKeepTheirServer #imageToolCallSaysWhyItCannotBeFound).
		GtLAgentImageFileFormatExamples
			-> #(#sentChangesKeepAKeyOfANewerWorkbenchAndANewerFormatRefusesToRecord).
		GtLWorkbenchStopAllExamples
			-> #(#stopAllWaitsOnceForSeveralBusyWorkSessions #aRefusedStopAllRunFromItsPaneShowsTheRefusalAndRunAgain #stopAllStopsAnUnresponsiveImage).
		GtLImageActionExamples -> #(#aCreateTheHostRefusesAddsNoRow).
		GtLLauncherExamples -> #(#anInstallationLockSaysWhichVmHoldsIt).
		GtLWorkbenchMemoryExamples -> #(#memoryFoldersListTheirUsers)}
]

{ #category : 'accessing' }
GtLViewCheckExamples >> newCheck [
	"A view check that walks from the answers of the fixtures and from the seeds, and that keeps the tool calls of a chat (GtLSessionChatToolCall, of gt4llm) of a work session whose agent called the agent image, for the workbench views of a call: the walk keeps workbench objects only."

	| aCheck |
	aCheck := GtLViewCheck new.
	self fixtures
		do: [ :each | 
			each value
				do: [ :aSelector | aCheck collectFrom: (each key new perform: aSelector) ] ].
	self seeds do: [ :each | aCheck collectFrom: each ].
	GtLImageToolCallExamples new workSessionWithAnImageToolCall toolCalls
		do: [ :each | aCheck keep: each ].
	^ aCheck
]

{ #category : 'checking' }
GtLViewCheckExamples >> problemsOf: aCheck [
	"What aCheck found wrong, one text each: the views that failed, then each difference between an exact list and what it found. Empty when nothing is wrong."

	| theProblems |
	theProblems := OrderedCollection new.
	aCheck failures ifNotEmpty: [ theProblems add: aCheck failuresText ].
	(self
		differenceOf: (aCheck emptyViews collect: [ :each | each printString ])
				asArray
		from: self viewsEmptyOnEveryFixture
		named: 'Views that show nothing on every fixture')
		ifNotNil: [ :aText | theProblems add: aText ].
	(self
		differenceOf: ((aCheck notReachedClasses
				reject: [ :each | each package name beginsWith: 'Gt4Llm-Workbench-Requirements' ])
				collect: [ :each | each name ]) asArray
		from: self classesNoFixtureReaches
		named: 'Classes with views that no fixture reaches')
		ifNotNil: [ :aText | theProblems add: aText ].
	^ theProblems asArray
]

{ #category : 'accessing' }
GtLViewCheckExamples >> seeds [
	"Objects that the workbench computes when it is asked and that no slot keeps, made from one work session with a conversation, a folder marker and a watchdog that no example answers, and the Help of a menu item."

	| aWorkSession aWorkbench |
	aWorkSession := GtLWorkbenchExamples new workSessionWithConversation.
	aWorkbench := aWorkSession workbench.
	^ {aWorkSession status.
		aWorkSession statusBadge.
		GtLStatusBadge all.
		aWorkSession imagePlayground.
		GtLWorkSessionTimeline of: aWorkSession.
		GtLWorkSessionSummaries of: aWorkbench workSessions.
		GtLResumeCommand workSession: aWorkSession.
		GtLPendingAgentRequests workSession: aWorkSession.
		GtLStartupScript workSession: aWorkSession.
		GtLCodePolicyPage workSession: aWorkSession.
		GtLAcpSessionProperties workSession: aWorkSession.
		GtLNextRunProperties workSession: aWorkSession.
		GtLStopAll workbench: aWorkbench.
		(aWorkSession lifecycleMenuItems detect: [ :each | each isAllowed ])
			in: [ :anItem | GtLOperationHelp menuItem: anItem plan: anItem plan ].
		GtLWorkbenchSettings all.
		GtLWindowChoice all.
		aWorkSession operations collect: [ :each | each outcome ].
		aWorkSession operations flatCollect: [ :each | each stepRuns ].
		GtLAwsConfiguration
			fromString: '[profile a-profile]
region = eu-west-1'.
		GtLWorkSessionCreatePlan request: GtLWorkbenchExamples new request.
		GtLRecordTypes new.
		GtLImageQuit of: nil at: nil.
		GtLCheckResult needed: 'the folder is missing'.
		GtLCheckResult satisfied: 'the folder is there'.
		GtLTrashEntry on: aWorkSession directory host: aWorkbench system host.
		GtLClaudeFolder on: aWorkSession directory.
		GtLCodexHome on: aWorkSession directory.
		aWorkbench workbenchMcpToolsService.
		GtLWorkSessionCategories onFile: FileSystem memory root / 'categories.json'.
		GtLProfileSummaries of: aWorkbench.
		(GtLAgentFolder directory: aWorkSession directory) configuration.
		GtLImageContract current.
		aWorkbench agentEnvironmentOf: aWorkSession spec.
		GtLHeldChanges new.
		GtLWorkbenchAgent workbench: aWorkbench.
		GtLMcpServerConfiguration allOf: aWorkSession spec.
		aWorkSession lastAnswer.
		GtLWorkbenchEnablement new.
		GtLFolderMarker inProgress: 'installation.unpack' operation: 'launcher-vm0-7'.
		GtLImageWatchdog sessionDirectory: FileSystem memory root / 'session'.
		(GtLBeaconEmitter origin: aWorkbench)
			noteProblem: (Error new messageText: 'the log file cannot be written');
			yourself}
]

{ #category : 'accessing' }
GtLViewCheckExamples >> viewsEmptyOnEveryFixture [
	"The views that open but show nothing on every object the fixtures give, so that they are not really checked; each is a gap until a fixture gives it something to show."

	^ #('GtLAgentConversationStore>>#gtReadProblemsFor:' 'GtLAgentFolderRecord>>#gtOwnedFor:' 'GtLImagePlayground>>#gtResultsFor:' 'GtLLogEvent>>#gtViewExecutionTimelineListFor:' 'GtLWorkSessionDescriptor>>#gtUnknownKeysFor:')
]
