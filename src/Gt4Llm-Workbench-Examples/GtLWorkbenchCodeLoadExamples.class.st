"
I test that the objects a running workbench image already holds keep working after this version of the code is loaded into it.

After a load, the slots this version added are nil in the objects made before. Each example makes such an object with {{gtMethod:GtLWorkbenchCodeLoadExamples>>#asMadeByAnEarlierVersion:without:}} and uses it as the workbench image would:
- a row of the workbench list repaints on a status change ({{gtMethod:GtLWorkbenchCodeLoadExamples>>#aListRowOfAnEarlierVersionRepaints}})
- an open New session form takes the next edit and validates it, also without its agent part ({{gtMethod:GtLWorkbenchCodeLoadExamples>>#aNewSessionFormOfAnEarlierVersionTakesTheNextEdit}})
- a wait on a work session whose last operation ended under the earlier version answers at once ({{gtMethod:GtLWorkbenchCodeLoadExamples>>#aWaitAnswersAtOnceAfterAnOperationOfAnEarlierVersion}})
- a workbench disabled before the load, or before the image was saved and started again, reads its work sessions, conversation, journal and settings again when it is enabled ({{gtMethod:GtLWorkbenchCodeLoadExamples>>#aWorkbenchDisabledBeforeTheLoadIsReadAgainWhenEnabled}})

{{gtExample:GtLWorkbenchCodeLoadExamples>>#aListRowOfAnEarlierVersionRepaints|codeExpanded=false|previewExpanded=true|previewHeight=150}}
"
Class {
	#name : 'GtLWorkbenchCodeLoadExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Model',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Model'
}

{ #category : 'examples' }
GtLWorkbenchCodeLoadExamples >> aListRowOfAnEarlierVersionRepaints [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.5 once this code is loaded into a running workbench image, a row that the earlier version made in an open workbench list or Start card repaints on a status change, with the line of what the agent does now'>
	| aRow |
	aRow := GtLWorkSessionRowElement new
			workSession: GtLWorkbenchExamples new workSessionWithConversation.
	self asMadeByAnEarlierVersion: aRow without: #(#isCompact).
	aRow updateContent.
	self
		assert: (aRow shownLines includes: 'running gt-image: examplesInClassesRun').
	^ aRow
]

{ #category : 'examples' }
GtLWorkbenchCodeLoadExamples >> aNewSessionFormOfAnEarlierVersionTakesTheNextEdit [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.5 agent-workbench/request-11.1 once this code is loaded into a running workbench image, a New session form that an earlier version made, pinned or open, takes the next edit and validates it, its request of the earlier shape too; its conversation part stays as the earlier version made it until the form is opened again'>
	| aWorkbench aForm |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aForm := GtLWorkSessionRequestElement new request: aWorkbench newSessionDraft.
	self
		asMadeByAnEarlierVersion: aForm
		without: #(#conversationSearchButton #clearConversationButton).
	self asMadeByAnEarlierVersion: aForm request without: #(#refusals #lastRefusal).
	aForm request title: 'After the load'.
	aForm validate.
	self assert: (aForm query // #'request-problem') all isEmpty.
	self assert: (aForm query // #create) anyOne isEnabled.
	self assert: aForm request title equals: 'After the load'.
	self asMadeByAnEarlierVersion: aForm without: #(#conversationBlock).
	aForm validate.
	self assert: (aForm query // #create) anyOne isEnabled.
	^ aForm
]

{ #category : 'examples' }
GtLWorkbenchCodeLoadExamples >> aNewSessionFormOfAnEarlierVersionWithoutTheAgentBlockTakesTheNextEdit [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.4 once this code is loaded into a running workbench image, a New session form that an earlier version made, without the agent block and the sections of the agent kind, takes the next edit, refreshes and validates it; its agent sections stay as they were until the form is opened again'>
	| aWorkbench aForm |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aForm := GtLWorkSessionRequestElement new request: aWorkbench newSessionDraft.
	self
		asMadeByAnEarlierVersion: aForm
		without: #(#runModeChoices #agentBlock #agentKindChoices #agentFormSections #agentSectionsPane #shownAgentKindClass).
	self
		asMadeByAnEarlierVersion: aForm configurationPartsField
		without: #(#skillsCaption).
	self asMadeByAnEarlierVersion: aForm request without: #(#agentPartsSetAside).
	aForm request title: 'After the load'.
	aForm request useAgentKindChoice: #codex.
	aForm refresh.
	self assert: (aForm query // #'request-problem') all isEmpty.
	self assert: (aForm query // #create) anyOne isEnabled.
	self assert: aForm request codexAgentKind notNil.
	^ aForm
]

{ #category : 'examples' }
GtLWorkbenchCodeLoadExamples >> aWaitAnswersAtOnceAfterAnOperationOfAnEarlierVersion [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.5 once this code is loaded into a running workbench image, a wait on a work session that is already in the target state answers at once, also when its last operation ended under the earlier version, which made neither the list of failed reactions of the operation nor the probe state and the mutex of the ends of the work session'>
	| aWorkSession anOperation aStatus |
	aWorkSession := GtLWorkbenchScriptingExamples new runningWorkSession.
	anOperation := aWorkSession queue lastOperation.
	self asMadeByAnEarlierVersion: anOperation without: #(#reactionFailures).
	self
		asMadeByAnEarlierVersion: aWorkSession
		without: #(#probesStarted #endsAwaitingAProbe #endsMutex #probeFailure).
	aStatus := GtLWorkbenchScriptingExamples new
			inAProcessOfItsOwn: [ aWorkSession waitUntilState: #running within: 2 seconds ].
	self assert: aStatus state key equals: #running.
	self assert: anOperation isEndTold.
	self assert: aWorkSession followedOperation isNil.
	^ aStatus
]

{ #category : 'examples' }
GtLWorkbenchCodeLoadExamples >> aWorkbenchDisabledBeforeTheImageWasSavedIsReadAgainWhenEnabled [
	"The image was saved and started again while the workbench was disabled: enabling resets the activation of that earlier VM session, and the workbench is still read again."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.18 a workbench disabled before a load works when it is enabled'>
	^ self
		enableAWorkbenchOfAnEarlierVersionAfter: [ :anEnablement | anEnablement activation pretendMadeInAnEarlierSession ]
]

{ #category : 'examples' }
GtLWorkbenchCodeLoadExamples >> aWorkbenchDisabledBeforeTheLoadIsReadAgainWhenEnabled [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.18 a workbench disabled before a load works when it is enabled'>
	^ self enableAWorkbenchOfAnEarlierVersionAfter: [ :anEnablement |  ]
]

{ #category : 'support' }
GtLWorkbenchCodeLoadExamples >> asMadeByAnEarlierVersion: anObject without: theSlotNames [
	"As after a load of this code into a running workbench image: the slots this version added are nil in the objects that existed before."

	theSlotNames do: [ :each | anObject instVarNamed: each put: nil ].
	^ anObject
]

{ #category : 'examples - support' }
GtLWorkbenchCodeLoadExamples >> enableAWorkbenchOfAnEarlierVersionAfter: aBlock [
	"A workbench this version made, enabled and disabled, its conversation, the journal of its work session and its settings then given the shape an earlier version made: nil in the slots this version added. aBlock gets the enablement before it enables the workbench again."

	| aWorkSession aWorkbench anEnablement aRow theErrors aScripter anAgentState |
	aWorkSession := GtLWorkbenchExamples new workSessionWithConversation.
	aWorkbench := aWorkSession workbench.
	aWorkbench settings setupTypesOf: GtLClaudeCodeAgentKind put: #(#none #bedrock).
	self assert: aWorkbench saveSettings isNil.
	anAgentState := aWorkSession status agentState.
	anEnablement := GtLWorkbenchEnablementExamples new
			enablementOf: aWorkbench
			homes: #().
	[ anEnablement
		enable;
		disable.
	self
		asMadeByAnEarlierVersion: aWorkSession currentConversation
		without: #(#transcript).
	self
		asMadeByAnEarlierVersion: aWorkSession journal
		without: #(#operationReader #writeProblems #otherEvents).
	self asMadeByAnEarlierVersion: aWorkSession operationTarget without: #(#readings).
	self asMadeByAnEarlierVersion: aWorkSession without: #(#stateLines).
	self asMadeByAnEarlierVersion: aWorkbench settings without: #(#setupTypes).
	aBlock value: anEnablement.
	self assert: anEnablement enable == aWorkbench.
	aRow := aWorkbench workSessions
			detect: [ :each | each name = aWorkSession name ].
	self assert: aRow ~~ aWorkSession.
	self assert: aRow journal problems isEmpty.
	theErrors := aWorkbench monitor errors size.
	aWorkbench monitor tick.
	self assert: aWorkbench monitor errors size equals: theErrors.
	self assert: aRow status agentState equals: anAgentState.
	self assert: aRow nowText equals: 'running gt-image: examplesInClassesRun'.
	aScripter := BlScripter new
			extent: 600 @ 60;
			element: (GtLWorkSessionRowElement new workSession: aRow);
			yourself.
	aScripter pulseUntilReady.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	self assert: aWorkbench saveSettings isNil.
	self
		assert: (aWorkbench readSettings setupTypesOf: GtLClaudeCodeAgentKind)
		equals: #(#none #bedrock) ]
		ensure: [ aWorkbench monitor stop.
			aWorkbench lease release ].
	^ aRow
]
