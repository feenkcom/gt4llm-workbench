"
The view check of the workbench: every `<gtView>` and `<gtClassView>` of the workbench packages opens without an error, and its rows, children, columns, texts, what a click sends and the announcers it updates on read without an error, on every object that a fixed list of examples answers ({{gtMethod:GtLViewCheckExamples>>#fixtures}}) and on a few objects made directly ({{gtMethod:GtLViewCheckExamples>>#seeds}}).

Two exact lists say what the check cannot prove, and the example fails when either gains or loses an entry: the views that are empty on every object the fixtures give ({{gtMethod:GtLViewCheckExamples>>#viewsEmptyOnEveryFixture}}), and the classes no fixture reaches ({{gtMethod:GtLViewCheckExamples>>#classesNoFixtureReaches}}). To check such a view, add an example that answers its object, in the state that fills it, to the fixtures, and take its entry out. Before a release the same check renders every view on every object ({{gtMethod:GtLViewCheckExamples>>#newCheck}}, {{gtMethod:GtLViewCheck>>#renderEverything}}). The views of the requirements package are checked by that package's own examples ({{gtClass:GtLRequirementCoverageExamples}}), since no other workbench package may name it.

{{gtExample:GtLViewCheckExamples>>#everyViewOfTheWorkbenchOpensOnTheObjectsItsExamplesAnswer|codeExpanded=false|previewExpanded=true|previewHeight=300}}
"
Class {
	#name : 'GtLViewCheckExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-UI',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'UI'
}

{ #category : 'asserting' }
GtLViewCheckExamples >> assertThat: theFound areExactly: theDeclared named: aString [
	"A declared list says exactly what the check found: a new entry is a gap to close or declare, a stale one a gap that closed."

	| theNew theStale |
	theNew := theFound copyWithoutAll: theDeclared.
	theStale := theDeclared copyWithoutAll: theFound.
	self
		assert: (theNew isEmpty and: [ theStale isEmpty ])
		description: [ aString , ', not declared: ' , (', ' join: theNew)
				, '; declared, no longer found: ' , (', ' join: theStale) ]
]

{ #category : 'accessing' }
GtLViewCheckExamples >> classesNoFixtureReaches [
	"The classes with views whose objects no fixture or seed reaches, so that their views are never opened; each is a gap until an example answers such an object. The view check's own views open on the check this example answers."

	^ #('GtLAgentConfigurationContext' 'GtLAgentConfigurationPlan' 'GtLAgentEnvironmentFile' 'GtLAgentWrapperScript' 'GtLClaudeLogin' 'GtLCodexLogin' 'GtLExecutedToolCalls' 'GtLFullChatElement' 'GtLImageAgentFolderRecord' 'GtLImageOsState' 'GtLInstructionsPage' 'GtLPendingQuestion' 'GtLQuestionAnswer' 'GtLResolvedClaudeSetup' 'GtLStartupFailure' 'GtLViewCheck' 'GtLWorkbenchRootChoice')
]

{ #category : 'examples' }
GtLViewCheckExamples >> everyViewOfTheWorkbenchOpensOnTheObjectsItsExamplesAnswer [
	<gtExample>
	<return: #GtLViewCheck>
	<gtLRequirement: 'agent-workbench/rule-25 every view of the workbench packages opens without an error on the objects its examples answer'>
	| aCheck |
	aCheck := self newCheck.
	aCheck check.
	self assert: aCheck failures isEmpty description: [ aCheck failuresText ].
	self
		assertThat: (aCheck emptyViews collect: [ :each | each printString ]) asArray
		areExactly: self viewsEmptyOnEveryFixture
		named: 'Views that show nothing on every fixture'.
	self
		assertThat: ((aCheck notReachedClasses
				reject: [ :each | each package name beginsWith: 'Gt4Llm-Workbench-Requirements' ])
				collect: [ :each | each name ]) asArray
		areExactly: self classesNoFixtureReaches
		named: 'Classes with views that no fixture reaches'.
	^ aCheck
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
		GtLConversationChatExamples -> #(#chatOfAWorkSession).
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
			-> #(#registrationCreatesTheFolderOfTheRegisteredUrls).
		GtLWorkbenchMcpToolsExamples
			-> #(#orchestratorLaunchesWorkersWithinTheRunningLimit).
		GtLImageToolCallExamples -> #(#toolNamesWithUnderscoresKeepTheirServer).
		GtLAgentImageFileFormatExamples
			-> #(#sentChangesKeepAKeyOfANewerWorkbenchAndANewerFormatRefusesToRecord).
		GtLWorkbenchStopAllExamples
			-> #(#stopAllWaitsOnceForSeveralBusyWorkSessions #aRefusedStopAllRunFromItsPaneShowsTheRefusalAndRunAgain #stopAllStopsAnUnresponsiveImage).
		GtLImageActionExamples -> #(#aCreateTheHostRefusesAddsNoRow).
		GtLLauncherExamples -> #(#anInstallationLockSaysWhichVmHoldsIt)}
]

{ #category : 'accessing' }
GtLViewCheckExamples >> newCheck [
	"A view check that walks from the answers of the fixtures and from the seeds."

	| aCheck |
	aCheck := GtLViewCheck new.
	self fixtures
		do: [ :each | 
			each value
				do: [ :aSelector | aCheck collectFrom: (each key new perform: aSelector) ] ].
	self seeds do: [ :each | aCheck collectFrom: each ].
	^ aCheck
]

{ #category : 'accessing' }
GtLViewCheckExamples >> seeds [
	"Objects that the workbench computes when it is asked and that no slot keeps, made from one work session with a conversation, and a folder marker and a watchdog that no example answers."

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
		GtLConversationChat on: (GtLWorkSessionChatSource workSession: aWorkSession).
		GtLStopAll workbench: aWorkbench.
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

	^ #('GtLAgentConversationStore>>#gtReadProblemsFor:' 'GtLAgentFolderRecord>>#gtOwnedFor:' 'GtLAgentToolCall>>#gtSubagentFor:' 'GtLImagePlayground>>#gtResultsFor:' 'GtLImageToolCall>>#gtInputFor:' 'GtLImageToolCall>>#gtResultFor:' 'GtLLogEvent>>#gtViewExecutionTimelineListFor:' 'GtLWorkSessionDescriptor>>#gtUnknownKeysFor:')
]
